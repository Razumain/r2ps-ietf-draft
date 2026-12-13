(in-package "ACL2")
(include-book "rows")

(local (in-theory (disable r-real h-row h-pending h-login h-opaque
                            ul-lapse h-commit h-stage h-read h-decide h-handle)))

(defthm wc-reserve
  (let ((st (h-get :before row)) (post (h-get :post row)))
    (implies (and (r-real row) (eq (wc-rx-kind client row) :reserve))
             (and (rc-release row) (rc-payment row)
                  (h-account :reserve (wc-book client st) (h-get :params st))
                  (equal (wc-book client post)
                         (h-account :reserve (wc-book client st) (h-get :params st))))))
  :hints (("Goal" :use (r5-actual rc-accounted)
           :in-theory (e/d (wc-rx-kind r5-evaluation h-opaque rc-release
                         h-ledger h-current-id)
                      (rc-payment h-authority-error h-first-result h-first-body
                       h-nonempty-bytes h-allowed))))
  :rule-classes nil)

;; The successful admin event is witnessed by a change of state. The
;; trusted local authorization is checked on this exact pre-unlock ledger.
(defun wc-subject (client st)
  (let ((slot (h-slot-id client "opaque")))
    (list slot (h-get :gen (h-row :slots slot st)) (wc-book client st))))

(defthm wc-unlock
  (let* ((post (h-unlock st client now permit))
         (s (wc-book client st)) (next (h-account :unlock s (h-get :params st))))
    (implies (not (equal post st))
             (and (h-local-scope st client :unlock (wc-subject client st) now permit)
                  (not (h-account-open s)) next
                  (equal (wc-book client post) next)
                  (equal (h-get :params post) (h-get :params st))
                  (equal (h-get :runs post) (h-get :runs st)))))
  :hints (("Goal" :in-theory (enable h-unlock)))
  :rule-classes nil)
