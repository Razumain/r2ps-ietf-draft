;; Reversing a translation by a point does not require associativity.

(in-package "ACL2")

(include-book "chord-reversal")
(include-book "curve-negation")
(include-book "../group-regular/nonsingularity")

(local (include-book "kestrel/prime-fields/prime-fields-rules" :dir :system))

(local
 (defthmd r2ps-sw-sum-with-anchor-abscissa
   (implies (and (posp p)
                 (pfield::fep (cdr left) p)
                 (consp left) (consp right)
                 (consp (ecurve::curve-group-+ left right p a b))
                 (equal (car (ecurve::curve-group-+ left right p a b)) (car left)))
            (equal (ecurve::curve-group-+ left right p a b)
                   (ecurve::curve-negate left p)))
   :hints (("Goal"
            :use r2ps-sw-finite-add-is-line-sum
            :in-theory (enable r2ps-sw-line-sum
                               r2ps-sw-line-value-at-anchor
                               ecurve::curve-negate)))))

(local
 (defthmd r2ps-sw-repeated-anchor-derivative
   (implies (and (dm::primep p)
                 (< 3 p)
                 (nist-curve-member-p left p a b)
                 (nist-curve-member-p right p a b)
                 (consp left) (consp right)
                 (consp (ecurve::curve-group-+ left right p a b))
                 (equal (car (ecurve::curve-group-+ left right p a b)) (car left)))
            (equal (r2ps-sw-curve-derivative (car left) p a)
                   (pfield::mul (pfield::mul 2 (cdr left) p)
                                (r2ps-sw-chord-slope left right p a)
                                p)))
   :hints (("Goal"
            :use r2ps-sw-chord-derivative-at-left
            :in-theory (e/d (r2ps-sw-member-coordinate-feps)
                            (pfield::sub
                             pfield::mul-commutative-2 pfield::mul-associative))))))

(local
 (defthmd r2ps-sw-repeated-anchor-nonzero-ordinate
   (implies (and (dm::primep p)
                 (< 3 p)
                 (pfield::fep a p) (pfield::fep b p)
                 (not (equal (r2ps-sw-discriminant-factor a b p) 0))
                 (nist-curve-member-p left p a b)
                 (nist-curve-member-p right p a b)
                 (consp left) (consp right)
                 (consp (ecurve::curve-group-+ left right p a b))
                 (equal (car (ecurve::curve-group-+ left right p a b)) (car left)))
            (not (equal (cdr left) 0)))
   :hints (("Goal"
            :use (r2ps-sw-repeated-anchor-derivative
                  (:instance r2ps-sw-nonzero-derivative-at-root (x (car left)))
                  (:instance r2ps-sw-affine-member-equation (point left)))
            :in-theory (enable r2ps-sw-member-coordinate-feps
                               r2ps-sw-curve-derivative)))))

(local
 (defthmd r2ps-sw-chord-line-hits-right
   (implies (and (dm::primep p)
                 (< 3 p)
                 (nist-curve-member-p left p a b)
                 (nist-curve-member-p right p a b)
                 (consp left) (consp right)
                 (consp (ecurve::curve-group-+ left right p a b)))
            (equal (r2ps-sw-line-value (r2ps-sw-chord-slope left right p a)
                                       (car left) (cdr left) (car right) p)
                   (cdr right)))
   :hints (("Goal"
            :use (r2ps-sw-chord-line
                  (:instance r2ps-sw-member-coordinate-feps (point left))
                  (:instance r2ps-sw-member-coordinate-feps (point right)))
            :in-theory (e/d (r2ps-sw-line-value pfield::fep)
                            (pfield::sub pfield::mul-of-sub-arg1
                                pfield::mul-of-sub-arg2))))))

(local
 (defthmd r2ps-sw-self-negative-ordinate-is-zero
   (implies (and (dm::primep p)
                 (< 3 p)
                 (pfield::fep y p))
            (equal (equal y (pfield::neg y p))
                   (equal y 0)))
   :hints (("Goal"
            :use (:instance pfield::add-of-neg-same-arg2
                            (pfield::p p) (pfield::x y))
            :in-theory (e/d (pfield::add-same)
                            (pfield::add-of-neg-same-arg2
                             pfield::add-of-neg-same-arg1))))))

(local
 (defthmd r2ps-sw-reversed-add-is-finite
   (implies (and (dm::primep p)
                 (< 3 p)
                 (pfield::fep a p) (pfield::fep b p)
                 (not (equal (r2ps-sw-discriminant-factor a b p) 0))
                 (nist-curve-member-p left p a b)
                 (nist-curve-member-p right p a b)
                 (consp left) (consp right)
                 (consp (ecurve::curve-group-+ left right p a b)))
            (consp (ecurve::curve-group-+
                    (ecurve::curve-group-+ left right p a b)
                    (ecurve::curve-negate left p)
                    p a b)))
   :hints (("Goal"
            :cases ((equal (car (ecurve::curve-group-+ left right p a b)) (car left)))
            :use (r2ps-sw-repeated-anchor-nonzero-ordinate
                  r2ps-sw-sum-with-anchor-abscissa
                  (:instance r2ps-sw-member-coordinate-feps (point left)))
            :in-theory (enable pfield::fep
                               r2ps-sw-self-negative-ordinate-is-zero
                               ecurve::curve-negate)))))

(local
 (defthmd r2ps-sw-chord-slope-when-distinct-x
   (implies (not (equal (car left) (car right)))
            (equal (r2ps-sw-chord-slope left right p a)
                   (r2ps-sw-secant-slope (car left) (cdr left)
                                         (car right) (cdr right) p)))
   :hints (("Goal" :in-theory (enable r2ps-sw-chord-slope)))))

(local
 (defthmd r2ps-sw-chord-slope-when-same-x
   (implies (equal (car left) (car right))
            (equal (r2ps-sw-chord-slope left right p a)
                   (r2ps-sw-tangent-slope (car left) (cdr left) p a)))
   :hints (("Goal" :in-theory (enable r2ps-sw-chord-slope)))))

(local
 (defthmd r2ps-sw-reversed-chord-slope
   (implies (and (dm::primep p)
                 (< 3 p)
                 (pfield::fep a p) (pfield::fep b p)
                 (not (equal (r2ps-sw-discriminant-factor a b p) 0))
                 (nist-curve-member-p left p a b)
                 (nist-curve-member-p right p a b)
                 (consp left) (consp right)
                 (consp (ecurve::curve-group-+ left right p a b)))
            (equal (r2ps-sw-chord-slope
                    (ecurve::curve-group-+ left right p a b)
                    (ecurve::curve-negate left p)
                    p a)
                   (pfield::neg (r2ps-sw-chord-slope left right p a) p)))
   :hints (("Goal"
            :cases ((equal (car (ecurve::curve-group-+ left right p a b)) (car left)))
            :use (r2ps-sw-repeated-anchor-nonzero-ordinate
                  r2ps-sw-sum-with-anchor-abscissa
                  r2ps-sw-repeated-anchor-derivative
                  r2ps-sw-finite-add-is-line-sum
                  (:instance r2ps-sw-reverse-secant-slope
                             (x1 (car left)) (y1 (cdr left)) (x2 (car right))
                             (slope (r2ps-sw-chord-slope left right p a)))
                  (:instance r2ps-sw-reverse-tangent-slope
                             (x (car left)) (y (cdr left))
                             (slope (r2ps-sw-chord-slope left right p a))))
            :in-theory (enable r2ps-sw-member-coordinate-feps
                               r2ps-sw-chord-slope-when-distinct-x
                               r2ps-sw-chord-slope-when-same-x
                               ecurve::curve-negate)))))

(local
 (defthmd r2ps-sw-reverse-finite-add
   (implies (and (dm::primep p)
                 (< 3 p)
                 (pfield::fep a p) (pfield::fep b p)
                 (not (equal (r2ps-sw-discriminant-factor a b p) 0))
                 (nist-curve-member-p left p a b)
                 (nist-curve-member-p right p a b)
                 (consp left) (consp right)
                 (consp (ecurve::curve-group-+ left right p a b)))
            (equal (ecurve::curve-group-+
                    (ecurve::curve-group-+ left right p a b)
                    (ecurve::curve-negate left p)
                    p a b)
                   right))
   :hints (("Goal"
            :use (r2ps-sw-finite-add-is-line-sum
                  r2ps-sw-reversed-add-is-finite
                  r2ps-sw-reversed-chord-slope
                  r2ps-sw-chord-line-hits-right
                  (:instance r2ps-sw-finite-add-is-line-sum
                             (left (ecurve::curve-group-+ left right p a b))
                             (right (ecurve::curve-negate left p)))
                  (:instance r2ps-sw-reverse-line-sum
                             (x1 (car left)) (y1 (cdr left)) (x2 (car right))
                             (slope (r2ps-sw-chord-slope left right p a))))
            :in-theory (enable r2ps-sw-member-coordinate-feps
                               ecurve::curve-negate)))))

(local
 (defthm r2ps-sw-member-kind
   (implies (and (nist-curve-member-p point p a b) (not (consp point)))
            (equal point :infinity))
   :rule-classes nil
   :hints (("Goal" :in-theory (enable nist-curve-member-p ecurve::pointp)))))

(local
 (defthmd r2ps-sw-finite-inputs-add-to-infinity-when-not-consp
   (implies (and (consp left) (consp right)
                 (not (consp (ecurve::curve-group-+ left right p a b))))
            (equal (ecurve::curve-group-+ left right p a b) :infinity))
   :hints (("Goal" :in-theory (enable ecurve::curve-group-+)))))

(defthmd r2ps-sw-add-cancel-right
  (implies (and (dm::primep p)
                (< 3 p)
                (pfield::fep a p) (pfield::fep b p)
                (not (equal (r2ps-sw-discriminant-factor a b p) 0))
                (nist-curve-member-p left p a b)
                (nist-curve-member-p right p a b))
           (equal (ecurve::curve-group-+
                   (ecurve::curve-group-+ left right p a b)
                   (ecurve::curve-negate right p)
                   p a b)
                  left))
  :hints (("Goal"
           :cases ((consp left) (consp right)
                   (consp (ecurve::curve-group-+ right left p a b)))
           :use (r2ps-sw-add-commutative
                 (:instance r2ps-sw-add-negate-right (point right))
                 (:instance r2ps-sw-member-kind (point left))
                 (:instance r2ps-sw-member-kind (point right))
                 (:instance r2ps-sw-reverse-finite-add (left right) (right left))
                 (:instance r2ps-sw-finite-inputs-add-to-infinity-when-not-consp
                            (left right) (right left))
                 (:instance r2ps-sw-add-infinity-iff-negate (left right) (right left)))
           :in-theory (e/d (ecurve::curve-negate)
                           (r2ps-sw-add-negate-right)))))
