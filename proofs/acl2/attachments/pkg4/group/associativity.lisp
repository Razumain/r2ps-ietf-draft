(in-package "ACL2")

(include-book "assoc-exceptional")
(include-book "affine-cancellation")
(include-book "scalar-linearity")
(include-book "../group-regular/inner-tangent-associativity")

(local
 (defthm r2ps-sw-member-finite-iff-not-infinity
   (implies (nist-curve-member-p point p a b)
            (equal (consp point) (not (eq point :infinity))))
   :hints (("Goal" :in-theory (enable nist-curve-member-p ecurve::pointp)))))

(local
 (defthmd r2ps-sw-sum-finite-iff-not-infinity
   (implies (and (dm::primep p)
                 (< 3 p)
                 (natp a) (natp b)
                 (nist-curve-member-p left p a b)
                 (nist-curve-member-p right p a b))
            (equal (consp (ecurve::curve-group-+ left right p a b))
                   (not (eq (ecurve::curve-group-+ left right p a b) :infinity))))
   :hints (("Goal"
            :use (:instance r2ps-sw-member-finite-iff-not-infinity
                            (point (ecurve::curve-group-+ left right p a b)))
            :in-theory (disable r2ps-sw-finite-add-characterization)))))

(local
 (defthm r2ps-sw-same-x-nonvertical-is-identical
   (implies (and (dm::primep p)
                 (< 3 p)
                 (nist-curve-member-p left p a b)
                 (nist-curve-member-p right p a b)
                 (consp left) (consp right)
                 (equal (car left) (car right))
                 (consp (ecurve::curve-group-+ left right p a b)))
            (equal left right))
   :rule-classes nil
   :hints (("Goal" :use r2ps-sw-equal-x-cases
                    :in-theory (enable ecurve::curve-group-+)))))

(local
 (defthmd r2ps-sw-associative-when-any-sum-vertical
   (let* ((left-sum (ecurve::curve-group-+ first second p a b))
          (right-sum (ecurve::curve-group-+ second third p a b))
          (left-bracketed (ecurve::curve-group-+ left-sum third p a b))
          (right-bracketed (ecurve::curve-group-+ first right-sum p a b)))
     (implies (and (dm::primep p)
                   (< 3 p)
                   (pfield::fep a p) (pfield::fep b p)
                   (not (equal (r2ps-sw-discriminant-factor a b p) 0))
                   (nist-curve-member-p first p a b)
                   (nist-curve-member-p second p a b)
                   (nist-curve-member-p third p a b)
                   (or (eq left-sum :infinity)
                       (eq right-sum :infinity)
                       (eq left-bracketed :infinity)
                       (eq right-bracketed :infinity)))
              (equal left-bracketed right-bracketed)))
   :hints (("Goal"
            :use (r2ps-sw-associative-when-left-inner-vertical
                  r2ps-sw-associative-when-right-inner-vertical
                  r2ps-sw-outer-vertical-left
                  r2ps-sw-outer-vertical-right
                  (:instance r2ps-sw-add-cancel-right
                             (left first) (right second))
                  (:instance r2ps-sw-add-cancel-right
                             (left third) (right second))
                  (:instance r2ps-sw-add-commutative
                             (left third) (right second)))
            :in-theory (enable pfield::fep)))))

(local
 (defthmd r2ps-sw-associative-when-matching-endpoints
   (implies (and (dm::primep p)
                 (< 3 p)
                 (pfield::fep a p) (pfield::fep b p)
                 (not (equal (r2ps-sw-discriminant-factor a b p) 0))
                 (nist-curve-member-p first p a b)
                 (nist-curve-member-p second p a b)
                 (nist-curve-member-p third p a b)
                 (consp first) (consp third)
                 (equal (car first) (car third)))
            (equal (ecurve::curve-group-+
                    (ecurve::curve-group-+ first second p a b) third p a b)
                   (ecurve::curve-group-+
                    first (ecurve::curve-group-+ second third p a b) p a b)))
   :hints (("Goal"
            :use (r2ps-sw-associative-when-equal-endpoint-x
                  (:instance r2ps-sw-add-cancel-right (left second) (right first))
                  (:instance r2ps-sw-add-cancel-right (left second) (right third)))
            :in-theory (enable pfield::fep)))))

; The only cases left after removing identities and vertical results have
; finite inputs and sums. A nonvertical inner sum of equal-x inputs means
; the adjacent inputs coincide. Matching endpoint x is already covered.
(defthmd r2ps-sw-add-associative-away-from-adjacent-coincidences
  (implies (and (dm::primep p)
                (< 3 p)
                (pfield::fep a p) (pfield::fep b p)
                (not (equal (r2ps-sw-discriminant-factor a b p) 0))
                (nist-curve-member-p first p a b)
                (nist-curve-member-p second p a b)
                (nist-curve-member-p third p a b)
                (not (equal first second))
                (not (equal second third)))
           (equal (ecurve::curve-group-+
                   (ecurve::curve-group-+ first second p a b) third p a b)
                  (ecurve::curve-group-+
                   first (ecurve::curve-group-+ second third p a b) p a b)))
  :hints (("Goal"
           :use (r2ps-sw-associative-with-infinity-input
                 r2ps-sw-associative-when-any-sum-vertical
                 r2ps-sw-associative-when-matching-endpoints
                 (:instance r2ps-sw-same-x-nonvertical-is-identical
                            (left first) (right second))
                 (:instance r2ps-sw-same-x-nonvertical-is-identical
                            (left second) (right third))
                 (:instance r2ps-sw-add-associative-pairwise-distinct-finite
                            (middle second) (last third)))
           :in-theory (e/d (pfield::fep r2ps-sw-sum-finite-iff-not-infinity)
                           (r2ps-sw-finite-add-characterization)))))

(defthmd r2ps-sw-add-associative-when-adjacent-coincidences
  (implies (and (dm::primep p)
                (< 3 p)
                (pfield::fep a p) (pfield::fep b p)
                (not (equal (r2ps-sw-discriminant-factor a b p) 0))
                (nist-curve-member-p first p a b)
                (nist-curve-member-p second p a b)
                (nist-curve-member-p third p a b)
                (or (equal first second) (equal second third)))
           (equal (ecurve::curve-group-+
                   (ecurve::curve-group-+ first second p a b) third p a b)
                  (ecurve::curve-group-+
                   first (ecurve::curve-group-+ second third p a b) p a b)))
  :hints (("Goal"
           :use (r2ps-sw-associative-with-infinity-input
                 r2ps-sw-associative-when-any-sum-vertical
                 r2ps-sw-associative-when-matching-endpoints
                 (:instance r2ps-sw-add-associative-inner-left-tangent-finite
                            (middle second) (last third))
                 (:instance r2ps-sw-add-associative-inner-right-tangent-finite
                            (first first) (middle second)))
           :in-theory (e/d (pfield::fep r2ps-sw-sum-finite-iff-not-infinity)
                           (r2ps-sw-finite-add-characterization)))))

(defthmd r2ps-sw-add-associative
  (implies (and (dm::primep p)
                (< 3 p)
                (pfield::fep a p) (pfield::fep b p)
                (not (equal (r2ps-sw-discriminant-factor a b p) 0))
                (nist-curve-member-p first p a b)
                (nist-curve-member-p second p a b)
                (nist-curve-member-p third p a b))
           (equal (ecurve::curve-group-+
                   (ecurve::curve-group-+ first second p a b) third p a b)
                  (ecurve::curve-group-+
                   first (ecurve::curve-group-+ second third p a b) p a b)))
  :hints (("Goal"
           :use (r2ps-sw-add-associative-away-from-adjacent-coincidences
                 r2ps-sw-add-associative-when-adjacent-coincidences))))

(defthmd r2ps-ec-add-associative
  (implies (and (r2ps-ec-curve-p curve)
                (r2ps-ec-member-p first curve)
                (r2ps-ec-member-p second curve)
                (r2ps-ec-member-p third curve))
           (equal (r2ps-ec-add (r2ps-ec-add first second curve) third curve)
                  (r2ps-ec-add first (r2ps-ec-add second third curve) curve)))
  :hints (("Goal"
           :use ((:instance r2ps-sw-add-associative
                            (p *p384-p*) (a *p384-a*) (b *p384-b*))
                 (:instance r2ps-sw-add-associative
                            (p *p521-p*) (a *p521-a*) (b *p521-b*))
                 r2ps-p384-discriminant-nonzero
                 r2ps-p521-discriminant-nonzero)
           :in-theory (enable p384-point-add p521-point-add
                              p384-curve-member-p p521-curve-member-p
                              pfield::fep))))

(defthm r2ps-ec-associative-for-supported-curves
  (implies (r2ps-ec-curve-p curve)
           (r2ps-ec-associative-p curve))
  :hints (("Goal"
           :in-theory (e/d (r2ps-ec-associative-p r2ps-ec-add-associative)
                           (r2ps-ec-associative-p-necc r2ps-ec-add
                            r2ps-ec-member-p r2ps-ec-curve-p)))))

(defthm r2ps-p384-addition-associative
  (r2ps-ec-associative-p :p384))

(defthm r2ps-p521-addition-associative
  (r2ps-ec-associative-p :p521))
