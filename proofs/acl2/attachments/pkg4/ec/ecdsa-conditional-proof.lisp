(in-package "ACL2")

(include-book "ecdsa-scalar-proof")

(local (include-book "kestrel/arithmetic-light/mod" :dir :system))

(defthmd r2ps-ecdsa-scalar-of-sign-with-k
  (implies (r2ps-ecdsa-sign-with-k digest private-key nonce curve)
           (let* ((order (r2ps-ec-order curve))
                  (signature (r2ps-ecdsa-sign-with-k digest private-key nonce curve))
                  (inverse (pfield::inv (cdr signature) order))
                  (u1 (mod (* digest inverse) order))
                  (u2 (mod (* (car signature) inverse) order)))
             (equal (mod (+ u1 (* u2 private-key)) order) nonce)))
  :hints (("Goal"
           :use ((:instance r2ps-ecdsa-signing-scalar-equation
                            (order (r2ps-ec-order curve))
                            (r (car (r2ps-ecdsa-sign-with-k digest private-key nonce curve)))
                            (s (cdr (r2ps-ecdsa-sign-with-k digest private-key nonce curve)))))
           :in-theory (e/d (r2ps-ecdsa-sign-with-k pfield::fep)
                           (r2ps-ec-finite-p r2ps-ec-mul r2ps-ec-generator)))))

(local
 (defthmd r2ps-ecdsa-sign-with-k-facts
   (implies (r2ps-ecdsa-sign-with-k digest private-key nonce curve)
            (and (r2ps-ec-curve-p curve)
                 (natp digest)
                 (r2ps-ec-private-scalar-p private-key curve)
                 (r2ps-ecdsa-signature-p
                  (r2ps-ecdsa-sign-with-k digest private-key nonce curve) curve)
                 (r2ps-ec-finite-p
                  (r2ps-ec-mul nonce (r2ps-ec-generator curve) curve) curve)
                 (equal (car (r2ps-ecdsa-sign-with-k digest private-key nonce curve))
                        (mod (car (r2ps-ec-mul nonce (r2ps-ec-generator curve) curve))
                             (r2ps-ec-order curve)))))
   :hints (("Goal"
            :in-theory (e/d (r2ps-ecdsa-sign-with-k)
                            (r2ps-ec-finite-p
                             r2ps-ec-mul
                             r2ps-ec-generator))))))

; The ordinary signing equation yields verification once scalar addition,
; scalar composition, and reduction modulo the generator order hold for
; the verifier's linear combination. State that point equality explicitly.
; The public signer in ecdsa.lisp independently postchecks verification.
(defthmd r2ps-ecdsa-sign-with-k-verifies-under-generator-linearity
  (let* ((generator (r2ps-ec-generator curve))
         (order (r2ps-ec-order curve))
         (public-key (r2ps-ec-public-key private-key curve))
         (signature (r2ps-ecdsa-sign-with-k digest private-key nonce curve))
         (inverse (pfield::inv (cdr signature) order))
         (u1 (mod (* digest inverse) order))
         (u2 (mod (* (car signature) inverse) order)))
    (implies (and signature
                  (r2ps-ec-finite-p public-key curve)
                  (equal (r2ps-ec-add (r2ps-ec-mul u1 generator curve)
                                      (r2ps-ec-mul u2 public-key curve)
                                      curve)
                         (r2ps-ec-mul (mod (+ u1 (* u2 private-key)) order)
                                      generator curve)))
             (r2ps-ecdsa-verify-integers digest public-key signature curve)))
  :hints (("Goal"
           :use (r2ps-ecdsa-scalar-of-sign-with-k r2ps-ecdsa-sign-with-k-facts)
           :in-theory (e/d (r2ps-ecdsa-verify-integers)
                           (r2ps-ec-add
                            r2ps-ec-mul
                            r2ps-ec-finite-p
                            r2ps-ec-generator
                            r2ps-ec-order
                            r2ps-ecdsa-signature-p)))))
