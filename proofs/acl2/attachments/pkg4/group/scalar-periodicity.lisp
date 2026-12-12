;; Reduce generator scalars modulo the published order after proving
;; associativity of the corresponding concrete point addition.

(in-package "ACL2")

(include-book "generator-annihilation")
(include-book "scalar-linearity")

(local (include-book "kestrel/arithmetic-light/floor" :dir :system))
(local (include-book "kestrel/arithmetic-light/mod" :dir :system))
(local (include-book "kestrel/arithmetic-light/times" :dir :system))

(local
 (defthm r2ps-sw-mul-infinity
   (equal (ecurve::curve-scalar-* n :infinity p a b) :infinity)
   :hints (("Goal" :in-theory (enable ecurve::curve-scalar-*)
                   :induct (ecurve::curve-scalar-* n :infinity p a b)))))

(defthm r2ps-ec-mul-infinity
  (equal (r2ps-ec-mul n :infinity curve) :infinity)
  :hints (("Goal" :in-theory (enable p384-point-mul p521-point-mul))))

(defthm r2ps-ec-mul-one
  (equal (r2ps-ec-mul 1 point curve) point)
  :hints (("Goal" :in-theory (enable p384-point-mul p521-point-mul))))

(local
 (defthm r2ps-ec-right-identity-for-reduction
   (equal (r2ps-ec-add point :infinity curve) point)
   :hints (("Goal" :in-theory (enable p384-point-add p521-point-add)))))

(local
 (defthm r2ps-ec-order-posp
   (posp (r2ps-ec-order curve))
   :rule-classes (:rewrite :type-prescription)))

(local (in-theory (disable r2ps-ec-mul r2ps-ec-add r2ps-ec-order
                           r2ps-ec-generator r2ps-ec-member-p)))

(defthmd r2ps-ec-generator-mul-multiple-of-order-under-associativity
  (implies (and (r2ps-ec-curve-p curve)
                (r2ps-ec-associative-p curve)
                (natp k))
           (equal (r2ps-ec-mul (* k (r2ps-ec-order curve))
                               (r2ps-ec-generator curve)
                               curve)
                  :infinity))
  :hints (("Goal"
           :use (r2ps-ec-generator-annihilated-by-order
                 (:instance r2ps-ec-mul-compose-under-associativity
                            (m k) (n (r2ps-ec-order curve))
                            (point (r2ps-ec-generator curve)))))))

(local
 (defthm r2ps-ec-quotient-remainder
   (implies (and (natp n) (posp divisor))
            (equal (+ (mod n divisor) (* divisor (floor n divisor)))
                   n))
   :rule-classes nil
   :hints (("Goal" :in-theory (enable mod)))))

(defthmd r2ps-ec-generator-mul-mod-order-under-associativity
  (implies (and (r2ps-ec-curve-p curve)
                (r2ps-ec-associative-p curve)
                (natp n))
           (equal (r2ps-ec-mul (mod n (r2ps-ec-order curve))
                               (r2ps-ec-generator curve)
                               curve)
                  (r2ps-ec-mul n (r2ps-ec-generator curve) curve)))
  :hints (("Goal"
           :use ((:instance r2ps-ec-generator-mul-multiple-of-order-under-associativity
                            (k (floor n (r2ps-ec-order curve))))
                 (:instance r2ps-ec-quotient-remainder
                            (divisor (r2ps-ec-order curve)))
                 (:instance r2ps-ec-mul-add-scalars-under-associativity
                            (m (mod n (r2ps-ec-order curve)))
                            (n (* (r2ps-ec-order curve)
                                  (floor n (r2ps-ec-order curve))))
                            (point (r2ps-ec-generator curve)))))))

(defthmd r2ps-ec-generator-linearity-under-associativity
  (implies (and (r2ps-ec-curve-p curve)
                (r2ps-ec-associative-p curve)
                (natp u1) (natp u2) (natp d))
           (equal (r2ps-ec-add (r2ps-ec-mul u1 (r2ps-ec-generator curve) curve)
                               (r2ps-ec-mul u2 (r2ps-ec-mul d (r2ps-ec-generator curve) curve)
                                           curve)
                               curve)
                  (r2ps-ec-mul (mod (+ u1 (* u2 d)) (r2ps-ec-order curve))
                               (r2ps-ec-generator curve)
                               curve)))
  :hints (("Goal"
           :use ((:instance r2ps-ec-generator-mul-mod-order-under-associativity (n (+ u1 (* u2 d))))
                 (:instance r2ps-ec-mul-add-scalars-under-associativity
                            (m u1) (n (* u2 d)) (point (r2ps-ec-generator curve)))
                 (:instance r2ps-ec-mul-compose-under-associativity
                            (m u2) (n d) (point (r2ps-ec-generator curve)))))))
