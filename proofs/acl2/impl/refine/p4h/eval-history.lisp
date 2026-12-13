;; PI-2 covers each handler commitment even if the corresponding T
;; operation fails. Iterate over concrete byte receipts without adding
;; a case restriction on the other handler operations in the history.
(in-package "ACL2")
(include-book "eval-offer")

(defthm p4he-output-at-transmission
  (let* ((st (h-get :pre row)) (req (h-get :req row))
         (now (h-get :now row)) (obs (h-get :obs row))
         (plan (h-get :plan row)) (body (h-get :body plan)))
    (implies (and (r-real row) (p4he-kind row) (stringp (h-get :reply row)))
             (and (h-reply-schema st req body)
                  (equal (h-get :reply row) (h-send st req now obs body))
                  (equal (h-get :post row) (h-commit (h-get :before row) req plan)))))
  :hints (("Goal" :use (p4he-dispatch r-real-projections r-real-commit
                         (:instance h-post-s1
                                    (st (h-get :pre row)) (wire (h-get :wire row))
                                    (now (h-get :now row)) (obs (h-get :obs row))
                                    (expected nil))
                         (:instance h-reply-boundary
                                    (st (h-get :pre row)) (req (h-get :req row))
                                    (now (h-get :now row)) (obs (h-get :obs row))
                                    (plan (h-get :plan row))))
           :in-theory (enable h-handle r-enter wp-at p4he-kind)))
  :rule-classes nil)

(defund p4he-row-routed (row)
  (let* ((req (h-get :req row)) (pre (h-get :pre row))
         (before (h-get :before row)) (post (h-get :post row))
         (plan (h-get :plan row)) (run (h-pending post req)))
    ;; Each successful T call hands out the same body selected before T.
    (and (implies (and (p4he-kind row) (stringp (h-get :reply row)))
                  (equal (h-get :reply row)
                         (h-send pre req (h-get :now row) (h-get :obs row)
                                 (h-get :body plan))))
         (case (p4he-kind row)
           (:installed
            (and (r5-evaluation row) (rc-payment row)
                 (equal (h-get :slot run) (h-current-id req))
                 (equal (h-get :gen run) (h-get :gen (h-active-slot before req)))))
           (:next-generation
            (and (member-eq (h-route req) '(:enroll-offer :update-offer))
                 (eq (h-get :independent
                            (h-provider req (h-get :now row) (h-get :obs row) :offer)) t)
                 (eq (h-row :used-gens (h-get :new-gen run) post) t)
                 (not (h-generation-in-use (h-get :new-gen run) (h-get :slots before)))
                 (equal (h-get :policy post) (h-get :policy pre))))
           (otherwise t)))))

(defthm p4he-receipt-routed
  (implies (r-real row) (p4he-row-routed row))
  :hints (("Goal" :use (p4he-dispatch p4he-installed-paid p4he-next-generation-offer
                        p4he-output-at-transmission)
           :in-theory (e/d (p4he-row-routed) (h-route h-pending h-active-slot))))
  :rule-classes nil)

(defun p4he-all-routed (rows)
  (if (atom rows) t
    (and (p4he-row-routed (car rows)) (p4he-all-routed (cdr rows)))))

(defthm p4he-history-routed
  (implies (r-chain initial rows) (p4he-all-routed rows))
  :hints (("Goal" :induct (r-chain initial rows) :in-theory (enable r-chain))
          ("Subgoal *1/2" :use (:instance p4he-receipt-routed (row (car rows)))))
  :rule-classes nil)
