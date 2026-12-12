;; Secant and tangent instances of the affine chord formulas.

(in-package "ACL2")

(include-book "../group-regular/coordinate-kernel")

(local (include-book "kestrel/prime-fields/prime-fields-rules" :dir :system))

(defund r2ps-sw-curve-derivative (x p a)
  (pfield::add (pfield::mul 3 (pfield::mul x x p) p) a p))

(defund r2ps-sw-tangent-slope (x y p a)
  (pfield::div (r2ps-sw-curve-derivative x p a) (pfield::mul 2 y p) p))

(defund r2ps-sw-chord-slope (left right p a)
  (if (equal (car left) (car right))
      (r2ps-sw-tangent-slope (car left) (cdr left) p a)
    (r2ps-sw-secant-slope (car left) (cdr left) (car right) (cdr right) p)))

(defthm fep-of-r2ps-sw-curve-derivative
  (implies (posp p)
           (pfield::fep (r2ps-sw-curve-derivative x p a) p))
  :hints (("Goal" :in-theory (enable r2ps-sw-curve-derivative))))

(defthm fep-of-r2ps-sw-tangent-slope
  (implies (and (posp p) (< 1 p))
           (pfield::fep (r2ps-sw-tangent-slope x y p a) p))
  :hints (("Goal" :in-theory (enable r2ps-sw-tangent-slope))))

(defthm fep-of-r2ps-sw-chord-slope
  (implies (and (posp p) (< 1 p))
           (pfield::fep (r2ps-sw-chord-slope left right p a) p))
  :hints (("Goal" :in-theory (enable r2ps-sw-chord-slope))))

(defthmd r2ps-sw-member-coordinate-feps
  (implies (and (nist-curve-member-p point p a b)
                (consp point))
           (and (pfield::fep (car point) p)
                (pfield::fep (cdr point) p)))
  :hints (("Goal" :in-theory (enable nist-curve-member-p
                                     ecurve::pointp ecurve::point-in-pxp-p
                                     pfield::fep))))

(defthmd r2ps-sw-affine-member-equation
  (implies (and (nist-curve-member-p point p a b)
                (consp point))
           (equal (pfield::mul (cdr point) (cdr point) p)
                  (r2ps-sw-curve-rhs (car point) p a b)))
  :hints (("Goal" :in-theory (enable nist-curve-member-p
                                     ecurve::point-on-weierstrass-elliptic-curve-p
                                     r2ps-sw-curve-rhs))))

(defthm r2ps-sw-finite-add-characterization
  (implies (and (consp left) (consp right))
           (equal (consp (ecurve::curve-group-+ left right p a b))
                  (not (and (equal (car left) (car right))
                            (equal (pfield::add (cdr left) (cdr right) p) 0)))))
  :hints (("Goal" :in-theory (enable ecurve::curve-group-+))))

(defthmd r2ps-sw-finite-add-is-line-sum
  (implies (and (posp p)
                (consp left)
                (consp right)
                (consp (ecurve::curve-group-+ left right p a b)))
           (equal (ecurve::curve-group-+ left right p a b)
                  (r2ps-sw-line-sum (r2ps-sw-chord-slope left right p a)
                                    (car left) (cdr left) (car right) p)))
  :hints (("Goal" :in-theory (enable ecurve::curve-group-+
                                     r2ps-sw-chord-slope
                                     r2ps-sw-tangent-slope
                                     r2ps-sw-curve-derivative
                                     r2ps-sw-secant-slope
                                     r2ps-sw-line-sum
                                     r2ps-sw-third-x
                                     r2ps-sw-line-value
                                     pfield::sub))))

(defthmd r2ps-sw-chord-line
  (implies (and (dm::primep p)
                (< 3 p)
                (nist-curve-member-p left p a b)
                (nist-curve-member-p right p a b)
                (consp left)
                (consp right)
                (consp (ecurve::curve-group-+ left right p a b)))
           (equal (pfield::mul (r2ps-sw-chord-slope left right p a)
                               (pfield::sub (car right) (car left) p) p)
                  (pfield::sub (cdr right) (cdr left) p)))
  :hints (("Goal"
           :use r2ps-sw-equal-x-cases
           :in-theory (e/d (r2ps-sw-chord-slope
                            r2ps-sw-member-coordinate-feps
                            r2ps-sw-secant-line)
                           (pfield::sub pfield::mul-of-sub-arg1
                               pfield::mul-of-sub-arg2)))))

(defthmd r2ps-sw-tangent-slope-equation
  (implies (and (dm::primep p) (< 3 p)
                (pfield::fep y p) (not (equal y 0)))
           (equal (pfield::mul (pfield::mul 2 y p) (r2ps-sw-tangent-slope x y p a) p)
                  (r2ps-sw-curve-derivative x p a)))
  :hints (("Goal"
           :use (:instance pfield::mul-of-div-same-arg2
                           (pfield::p p)
                           (pfield::x (pfield::mul 2 y p))
                           (pfield::y (r2ps-sw-curve-derivative x p a)))
           :in-theory (e/d (r2ps-sw-tangent-slope)
                           (pfield::mul-of-div-same-arg2)))))

(defthmd r2ps-sw-line-quotient-at-anchor
  (implies (and (posp p) (pfield::fep y p))
           (equal (r2ps-sw-line-quotient slope x y x p a)
                  (pfield::sub (r2ps-sw-curve-derivative x p a)
                               (pfield::mul slope (pfield::mul 2 y p) p)
                               p)))
  :hints (("Goal" :in-theory (enable r2ps-sw-line-quotient
                                     r2ps-sw-line-value-at-anchor
                                     r2ps-sw-curve-derivative
                                     pfield::sub))))

(defthmd r2ps-sw-tangent-quotient-zero
  (implies (and (dm::primep p) (< 3 p)
                (pfield::fep y p) (not (equal y 0)))
           (equal (r2ps-sw-line-quotient (r2ps-sw-tangent-slope x y p a) x y x p a)
                  0))
  :hints (("Goal"
           :use r2ps-sw-tangent-slope-equation
           :in-theory (e/d (r2ps-sw-line-quotient-at-anchor)
                           (pfield::sub)))))

(defthmd r2ps-sw-chord-slope-symmetric
  (implies (and (dm::primep p)
                (< 3 p)
                (nist-curve-member-p left p a b)
                (nist-curve-member-p right p a b)
                (consp left)
                (consp right)
                (consp (ecurve::curve-group-+ left right p a b)))
           (equal (r2ps-sw-chord-slope left right p a)
                  (r2ps-sw-chord-slope right left p a)))
  :hints (("Goal"
           :use r2ps-sw-equal-x-cases
           :in-theory (enable r2ps-sw-chord-slope
                              r2ps-sw-secant-slope-symmetric))))

(defthmd r2ps-sw-chord-quotient-zero
  (implies (and (dm::primep p)
                (< 3 p)
                (nist-curve-member-p left p a b)
                (nist-curve-member-p right p a b)
                (consp left)
                (consp right)
                (consp (ecurve::curve-group-+ left right p a b)))
           (equal (r2ps-sw-line-quotient
                   (r2ps-sw-chord-slope left right p a)
                   (car left) (cdr left) (car right) p a)
                  0))
  :hints (("Goal"
           :cases ((equal (cdr left) 0))
           :use (r2ps-sw-equal-x-cases
                 (:instance r2ps-sw-line-quotient-at-second-point
                            (x1 (car left)) (x2 (car right))
                            (y1 (cdr left))
                            (slope (r2ps-sw-chord-slope left right p a)))
                 (:instance r2ps-sw-affine-member-equation (point left))
                 (:instance r2ps-sw-affine-member-equation (point right)))
           :in-theory (e/d (r2ps-sw-chord-slope
                            r2ps-sw-member-coordinate-feps
                            r2ps-sw-tangent-quotient-zero
                            r2ps-sw-line-value-of-secant-at-second-point)
                           (pfield::sub)))))

(defthmd r2ps-sw-chord-defect-factorization
  (implies (and (dm::primep p)
                (< 3 p)
                (nist-curve-member-p left p a b)
                (nist-curve-member-p right p a b)
                (consp left)
                (consp right)
                (consp (ecurve::curve-group-+ left right p a b))
                (pfield::fep x p))
           (let* ((slope (r2ps-sw-chord-slope left right p a))
                  (lx (r2ps-sw-line-value slope (car left) (cdr left) x p))
                  (sum-x (car (ecurve::curve-group-+ left right p a b))))
             (equal (pfield::sub (r2ps-sw-curve-rhs x p a b)
                                 (pfield::mul lx lx p) p)
                    (pfield::mul (pfield::sub x (car left) p)
                                 (pfield::mul (pfield::sub x (car right) p)
                                              (pfield::sub x sum-x p) p)
                                 p))))
  :hints (("Goal"
           :use ((:instance r2ps-sw-line-defect-factorization
                            (x1 (car left)) (x2 (car right))
                            (y1 (cdr left))
                            (slope (r2ps-sw-chord-slope left right p a)))
                 (:instance r2ps-sw-affine-member-equation (point left)))
           :in-theory (e/d (r2ps-sw-chord-quotient-zero
                            r2ps-sw-member-coordinate-feps
                            r2ps-sw-finite-add-is-line-sum r2ps-sw-line-sum)
                           (pfield::sub
                            pfield::mul-of-sub-arg1 pfield::mul-of-sub-arg2)))))

(defthmd r2ps-sw-chord-derivative-at-left
  (implies (and (dm::primep p)
                (< 3 p)
                (nist-curve-member-p left p a b)
                (nist-curve-member-p right p a b)
                (consp left)
                (consp right)
                (consp (ecurve::curve-group-+ left right p a b)))
           (let ((slope (r2ps-sw-chord-slope left right p a)))
             (equal (pfield::sub (r2ps-sw-curve-derivative (car left) p a)
                                 (pfield::mul slope (pfield::mul 2 (cdr left) p) p)
                                 p)
                    (pfield::mul
                     (pfield::sub (car left) (car right) p)
                     (pfield::sub (car left) (car (ecurve::curve-group-+ left right p a b)) p)
                     p))))
  :hints (("Goal"
           :use (:instance r2ps-sw-line-quotient-difference
                           (x (car left)) (x1 (car left)) (x2 (car right))
                           (y1 (cdr left))
                           (slope (r2ps-sw-chord-slope left right p a)))
           :in-theory (e/d (r2ps-sw-line-quotient-at-anchor
                            r2ps-sw-chord-quotient-zero
                            r2ps-sw-member-coordinate-feps
                            r2ps-sw-finite-add-is-line-sum r2ps-sw-line-sum)
                           (pfield::sub
                            pfield::mul-of-sub-arg1 pfield::mul-of-sub-arg2)))))
