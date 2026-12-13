; W5.3. Load beside the complete W4.1 and V1 models. Compare
; independent observations of the successful service example.
(in-package "ACL2")
(include-book "witness")
(include-book "../fido/witness")

; This is one checked projection of the two success examples. The
; spike does not track the final request nonce separately from KE3.
; No general refinement of the two trace alphabets is asserted.
(defthm ra-v1-example
  (let* ((created (car *sp-starts*)) (confirmed (cadr *sp-starts*))
         (accepted (car *sp-once*))
         (final-q (cadr (ra-at 1 *ra-run*)))
         (session-data (nth 4 (cadddr (ra-at 4 *ra-run*))))
         (sign-q (cadr (ra-at 6 *ra-run*))))
    (and (sp-nk-valid *sp-once* *sp-params*)
         (ra-valid t *ra-cfg* *ra-run*) (ra-c2 t *ra-run*)
         (ra-example 4 0 2 *ra-a1*) (ra-example 10 5 7 *ra-a2*)
         (equal (car confirmed) :confirm) (equal (nth 4 confirmed) :ke3-ok)
         (equal (car created) :establish)
         (equal (cadr created) (caddr (car final-q)))
         (equal (nth 4 final-q) :create-session)
         (equal (nth 5 final-q) :ke3)
         (equal (caddr created) (nth 3 session-data))
         (equal (cadddr created) (nth 7 session-data))
         (equal (nth 4 created) (nth 9 session-data))
         (equal (car accepted) :accept)
         (equal (nth 4 sign-q) :sign)
         (equal (cadr accepted) (caddr (car sign-q)))
         (equal (caddr accepted) (nth 3 sign-q))
         (equal (cadddr accepted) (nth 5 sign-q))
         (equal (nth 4 accepted) (list (nth 7 sign-q) (cadr sign-q)))))
  :rule-classes nil)
