;; W7.3 local handler projections, evaluated through actual attachments.
(in-package "ACL2")
(include-book "policy")

(assert-event
 (let ((obs '((:allow . t) (:compliance-ok . t))))
   (and (h-policy "create_session" "opaque" "evaluate" nil obs)
        (not (h-policy "create_session" "opaque" "evaluate" nil (h-put :allow nil obs)))
        (not (h-policy "2fa_update" "fido2" "challenge" nil (h-put :compliance-ok 1 obs)))
        (not (h-policy-commit t nil "create_session" "opaque" "evaluate" nil obs))
        (not (h-policy-commit nil t "create_session" "opaque" "evaluate" nil obs))
        (not (h-admit nil obs))
        (h-admit nil (h-put :admit t obs)))))

(assert-event
 (and (eq (h-challenge nil nil) :live) (eq (h-challenge nil t) :live)
      (eq (h-challenge t nil) :failed) (eq (h-challenge t t) :consumed)
      (eq (h-challenge t 1) :failed)))

; N=1, K=2. A release consumes the sole credit. Settlement after failure
; keeps the charge. Unlock lifts the temporary lock without resetting K.
(assert-event
 (let* ((p '(1 . 2)) (start (h-initial))
        (one (h-budget :reserve start p))
        (closed (h-budget :failure one p))
        (opened (h-budget :unlock closed p))
        (last (h-budget :reserve opened p))
        (blocked (h-budget :expire last p)))
   (and (equal start '(0 0 0 0 (0 0 0 nil)))
        (equal one '(0 0 1 0 (1 0 1 :released)))
        (not (h-budget :reserve one p))
        (not (h-budget :failure closed p))
        (not (h-budget :reserve closed p))
        (not (h-blocked closed p))
        (equal opened '(0 1 1 0 (0 1 1 nil)))
        (equal last '(0 1 2 0 (1 1 2 :released)))
        (not (h-blocked last p))
        (h-blocked blocked p)
        (not (h-budget :unlock blocked p))
        (not (h-budget :reserve blocked p))
        (not (h-budget :success blocked p)))))

; A successful last run starts a fresh interval even on admission refusal.
(assert-event
 (let* ((p '(1 . 1)) (one (h-budget :reserve (h-initial) p))
        (settled (h-budget :success one p)))
   (and (equal settled '(1 0 0 0 (0 0 1 nil)))
        (not (h-admit nil '((:allow . t) (:compliance-ok . t) (:admit . nil))))
        (not (h-budget :success settled p))
        (equal (h-budget :reserve settled p) '(1 0 1 0 (1 0 2 :released))))))

; Admin reopening while a run is live invalidates the old phase.
(assert-event
 (let* ((p '(1 . 3)) (one (h-budget :reserve (h-initial) p))
        (opened (h-budget :unlock one p)))
   (and (equal opened '(0 1 1 0 (0 1 1 nil)))
        (not (h-budget :success opened p))
        (not (h-budget :unlock opened p))
        (not (h-budget :release opened p)))))

(assert-event
 (and (not (h-budget :reserve nil '(2 . 5)))
      (not (h-budget :reserve (h-initial) '(0 . 1)))
      (not (h-budget :reserve (h-initial) '(1 2)))
      (not (h-budget :reserve '(0 0 1 1 (1 0 1 :reserved)) '(2 . 5)))
      (h-blocked nil '(2 . 5))))
