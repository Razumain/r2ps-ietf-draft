(in-package "ACL2")

(include-book "rfc6979-proof")
(include-book "../group/scalar-periodicity")

(local (include-book "kestrel/arithmetic-light/mod" :dir :system))
(local (include-book "kestrel/arithmetic-light/times" :dir :system))

(local
 (defthm r2ps-ec-finite-when-member-not-infinity
   (implies (and (r2ps-ec-member-p point curve)
                 (not (eq point :infinity)))
            (r2ps-ec-finite-p point curve))
   :hints (("Goal"
            :in-theory (enable p384-valid-point-p p521-valid-point-p
                               p384-curve-member-p p521-curve-member-p
                               nist-curve-member-p ecurve::pointp)))))

(local
 (defthm r2ps-ec-generator-not-infinity
   (not (eq (r2ps-ec-generator curve) :infinity))))

(local
 (defthm r2ps-ec-inverse-private-scalar-product
   (implies (r2ps-ec-private-scalar-p private-key curve)
            (equal (mod (* private-key
                           (pfield::inv private-key (r2ps-ec-order curve)))
                        (r2ps-ec-order curve))
                   1))
   :hints (("Goal"
            :use (:instance pfield::mul-of-inv-arg1
                            (pfield::x private-key)
                            (pfield::p (r2ps-ec-order curve)))
            :in-theory (e/d (pfield::mul)
                            (pfield::mul-of-inv-arg1))))))

; If d*G were the identity then multiplying by the modular inverse of d
; would preserve the identity. Scalar composition and reduction modulo the
; generator order instead give 1*G.
(local
 (defthmd r2ps-ec-private-key-multiple-not-infinity
  (implies (and (r2ps-ec-curve-p curve)
                (r2ps-ec-associative-p curve)
                (r2ps-ec-private-scalar-p private-key curve))
            (not (eq (r2ps-ec-mul private-key (r2ps-ec-generator curve) curve)
                     :infinity)))
   :hints (("Goal"
            :use (r2ps-ec-inverse-private-scalar-product
                  (:instance r2ps-ec-mul-compose-under-associativity
                             (m (pfield::inv private-key (r2ps-ec-order curve)))
                             (n private-key)
                             (point (r2ps-ec-generator curve)))
                  (:instance r2ps-ec-generator-mul-mod-order-under-associativity
                             (n (* (pfield::inv private-key (r2ps-ec-order curve))
                                   private-key))))
            :in-theory (disable r2ps-ec-curve-p r2ps-ec-order
                                r2ps-ec-mul r2ps-ec-finite-p
                                r2ps-ec-member-p r2ps-ec-generator)))))

(defthmd r2ps-ec-public-key-finite-under-associativity
  (implies (and (r2ps-ec-curve-p curve)
                (r2ps-ec-associative-p curve)
                (r2ps-ec-private-scalar-p private-key curve))
           (r2ps-ec-finite-p (r2ps-ec-public-key private-key curve) curve))
  :hints (("Goal"
           :use r2ps-ec-private-key-multiple-not-infinity
           :in-theory (e/d (r2ps-ec-public-key)
                           (r2ps-ec-curve-p r2ps-ec-order
                            r2ps-ec-mul r2ps-ec-finite-p
                            r2ps-ec-member-p r2ps-ec-generator)))))

(local
 (defthm r2ps-ecdsa-linear-at-signature-under-associativity
   (implies (and (r2ps-ec-curve-p curve)
                 (r2ps-ec-associative-p curve)
                 (r2ps-ec-private-scalar-p private-key curve)
                 (natp digest)
                 (r2ps-ecdsa-signature-p signature curve))
            (r2ps-ecdsa-generator-linear-at-signature-p
             digest private-key signature curve))
   :hints (("Goal"
            :use (r2ps-ec-public-key-finite-under-associativity
                  (:instance r2ps-ec-generator-linearity-under-associativity
                             (d private-key)
                             (u1 (mod (* digest
                                         (pfield::inv (cdr signature) (r2ps-ec-order curve)))
                                      (r2ps-ec-order curve)))
                             (u2 (mod (* (car signature)
                                         (pfield::inv (cdr signature) (r2ps-ec-order curve)))
                                      (r2ps-ec-order curve)))))
            :in-theory (e/d (r2ps-ecdsa-generator-linear-at-signature-p
                            r2ps-ec-public-key)
                            (r2ps-ec-generator r2ps-ec-finite-p
                             r2ps-ec-add r2ps-ec-mul))))))

(local
 (defthm r2ps-rfc6979-try-signature-p
   (implies (r2ps-rfc6979-try fuel digest private-key k v curve)
            (r2ps-ecdsa-signature-p
             (r2ps-rfc6979-try fuel digest private-key k v curve) curve))
   :hints (("Goal"
            :induct (r2ps-rfc6979-try fuel digest private-key k v curve)
            :in-theory (e/d (r2ps-rfc6979-try)
                            (r2ps-ecdsa-signature-p))))))

(local
 (defthm r2ps-rfc6979-sign-signature-p
   (implies (r2ps-rfc6979-sign digest private-key curve fuel)
            (r2ps-ecdsa-signature-p
             (r2ps-rfc6979-sign digest private-key curve fuel) curve))
   :hints (("Goal" :in-theory (e/d (r2ps-rfc6979-sign)
                                   (r2ps-ecdsa-signature-p))))))

(defthmd r2ps-rfc6979-sign-verifies-under-associativity
  (let ((signature (r2ps-rfc6979-sign digest private-key curve fuel)))
    (implies (and (r2ps-ec-curve-p curve)
                  (r2ps-ec-associative-p curve)
                  (r2ps-ec-private-scalar-p private-key curve)
                  (natp digest)
                  signature)
             (r2ps-ecdsa-verify-integers
              digest (r2ps-ec-public-key private-key curve) signature curve)))
  :hints (("Goal"
           :use r2ps-rfc6979-sign-verifies-at-linear-signature
           :in-theory (disable r2ps-ec-curve-p r2ps-ec-private-scalar-p
                               r2ps-ecdsa-signature-p))))

(defthmd r2ps-ecdsa-sign-equals-rfc6979-under-associativity
  (let* ((digest (r2ps-ecdsa-message-digest message curve))
         (fuel (expt 2 (r2ps-ec-order-bits curve)))
         (signature (r2ps-rfc6979-sign digest private-key curve fuel)))
    (implies (and (r2ps-ec-curve-p curve)
                  (r2ps-ec-associative-p curve)
                  (r2ps-ecdsa-message-p message)
                  (r2ps-ec-private-scalar-p private-key curve)
                  signature)
             (equal (r2ps-ecdsa-sign message private-key curve)
                    (r2ps-ecdsa-raw-encode signature curve))))
  :hints (("Goal"
           :use r2ps-ecdsa-sign-equals-rfc6979-at-linear-signature
           :in-theory (disable r2ps-ec-curve-p r2ps-ec-private-scalar-p
                               r2ps-ec-order-bits r2ps-ecdsa-signature-p))))
