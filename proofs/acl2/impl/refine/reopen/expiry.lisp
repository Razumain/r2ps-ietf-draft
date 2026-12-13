;; Connect a real deadline crossing to the policy settlement in h-stage.
(in-package "ACL2")
(include-book "rows")

(local
 (defthm wc-extra
   (and (equal (h-get :ledger (list (cons :ledger v) (cons :terminal t1))) v)
        (not (h-get :session (list (cons :ledger v) (cons :terminal t1)))))
   :hints (("Goal" :in-theory (enable h-get h-map)))))

(local
 (defthm wc-drop
   (not (assoc-equal k (h-drop k x)))
   :hints (("Goal" :induct (h-drop k x) :in-theory (enable h-drop)))))

(local
 (defthm wc-missing
   (not (h-get k (h-drop k x)))
   :hints (("Goal" :in-theory (enable h-get h-map)))))

(local
 (defthm wc-insert
   (and (equal (h-pending (h-insert st req now) req) (h-pending st req))
        (equal (h-ledger (h-insert st req now) req) (h-ledger st req)))
   :hints (("Goal" :in-theory (enable h-insert h-row)))))

(local
 (defthm wc-expired-ledger
   (let ((post (h-finish st (h-put :sid sid req)
                        (list (cons :ledger v) (cons :terminal nil)))))
     (implies v
              (and (not (h-pending post req))
                   (equal (h-ledger post req) v)
                   (equal (h-get :params post) (h-get :params st)))))
   :hints (("Goal" :in-theory (enable h-row h-finish h-store h-delete)))))

(defthm wc-stage-ledger
  (let* ((before (h-stage st req now)) (run (h-pending st req))
         (lapse (and run (not (h-pending before req))))
         (end (h-get :expires run)) (s (h-ledger st req))
         (next (h-account :expire s (h-get :params st))))
    (implies (and (h-login req) (h-opaque req))
             (and (equal (h-get :params before) (h-get :params st))
                  (if lapse
                      (and (natp now) (natp end) (<= end now) next
                           (equal (h-ledger before req) next))
                    (and (equal (h-ledger before req) s)
                         (equal (h-pending before req) run))))))
  :hints (("Goal" :in-theory (e/d (h-stage h-expire h-insert h-row h-finish
                                      h-delete h-store)
                           (h-prune h-replay-key))))
  :rule-classes nil)

(defthm wc-before
  (let* ((pre (h-get :pre row)) (req (h-get :req row))
         (now (h-get :now row)) (before (h-get :before row))
         (s (wc-book client pre)) (p (h-get :params pre)))
    (implies (and (r-real row) (wc-scope client req))
             (and (equal (h-get :params before) p)
                  (if (ul-lapse row)
                      (and (natp now) (natp (h-get :expires (h-pending pre req)))
                           (<= (h-get :expires (h-pending pre req)) now)
                           (h-account :expire s p)
                           (equal (wc-book client before) (h-account :expire s p)))
                    (and (equal (wc-book client before) s)
                         (equal (h-pending before req) (h-pending pre req)))))))
  :hints (("Goal" :use (r-real-projections
                  (:instance wc-stage-ledger (st (h-get :pre row))
                        (req (h-get :req row)) (now (h-get :now row))))
           :in-theory (e/d (ul-lapse h-opaque) (h-login h-pending h-row
                   r-real h-decide h-handle h-read r-enter h-stage))))
  :rule-classes nil)
