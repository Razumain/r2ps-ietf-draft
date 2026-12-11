(in-package "ACL2")

(include-book "ecdsa")
(include-book "ecdsa-conditional-proof")

(local (include-book "kestrel/arithmetic-light/mod" :dir :system))

; State precisely the curve-group law used to verify one signature for
; the public key derived from PRIVATE-KEY. The hypothesis also checks that
; the public key and signature pass their usual validation.
(defund r2ps-ecdsa-generator-linear-at-signature-p
    (digest private-key signature curve)
  (declare (xargs :guard t
                  :guard-hints (("Goal"
                                 :in-theory (e/d (pfield::fep)
                                                 (r2ps-ec-finite-p
                                                  r2ps-ec-member-p
                                                  r2ps-ec-mul
                                                  r2ps-ec-add
                                                  r2ps-ec-generator))))))
  (and (r2ps-ec-curve-p curve)
       (natp digest)
       (r2ps-ec-private-scalar-p private-key curve)
       (r2ps-ecdsa-signature-p signature curve)
       (let ((public-key (r2ps-ec-public-key private-key curve)))
         (and (r2ps-ec-finite-p public-key curve)
              (let* ((generator (r2ps-ec-generator curve))
                     (order (r2ps-ec-order curve))
                     (inverse (pfield::inv (cdr signature) order))
                     (u1 (mod (* digest inverse) order))
                     (u2 (mod (* (car signature) inverse) order)))
                (equal (r2ps-ec-add (r2ps-ec-mul u1 generator curve)
                                    (r2ps-ec-mul u2 public-key curve)
                                    curve)
                       (r2ps-ec-mul (mod (+ u1 (* u2 private-key)) order)
                                    generator curve)))))))

(local
 (defthm r2ps-ecdsa-sign-with-k-verifies-at-linear-signature
   (implies (and (r2ps-ecdsa-sign-with-k digest private-key nonce curve)
                 (r2ps-ecdsa-generator-linear-at-signature-p
                  digest private-key
                  (r2ps-ecdsa-sign-with-k digest private-key nonce curve)
                  curve))
            (r2ps-ecdsa-verify-integers
             digest (r2ps-ec-public-key private-key curve)
             (r2ps-ecdsa-sign-with-k digest private-key nonce curve)
             curve))
   :hints (("Goal"
            :use r2ps-ecdsa-sign-with-k-verifies-under-generator-linearity
            :in-theory (enable r2ps-ecdsa-generator-linear-at-signature-p)))))

(local
 (defthm r2ps-rfc6979-try-verifies-at-linear-signature
   (let ((signature (r2ps-rfc6979-try fuel digest private-key k v curve)))
     (implies (and signature
                   (r2ps-ecdsa-generator-linear-at-signature-p
                    digest private-key signature curve))
              (r2ps-ecdsa-verify-integers
               digest (r2ps-ec-public-key private-key curve) signature curve)))
   :hints (("Goal" :induct (r2ps-rfc6979-try fuel digest private-key k v curve)
                    :in-theory (enable r2ps-rfc6979-try)))))

(defthmd r2ps-rfc6979-sign-verifies-at-linear-signature
  (let ((signature (r2ps-rfc6979-sign digest private-key curve fuel)))
    (implies (and signature
                  (r2ps-ecdsa-generator-linear-at-signature-p
                   digest private-key signature curve))
             (r2ps-ecdsa-verify-integers
              digest (r2ps-ec-public-key private-key curve) signature curve)))
  :hints (("Goal" :in-theory (enable r2ps-rfc6979-sign))))

(local
 (defthm r2ps-ecdsa-signature-p-when-linear
   (implies (r2ps-ecdsa-generator-linear-at-signature-p
             digest private-key signature curve)
            (r2ps-ecdsa-signature-p signature curve))
   :hints (("Goal"
            :in-theory (e/d (r2ps-ecdsa-generator-linear-at-signature-p)
                            (r2ps-ecdsa-signature-p))))))

; A successful ordinary RFC 6979 candidate passes the public signer's
; postcheck when the required group law holds at that candidate.
(defthmd r2ps-ecdsa-sign-equals-rfc6979-at-linear-signature
  (let* ((digest (r2ps-ecdsa-message-digest message curve))
         (fuel (expt 2 (r2ps-ec-order-bits curve)))
         (signature (r2ps-rfc6979-sign digest private-key curve fuel)))
    (implies (and (r2ps-ec-curve-p curve)
                  (r2ps-ecdsa-message-p message)
                  (r2ps-ec-private-scalar-p private-key curve)
                  signature
                  (r2ps-ecdsa-generator-linear-at-signature-p
                   digest private-key signature curve))
             (equal (r2ps-ecdsa-sign message private-key curve)
                    (r2ps-ecdsa-raw-encode signature curve))))
  :hints (("Goal"
           :use (:instance r2ps-rfc6979-sign-verifies-at-linear-signature
                           (digest (r2ps-ecdsa-message-digest message curve))
                           (fuel (expt 2 (r2ps-ec-order-bits curve))))
           :in-theory (e/d (r2ps-ecdsa-sign r2ps-ecdsa-verify)
                           (r2ps-ecdsa-signature-p
                            r2ps-ecdsa-message-p
                            r2ps-ec-order-bits
                            r2ps-ec-private-scalar-p)))))
