(in-package "ACL2")

(include-book "outer-tangent-associativity")
(include-book "../group/outer-vertical")
(local (include-book "kestrel/prime-fields/prime-fields-rules" :dir :system))

(local
 (defthmd r2ps-sw-inner-tangent-slope-product-when-outer-secant
   (implies (and (dm::primep p)
                 (posp p) (< 3 p)
                 (pfield::fep x2 p) (pfield::fep x3 p)
                 (pfield::fep y2 p) (pfield::fep y3 p)
                 (pfield::fep alpha p)
                 (not (equal x2 x3))
                 (not (equal x3 (r2ps-sw-third-x alpha x2 x2 p)))
                 (equal (pfield::mul y2 y2 p) (r2ps-sw-curve-rhs x2 p a b))
                 (equal (pfield::mul y3 y3 p) (r2ps-sw-curve-rhs x3 p a b))
                 (equal (r2ps-sw-line-quotient alpha x2 y2 x2 p a) 0))
            (let* ((d (r2ps-sw-third-x alpha x2 x2 p))
                   (yd (pfield::neg (r2ps-sw-line-value alpha x2 y2 d p) p))
                   (gamma (r2ps-sw-secant-slope x2 y2 x3 y3 p))
                   (beta (r2ps-sw-secant-slope d yd x3 y3 p)))
              (equal (pfield::mul (pfield::add alpha beta p)
                                  (pfield::sub gamma alpha p) p)
                     (pfield::sub x3 x2 p))))
   :hints (("Goal"
            :use ((:instance r2ps-sw-line-defect-factorization
                             (slope alpha) (x1 x2) (y1 y2) (x x3))
                  (:instance r2ps-sw-square-difference
                             (x y3) (y (r2ps-sw-line-value alpha x2 y2 x3 p)))
                  r2ps-sw-slope-difference-at-third-point
                  (:instance r2ps-sw-slope-sum-at-third-point (x1 x2))
                  (:instance r2ps-sw-cancel-two-chord-factors
                             (u (pfield::sub x3 x2 p)) (r (pfield::sub x3 x2 p))
                             (v (pfield::sub x3 (r2ps-sw-third-x alpha x2 x2 p) p))
                             (delta (pfield::sub (r2ps-sw-secant-slope x2 y2 x3 y3 p) alpha p))
                             (m (pfield::add
                                 alpha
                                 (r2ps-sw-secant-slope
                                  (r2ps-sw-third-x alpha x2 x2 p)
                                  (pfield::neg (r2ps-sw-line-value
                                                 alpha x2 y2 (r2ps-sw-third-x alpha x2 x2 p) p)
                                                p)
                                  x3 y3 p)
                                 p))))
            :in-theory (disable pfield::sub
                                pfield::mul-of-add-arg1
                                pfield::mul-of-add-arg2
                                pfield::mul-of-sub-arg1
                                pfield::mul-of-sub-arg2)))))

(local
 (defthmd r2ps-sw-inner-tangent-slope-product
   (implies (and (dm::primep p)
                 (< 3 p)
                 (natp a) (natp b)
                 (consp middle) (consp last)
                 (nist-curve-member-p middle p a b)
                 (nist-curve-member-p last p a b)
                 (not (equal (car middle) (car last)))
                 (consp (ecurve::curve-group-+ middle middle p a b))
                 (consp (ecurve::curve-group-+ (ecurve::curve-group-+ middle middle p a b)
                                               last p a b)))
            (let* ((d (ecurve::curve-group-+ middle middle p a b))
                   (alpha (r2ps-sw-chord-slope middle middle p a))
                   (gamma (r2ps-sw-chord-slope middle last p a))
                   (beta (r2ps-sw-chord-slope d last p a)))
              (equal (pfield::mul (pfield::add alpha beta p) (pfield::sub gamma alpha p) p)
                     (pfield::sub (car last) (car middle) p))))
   :hints (("Goal"
            :cases ((equal (car (ecurve::curve-group-+ middle middle p a b)) (car last)))
            :use ((:instance r2ps-sw-affine-member-coordinates (point middle))
                  (:instance r2ps-sw-affine-member-coordinates (point last))
                  (:instance r2ps-sw-finite-add-is-line-sum (left middle) (right middle))
                  (:instance r2ps-sw-chord-quotient-zero (left middle) (right middle))
                  (:instance r2ps-sw-finite-same-x-implies-doubling
                             (left (ecurve::curve-group-+ middle middle p a b)) (right last))
                  (:instance r2ps-sw-inner-tangent-slope-product-when-outer-secant
                             (x2 (car middle)) (y2 (cdr middle))
                             (x3 (car last)) (y3 (cdr last))
                             (alpha (r2ps-sw-tangent-slope (car middle) (cdr middle) p a)))
                  (:instance r2ps-sw-slope-product-when-outer-tangent
                             (x1 (car middle)) (x2 (car middle)) (y2 (cdr middle))
                             (x3 (car last)) (y3 (cdr last))
                             (alpha (r2ps-sw-tangent-slope (car middle) (cdr middle) p a))))
            :in-theory (e/d (r2ps-sw-chord-slope r2ps-sw-line-sum)
                            (pfield::sub
                             pfield::mul-of-add-arg1
                             pfield::mul-of-add-arg2
                             pfield::mul-of-sub-arg1
                             pfield::mul-of-sub-arg2))))))

(local
 (defthmd r2ps-sw-repeated-anchor-x-implies-vertical
   (implies (and (posp p)
                 (pfield::fep y2 p)
                 (equal (r2ps-sw-third-x slope x2 x3 p)
                        x2))
            (not (consp (ecurve::curve-group-+ (r2ps-sw-line-sum slope x2 y2 x3 p)
                                                (cons x2 y2) p a b))))
   :hints (("Goal" :in-theory (enable r2ps-sw-line-sum r2ps-sw-line-value-at-anchor)))))

(local
 (defthmd r2ps-sw-sum-back-to-secant-anchor-is-secant
   (implies (and (posp p)
                 (consp middle) (consp last)
                 (pfield::fep (cdr middle) p)
                 (not (equal (car middle) (car last)))
                 (consp (ecurve::curve-group-+ (ecurve::curve-group-+ middle last p a b)
                                               middle p a b)))
            (not (equal (car (ecurve::curve-group-+ middle last p a b))
                        (car middle))))
   :hints (("Goal"
            :use ((:instance r2ps-sw-group-add-when-secant (left middle) (right last))
                  (:instance r2ps-sw-repeated-anchor-x-implies-vertical
                             (slope (r2ps-sw-secant-slope (car middle) (cdr middle)
                                                         (car last) (cdr last) p))
                             (x2 (car middle)) (y2 (cdr middle)) (x3 (car last))))
            :in-theory (enable r2ps-sw-line-sum)))))

(local
 (defthmd r2ps-sw-derivative-at-inner-tangent-anchor
   (implies (and (posp p)
                 (pfield::fep alpha p) (pfield::fep gamma p)
                 (pfield::fep twice-y p)
                 (equal derivative (pfield::mul alpha twice-y p)))
            (equal (pfield::sub derivative (pfield::mul gamma twice-y p) p)
                   (pfield::mul (pfield::sub alpha gamma p) twice-y p)))
   :hints (("Goal" :in-theory (enable pfield::sub)))))

(local
 (defthmd r2ps-sw-opposite-inner-tangent-slope-product
   (implies (and (dm::primep p)
                 (< 3 p)
                 (consp middle) (consp last)
                 (nist-curve-member-p middle p a b)
                 (nist-curve-member-p last p a b)
                 (not (equal (car middle) (car last)))
                 (consp (ecurve::curve-group-+ middle middle p a b))
                 (consp (ecurve::curve-group-+ (ecurve::curve-group-+ middle last p a b)
                                               middle p a b)))
            (let* ((e (ecurve::curve-group-+ middle last p a b))
                   (alpha (r2ps-sw-chord-slope middle middle p a))
                   (gamma (r2ps-sw-chord-slope middle last p a))
                   (tau (r2ps-sw-chord-slope e middle p a)))
              (equal (pfield::mul (pfield::add gamma tau p) (pfield::sub alpha gamma p) p)
                     (pfield::sub (car middle) (car last) p))))
   :hints (("Goal"
            :use ((:instance r2ps-sw-affine-member-coordinates (point middle))
                  (:instance r2ps-sw-affine-member-coordinates (point last))
                  (:instance r2ps-sw-finite-same-x-implies-doubling (left middle) (right middle))
                  (:instance r2ps-sw-tangent-slope-equation (x (car middle)) (y (cdr middle)))
                  (:instance r2ps-sw-group-add-when-secant (left middle) (right last))
                  (:instance r2ps-sw-chord-derivative-at-left (left middle) (right last))
                  r2ps-sw-sum-back-to-secant-anchor-is-secant
                  (:instance r2ps-sw-derivative-at-inner-tangent-anchor
                             (alpha (r2ps-sw-tangent-slope (car middle) (cdr middle) p a))
                             (gamma (r2ps-sw-secant-slope (car middle) (cdr middle)
                                                         (car last) (cdr last) p))
                             (twice-y (pfield::mul 2 (cdr middle) p))
                             (derivative (r2ps-sw-curve-derivative (car middle) p a)))
                  (:instance r2ps-sw-slope-sum-at-third-point
                             (x1 (car last)) (x2 (car middle)) (y2 (cdr middle))
                             (x3 (car middle)) (y3 (cdr middle))
                             (alpha (r2ps-sw-secant-slope (car middle) (cdr middle)
                                                         (car last) (cdr last) p)))
                  (:instance r2ps-sw-cancel-tangent-product
                             (u (pfield::sub (car middle)
                                             (car (ecurve::curve-group-+ middle last p a b)) p))
                             (r (pfield::sub (car middle) (car last) p))
                             (m (pfield::sub (r2ps-sw-chord-slope middle middle p a)
                                             (r2ps-sw-chord-slope middle last p a) p))
                             (delta (pfield::add
                                     (r2ps-sw-chord-slope middle last p a)
                                     (r2ps-sw-chord-slope (ecurve::curve-group-+ middle last p a b)
                                                         middle p a)
                                     p))
                             (twice-y (pfield::mul 2 (cdr middle) p))))
            :in-theory (e/d (r2ps-sw-chord-slope r2ps-sw-line-sum
                             r2ps-sw-line-value-at-anchor pfield::add-same)
                            (pfield::sub
                             pfield::mul-of-add-arg1
                             pfield::mul-of-add-arg2
                             pfield::mul-of-sub-arg1
                             pfield::mul-of-sub-arg2))))))

(defthmd r2ps-sw-add-associative-inner-left-tangent-finite
  (implies (and (dm::primep p)
                (< 3 p)
                (natp a) (natp b)
                (consp middle) (consp last)
                (nist-curve-member-p middle p a b)
                (nist-curve-member-p last p a b)
                (not (equal (car middle) (car last)))
                (consp (ecurve::curve-group-+ middle middle p a b))
                (consp (ecurve::curve-group-+ (ecurve::curve-group-+ middle middle p a b)
                                              last p a b))
                (consp (ecurve::curve-group-+ middle (ecurve::curve-group-+ middle last p a b)
                                              p a b)))
           (equal (ecurve::curve-group-+ (ecurve::curve-group-+ middle middle p a b)
                                         last p a b)
                  (ecurve::curve-group-+ middle (ecurve::curve-group-+ middle last p a b)
                                         p a b)))
  :hints (("Goal"
           :use (r2ps-sw-inner-tangent-slope-product
                 r2ps-sw-opposite-inner-tangent-slope-product
                 (:instance r2ps-sw-affine-member-coordinates (point middle))
                 (:instance r2ps-sw-affine-member-coordinates (point last))
                 (:instance r2ps-sw-add-commutative
                            (left middle) (right (ecurve::curve-group-+ middle last p a b)))
                 (:instance r2ps-sw-anchored-composition-is-line-sum
                            (first middle))
                 (:instance r2ps-sw-anchored-composition-is-line-sum
                            (first last) (last middle))
                 (:instance r2ps-sw-compose-line-sums-same-from-slope-products
                            (x1 (car middle))
                            (x2 (car middle)) (y2 (cdr middle))
                            (x3 (car last))
                            (alpha (r2ps-sw-chord-slope middle middle p a))
                            (gamma (r2ps-sw-chord-slope middle last p a))
                            (beta (r2ps-sw-chord-slope (ecurve::curve-group-+ middle middle p a b)
                                                       last p a))
                            (tau (r2ps-sw-chord-slope (ecurve::curve-group-+ middle last p a b)
                                                      middle p a))))
           :in-theory (disable pfield::sub
                               pfield::mul-of-add-arg1
                               pfield::mul-of-add-arg2
                               pfield::mul-of-sub-arg1
                               pfield::mul-of-sub-arg2))))

(defthmd r2ps-sw-add-associative-inner-right-tangent-finite
  (implies (and (dm::primep p)
                (< 3 p)
                (natp a) (natp b)
                (consp first) (consp middle)
                (nist-curve-member-p first p a b)
                (nist-curve-member-p middle p a b)
                (not (equal (car first) (car middle)))
                (consp (ecurve::curve-group-+ middle middle p a b))
                (consp (ecurve::curve-group-+ (ecurve::curve-group-+ first middle p a b)
                                              middle p a b))
                (consp (ecurve::curve-group-+ first (ecurve::curve-group-+ middle middle p a b)
                                              p a b)))
           (equal (ecurve::curve-group-+ (ecurve::curve-group-+ first middle p a b)
                                         middle p a b)
                  (ecurve::curve-group-+ first (ecurve::curve-group-+ middle middle p a b)
                                         p a b)))
  :hints (("Goal"
           :use ((:instance r2ps-sw-add-associative-inner-left-tangent-finite (last first))
                 (:instance r2ps-sw-add-commutative (left first) (right middle))
                 (:instance r2ps-sw-add-commutative
                            (left first) (right (ecurve::curve-group-+ middle middle p a b)))
                 (:instance r2ps-sw-add-commutative
                            (left middle) (right (ecurve::curve-group-+ first middle p a b)))))))
