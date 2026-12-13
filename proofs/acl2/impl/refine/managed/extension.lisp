;; Managed CSK, W7.4c follow-up. Specify the three sign-extension
;; completions independently of the FI trace and the r-calls projector.
;; These are contract observations, not a WebAuthn implementation.
(in-package "ACL2")
(include-book "../platform/main")

(defun um-open-input (first)
  (fi-outer :c1 :challenge :fido (r-n first nil)))

(defun um-final-input (first final)
  (let* ((ch (uf-challenge first))
         (a (fi-assertion :c1 ch (fi-uv :c1 ch))))
    (fi-outer :c1 :finalize (list (fi-token :c1 ch 0) (take 9 a)) (r-n final nil))))

(defun um-sign-input (send)
  (sp-input :c1 (ul-sid send) (r-label send) (r-n send nil)))

(defun um-operation (i input)
  (let ((scope '(:ctx :c1 (:registration :c1))) (k (fi-csk :c1)))
    (list i (list :webauthn-sign-extension :r2ps-client scope
                  (list :authorized-handle scope k) input
                  (list :completed k input)))))

;; The three empty positions correspond to close, accept and network
;; receipt. Only the original emission invokes a private-service signer.
(defun um-operations (first final send)
  (list nil nil nil (um-operation 2 (um-sign-input send))
        (um-operation 1 (um-final-input first final))
        (um-operation 0 (um-open-input first))))

(defthm um-operation-exact
  (and (equal (um-operation i input) (list i (fp-call :managed :c1 input)))
       (not (equal (um-operation i input) (list j (fp-call :platform c other))))
       (not (equal (fi-csk :c1) (fi-credential c))))
  :hints (("Goal" :in-theory (enable fp-call fi-credential)))
  :rule-classes nil)

(local (in-theory
        (e/d (uf-fields uf-challenge uf-terminal uf-args ul-id ul-sid ul-session
              rx-run uf-chunk uf-sequence uf-front r-fido-start r-fido-finish
              r-task-view r-request fi-slot fi-log fi-state fi-op fi-created
              fi-authenticated fp-row fp-call fp-input r-calls)
             (r-label r-n r-iv sp-box sp-input h-pending h-provider
              fi-outer fi-assertion fi-uv fi-ka fi-token uf-inputs ul-end))))

(defthm um-call-prefix
  (let ((front (uf-sequence (uf-front first final send))))
    (implies (uf-fields first final send row)
             (and (equal (len front) 3)
                  (equal (r-calls :managed front) (cdddr (um-operations first final send)))
                  (equal (fp-input (car front)) (um-sign-input send))
                  (equal (fp-input (cadr front)) (um-final-input first final))
                  (equal (fp-input (caddr front)) (um-open-input first)))))
  :hints (("Goal" :in-theory (enable fi-outer sp-input)))
  :rule-classes nil)
