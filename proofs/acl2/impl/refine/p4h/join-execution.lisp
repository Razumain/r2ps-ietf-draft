;; Same execution for accounting, identifier allocation and session cuts.
(in-package "ACL2")
(include-book "ac-horizon")
(include-book "ac-reopen")
(include-book "id-install")
(include-book "id-terminal")
(include-book "end-history")
(include-book "end-replacement")
(local (in-theory (disable h-pending h-provider h-login h-opaque h-current-id
                           h-state-p h-read h-replay-error)))
(defthm ph-identity-step
  (equal (p4h-id-step st x) (ph-post x st))
  :hints (("Goal" :in-theory (enable p4h-id-step ph-post nth))))
(defthm ph-identity-history
  (equal (p4h-id-history initial xs) (ph-run initial xs))
  :hints (("Goal" :induct (ph-run initial xs) :in-theory (disable p4h-id-step))))
(defun ph-control (x)
  (cons (case (car x)
          (:rx 'h-handle-as) (:unlock 'h-unlock) (:retire 'h-retire)
          (:expire 'h-expire) (:cancel 'h-cancel) (:revoke 'h-revoke)
          (:grant 'h-grant) (otherwise nil))
        (cdr x)))
(defthm ph-session-step
  (equal (h7-call st (ph-control x)) (ph-post x st))
  :hints (("Goal" :in-theory (enable h7-call ph-post nth))))
(local
 (defthm ph-session-step-spent
  (implies (and (h-state-p st) (h7-spent-sid sid st))
           (and (h-state-p (ph-post x st)) (h7-spent-sid sid (ph-post x st))))
  :hints (("Goal" :use ((:instance h7-spent-history (inputs (list (ph-control x)))))
           :in-theory (disable ph-control h7-spent-history)))))
(defthm ph-session-history
  (implies (and (h-state-p initial) (h7-spent-sid sid initial))
           (and (h-state-p (ph-run initial xs))
                (h7-spent-sid sid (ph-run initial xs))))
  :hints (("Goal" :induct (ph-run initial xs))))
(defthm ph-session-dead
  (let ((st (ph-run initial xs)))
    (implies (and (h-state-p initial) (h7-spent-sid sid initial)
                  (eq (h-get :mode obs) :2fa) (equal (h-get :sid obs) sid))
             (and (not (h-t-session-key st sid))
                  (not (consp (h-read st wire now obs)))
                  (equal (car (h-handle-as st wire now obs expected)) st))))
  :hints (("Goal" :use ((:instance h7-late-receipt-from-any-suffix (st initial)
                                    (inputs nil))
                         (:instance h7-late-receipt-from-any-suffix
                                    (st (ph-run initial xs)) (inputs nil)))))
  :rule-classes nil)
