(in-package "ACL2")

(include-book "affine-addition")

(local (include-book "kestrel/prime-fields/prime-fields-rules" :dir :system))

(defthm r2ps-sw-member-of-negation
  (implies (and (dm::primep p)
                (< 3 p)
                (natp a)
                (natp b)
                (nist-curve-member-p point p a b))
           (nist-curve-member-p (ecurve::curve-negate point p) p a b))
  :hints (("Goal" :in-theory (enable nist-curve-member-p))))

(defthm r2ps-sw-negate-involution
  (implies (and (dm::primep p)
                (< 3 p)
                (nist-curve-member-p point p a b))
           (equal (ecurve::curve-negate (ecurve::curve-negate point p) p)
                  point))
  :hints (("Goal" :in-theory (enable nist-curve-member-p
                                     ecurve::curve-negate
                                     ecurve::pointp
                                     ecurve::point-in-pxp-p
                                     pfield::fep))))

(defthmd r2ps-sw-add-infinity-iff-negate
  (implies (and (dm::primep p)
                (< 3 p)
                (nist-curve-member-p left p a b)
                (nist-curve-member-p right p a b))
           (iff (equal (ecurve::curve-group-+ left right p a b) :infinity)
                (equal right (ecurve::curve-negate left p))))
  :hints (("Goal" :in-theory (enable nist-curve-member-p
                                     ecurve::curve-group-+
                                     ecurve::curve-negate
                                     ecurve::pointp
                                     ecurve::point-in-pxp-p
                                     pfield::fep))))

(local
 (defthmd r2ps-pfield-sub-of-two-negs
   (implies (and (posp p) (pfield::fep y p))
            (equal (pfield::sub (pfield::neg x p) (pfield::neg y p) p)
                   (pfield::neg (pfield::sub x y p) p)))
   :hints (("Goal" :in-theory (enable pfield::sub pfield::add-of-neg-and-neg)))))

(local
 (defthmd r2ps-pfield-div-of-neg-numerator
   (equal (pfield::div (pfield::neg x p) y p)
          (pfield::neg (pfield::div x y p) p))
   :hints (("Goal" :in-theory (enable pfield::div)))))

(local
 (defthmd r2ps-pfield-div-of-neg-denominator
   (implies (dm::primep p)
            (equal (pfield::div x (pfield::neg y p) p)
                   (pfield::neg (pfield::div x y p) p)))
   :hints (("Goal" :in-theory (enable pfield::div)))))

(defthmd r2ps-sw-negate-of-add
  (implies (and (dm::primep p)
                (< 3 p)
                (nist-curve-member-p left p a b)
                (nist-curve-member-p right p a b))
           (equal (ecurve::curve-negate (ecurve::curve-group-+ left right p a b) p)
                  (ecurve::curve-group-+
                   (ecurve::curve-negate left p)
                   (ecurve::curve-negate right p)
                   p a b)))
  :hints (("Goal"
           :in-theory (e/d (ecurve::curve-group-+
                            ecurve::curve-negate
                            nist-curve-member-p
                            ecurve::pointp
                            ecurve::point-in-pxp-p
                            pfield::fep
                            pfield::add-of-neg-and-neg
                            r2ps-pfield-sub-of-two-negs
                            r2ps-pfield-div-of-neg-numerator
                            r2ps-pfield-div-of-neg-denominator)
                           (pfield::sub
                            pfield::mul-of-sub-arg1
                            pfield::mul-of-sub-arg2
                            pfield::neg-of-add
                            pfield::neg-of-sub)))))
