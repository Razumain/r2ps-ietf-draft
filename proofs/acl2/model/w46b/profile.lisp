; W4.6b. Profiled CSK provider interface over FI events.
; The protected path can only complete authorized R2PS signing calls.
; For :managed, the extension additionally binds caller, registration,
; operation, handle and exact supplied input through completion. These
; are positive contract observations. No device implementation is assumed.
(in-package "ACL2")
(include-book "../mi-service")
(include-book "../fido/witness")
(defun fp-profile (p) (or (eq p :platform) (eq p :managed)))
(defun fp-call (p c input)
  (let ((scope (list :ctx c (list :registration c))) (k (fi-csk c)))
    (case p
      (:platform (list :platform-direct scope k input :completed))
      (:managed (list :webauthn-sign-extension :r2ps-client scope
                      (list :authorized-handle scope k) input
                      (list :completed k input))))))
; Project the assertion without the provider-private support (field 9).
(defun fp-input (e)
  (let ((d (nth 5 e)))
    (cond ((eq (car e) :send)
           (sp-input (cadr e) (caddr e) (cadddr e) (nth 4 e)))
          ((eq (car e) :fi-issue) (fi-outer (cadr e) :challenge :fido (nth 6 e)))
          ((fi-authenticated e)
           (fi-outer (cadr e) :finalize
                     (list (nth 4 d) (take 9 (nth 5 d))) (nth 7 d)))
          ((eq (car e) :fi-fail)
           (fi-outer (cadr e) :finalize
                     (list (nth 4 e) (take 9 (nth 7 e))) (nth 5 e))))))
(defun fp-row (p e i)
  (and (fp-input e) (list i (fp-call p (cadr e) (fp-input e)))))
(defun fp-contract (p tr rows)
  (if (atom tr) (null rows)
    (and (consp rows) (equal (car rows) (fp-row p (car tr) (len (cdr tr))))
         (fp-contract p (cdr tr) (cdr rows)))))
(defun fp-valid (p tr rows)
  (and (fp-profile p) (fi-valid tr) (fp-contract p tr rows)))
(defun fp-observed (p occ rows)
  (member-equal (list (len (cdr occ))
                      (fp-call p (cadar occ) (fp-input (car occ)))) rows))
(defthm fp-at
  (implies (and (fp-contract p tr rows) (sp-occurs occ tr)
                (fp-input (car occ)))
           (fp-observed p occ rows))
  :hints (("Goal" :induct (fp-contract p tr rows)
           :in-theory (e/d (sp-occurs) (fp-input fp-call))))
  :rule-classes nil)
(defthm fp-role
  (implies (fp-profile p)
           (and (not (equal (fi-csk c) (fi-credential client)))
                (equal (car (fp-call p c input))
                       (if (eq p :platform) :platform-direct :webauthn-sign-extension))
                (not (equal (fp-call :platform c input)
                            (fp-call :managed client other)))))
  :rule-classes nil)
(defthm fp-nonempty
  (implies (or (eq (car e) :send) (fi-created e))
           (fp-input e))
  :hints (("Goal" :in-theory (enable fi-authenticated fi-created))))
