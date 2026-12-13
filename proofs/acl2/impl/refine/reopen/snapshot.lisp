;; The pending run's saved ledger agrees with the current ledger
;; whenever the service fold is pending, including at a late receipt.
(in-package "ACL2")
(include-book "simulation")

(defun wc-run (client st)
  (h-row :runs (h-run-id client "opaque" "create_session") st))
(defun wc-held (client st s)
  (implies (eq (ul-at s) :pending)
           (equal (h-get :ledger (wc-run client st)) (wc-book client st))))

(local (defthm wc-planned
  (let ((d (h-decide st req now obs nil)))
    (implies (and (h-login req) (h-opaque req)
                  (equal (h-get :phase req) "evaluate")
                  (equal (h-get :op d) :start))
             (equal d (h-start st req now obs))))
  :hints (("Goal" :in-theory (enable h-decide h-exchange)))))

(local (in-theory (disable r-real h-row wc-run wc-book h-pending h-login
                h-opaque h-ledger h-handle h-decide h-stage h-read r-enter
                ul-session wc-valid h-final ul-lapse)))

(defthm wc-slot
  (implies (wc-scope client req)
           (and (equal (h-pending st req) (wc-run client st))
                (equal (h-ledger st req) (wc-book client st))))
  :hints (("Goal" :in-theory (enable wc-run wc-book h-login h-opaque h-pending h-ledger)))
  :rule-classes nil)

(local (defthm wc-created
  (let* ((req (h-get :req row)) (st (h-get :post row)))
    (implies (r5-evaluation row)
             (equal (h-get :ledger (h-pending st req)) (h-ledger st req))))
  :hints (("Goal" :use (r-real-projections r-real-commit
                 (:instance wc-planned (st (h-get :before row))
                    (req (h-get :req row)) (now (h-get :now row)) (obs (h-get :obs row)))
                 (:instance h-ke2-commits-charge (st (h-get :before row))
                    (req (h-get :req row)) (now (h-get :now row)) (obs (h-get :obs row))))
           :in-theory (e/d (r5-evaluation) (wc-planned))))
  :rule-classes nil))

(defthm wc-early-same
  (implies (and (r-real row) (eq (h-get :op row) :early))
           (and (equal (h-get :post row) (h-get :pre row))
                (equal (h-get :before row) (h-get :pre row))))
  :hints (("Goal" :use (r-real-projections re-early)
           :in-theory (enable rr-enter r-enter h-decide h-exchange h-start
                     h-ke3 h-assertion h-admission h-sign h-installation))))

(defthm wc-rx-saved
  (let ((post (h-get :post row)) (pre (h-get :pre row)) (k (wc-rx-kind client row)))
    (implies (and (r-real row) (not (eq k :outside)))
             (and (implies (eq k :reserve)
                           (equal (h-get :ledger (wc-run client post)) (wc-book client post)))
                  (implies (not k)
                           (and (equal (wc-run client post) (wc-run client pre))
                                (equal (wc-book client post) (wc-book client pre)))))))
  :hints (("Goal" :use (wc-created wc-before re-deny
           (:instance wc-slot (st (h-get :post row)) (req (h-get :req row)))
           (:instance wc-slot (st (h-get :pre row)) (req (h-get :req row)))
           (:instance wc-slot (st (h-get :before row)) (req (h-get :req row))))
           :in-theory (enable wc-rx-kind r5-evaluation)))
  :rule-classes nil)

(defthm wc-held-step
  (let ((k (wc-kind client x st)))
    (implies (and (wc-domain client x st) (wc-held client st s))
             (wc-held client (wc-post client x st) (wc-next k (cadr x) s))))
  :hints (("Goal" :use (wc-physical-step (:instance wc-rx-saved (row (cadr x))))
           :in-theory (disable ul-id ul-a ul-b ul-time ul-ns ul-eps ul-ids h-unlock wc-physical)))
  :rule-classes nil)

(defthm wc-snapshot
  (implies (wc-history initial client clock xs)
           (wc-held client (wc-last initial client xs) (wc-fold initial client xs)))
  :hints (("Goal" :induct (wc-last initial client xs)
           :in-theory (disable wc-kind wc-next wc-post wc-ready wc-l3-step wc-domain wc-held))
          ("Subgoal *1/1" :in-theory (enable wc-held))
          ("Subgoal *1/2" :use ((:instance wc-domain-head (x (car xs)) (xs (cdr xs)))
              (:instance wc-held-step (x (car xs)) (st (wc-last initial client (cdr xs)))
                   (s (wc-fold initial client (cdr xs)))))))
  :rule-classes nil)
