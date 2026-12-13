;; Rerun the W7.4b projection unchanged on every receipt. Only the
;; explicit local maintenance operation needs a new service block.
(in-package "ACL2")
(include-book "snapshot")
(include-book "script")

(defun wc-extend (initial client clock xs)
  (if (atom xs) nil
    (let* ((x (car xs)) (st (wc-last initial client (cdr xs)))
           (tr (wc-extend initial client clock (cdr xs))))
      (append (if (eq (car x) :unlock)
                  (if (equal (wc-post client x st) st) nil
                    (list (list :account :c1
                                (list :reopen-admin (nk-epoch (wc-book client st)) 0 t))))
                (r-block "opaque" client :c1 clock x tr))
              tr))))

(local (in-theory (disable r-real h-row wc-run wc-book h-pending h-login
                h-ledger h-handle h-decide h-stage h-read r-enter
                h-provider h-final r-sign-row sp-phase nk-epoch r-n r-header
                ul-block ul-live-id ul-ids ul-time)))

(defthm wc-block-same
  (let* ((k (wc-rx-kind client row)) (st (h-get :pre row)))
    (implies (and (r-real row) (wc-ready k row s clock) (wc-held client st s))
             (equal (r-block "opaque" client :c1 clock (list :rx row) tr)
                    (wc-chunk k row (wc-book client st) clock tr))))
  :hints (("Goal" :use (wc-before wc-settle
           (:instance wc-slot (st (h-get :before row)) (req (h-get :req row)))
           (:instance wc-slot (st (h-get :pre row)) (req (h-get :req row))))
           :in-theory (e/d (r-block r-login r-expiry-view wc-rx-kind wc-valid
                   r-opaque-start r-opaque-finish ul-admit r-task-view ul-lapse)
                   (ul-open))))
  :rule-classes nil)

(local (defthm wc-admin-block
  (and (equal (wc-chunk :unlock row s clock tr)
              (list (list :account :c1 (list :reopen-admin (nk-epoch s) 0 t))))
       (equal (wc-chunk nil row s clock tr) nil))))

(local (in-theory (disable wc-filter wc-chunk wc-book wc-ready wc-held wc-rx-kind
                  wc-fold wc-last wc-post r-block h-unlock)))
(defthm wc-extends-projection
  (implies (wc-history initial client clock xs)
           (equal (wc-alpha initial client clock xs) (wc-extend initial client clock xs)))
  :hints (("Goal" :induct (wc-alpha initial client clock xs))
          ("Subgoal *1/2" :use ((:instance wc-snapshot (xs (cdr xs)))
                     (:instance wc-block-same (row (cadar xs))
                        (s (wc-fold initial client (cdr xs)))
                        (tr (wc-extend initial client clock (cdr xs)))))))
  :rule-classes nil)
