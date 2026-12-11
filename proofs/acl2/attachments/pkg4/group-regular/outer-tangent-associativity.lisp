(in-package "ACL2")

(include-book "secant-associativity")
(include-book "../group/tangent-addition")
(local (include-book "kestrel/prime-fields/prime-fields-rules" :dir :system))

(local
 (defthmd r2ps-sw-derivative-of-line-defect
   (implies (and (posp p)
                 (pfield::fep x p) (pfield::fep x2 p)
                 (pfield::fep y2 p) (pfield::fep alpha p))
            (let ((lx (r2ps-sw-line-value alpha x2 y2 x p)))
              (equal (pfield::sub (r2ps-sw-curve-derivative x p a)
                                  (pfield::mul alpha (pfield::mul 2 lx p) p) p)
                     (pfield::add
                      (r2ps-sw-line-quotient alpha x2 y2 x p a)
                      (pfield::mul
                       (pfield::sub x x2 p)
                       (pfield::sub (pfield::add (pfield::mul 2 x p) x2 p)
                                    (pfield::mul alpha alpha p) p)
                       p)
                      p))))
   :hints (("Goal"
            :in-theory (enable r2ps-sw-curve-derivative r2ps-sw-line-value
                               r2ps-sw-line-quotient pfield::sub pfield::add-same)))))

(local
 (defthmd r2ps-sw-remaining-factor-at-third-x
   (implies (and (posp p)
                 (pfield::fep x1 p) (pfield::fep x2 p)
                 (pfield::fep alpha p))
            (let ((d (r2ps-sw-third-x alpha x2 x1 p)))
              (equal (pfield::sub (pfield::add (pfield::mul 2 d p) x2 p)
                                  (pfield::mul alpha alpha p) p)
                     (pfield::sub d x1 p))))
   :hints (("Goal" :in-theory (enable r2ps-sw-third-x pfield::sub pfield::add-same)))))

(defthmd r2ps-sw-line-defect-derivative-at-third-intersection
  (implies (and (posp p)
                (pfield::fep x1 p) (pfield::fep x2 p)
                (pfield::fep y2 p) (pfield::fep alpha p)
                (equal (r2ps-sw-line-quotient alpha x2 y2 x1 p a) 0))
           (let* ((d (r2ps-sw-third-x alpha x2 x1 p))
                  (ld (r2ps-sw-line-value alpha x2 y2 d p)))
             (equal (pfield::sub (r2ps-sw-curve-derivative d p a)
                                 (pfield::mul alpha (pfield::mul 2 ld p) p) p)
                    (pfield::mul (pfield::sub d x2 p) (pfield::sub d x1 p) p))))
  :hints (("Goal"
           :use (r2ps-sw-remaining-factor-at-third-x
                 (:instance r2ps-sw-derivative-of-line-defect (x (r2ps-sw-third-x alpha x2 x1 p)))
                 (:instance r2ps-sw-line-quotient-difference
                            (x (r2ps-sw-third-x alpha x2 x1 p))
                            (x1 x2) (y1 y2) (x2 x1) (slope alpha)))
           :in-theory (e/d (r2ps-sw-remaining-factor-at-third-x)
                           (pfield::sub
                            pfield::mul-of-add-arg1
                            pfield::mul-of-add-arg2
                            pfield::mul-of-sub-arg1
                            pfield::mul-of-sub-arg2)))))

(local
 (defthmd r2ps-sw-derivative-difference-of-tangents
   (implies (and (posp p)
                 (pfield::fep alpha p)
                 (pfield::fep beta p)
                 (pfield::fep y p)
                 (equal derivative (pfield::mul beta (pfield::mul 2 y p) p)))
            (equal (pfield::sub derivative (pfield::mul alpha (pfield::mul 2 (pfield::neg y p) p) p) p)
                   (pfield::mul (pfield::add alpha beta p) (pfield::mul 2 y p) p)))
   :hints (("Goal" :in-theory (enable pfield::sub)))))

(local
 (defthmd r2ps-sw-tangent-product-with-reflected-line
   (implies (and (dm::primep p)
                 (posp p)
                 (< 3 p)
                 (pfield::fep x3 p) (pfield::fep y3 p)
                 (pfield::fep alpha p)
                 (not (equal y3 0))
                 (equal y3 (pfield::neg (r2ps-sw-line-value alpha x2 y2 x3 p) p)))
            (let* ((lx (r2ps-sw-line-value alpha x2 y2 x3 p))
                   (beta (r2ps-sw-tangent-slope x3 y3 p a)))
              (equal (pfield::sub (r2ps-sw-curve-derivative x3 p a)
                                  (pfield::mul alpha (pfield::mul 2 lx p) p)
                                  p)
                     (pfield::mul (pfield::add alpha beta p) (pfield::mul 2 y3 p) p))))
   :hints (("Goal" :use ((:instance r2ps-sw-tangent-slope-equation (x x3) (y y3))
                         (:instance r2ps-sw-derivative-difference-of-tangents
                                    (derivative (r2ps-sw-curve-derivative x3 p a))
                                    (beta (r2ps-sw-tangent-slope x3 y3 p a))
                                    (y y3)))
            :in-theory (disable pfield::sub
                                pfield::mul-of-add-arg1
                                pfield::mul-of-add-arg2
                                pfield::mul-of-sub-arg1
                                pfield::mul-of-sub-arg2)))))

(local
 (defthmd r2ps-sw-y-gap-for-tangent-at-third-x
   (implies (and (dm::primep p)
                 (posp p)
                 (pfield::fep x2 p) (pfield::fep x3 p)
                 (pfield::fep y3 p)
                 (not (equal x2 x3))
                 (equal y3 (pfield::neg (r2ps-sw-line-value alpha x2 y2 x3 p) p)))
            (let ((gamma (r2ps-sw-secant-slope x2 y2 x3 y3 p)))
              (equal (pfield::mul (pfield::sub gamma alpha p) (pfield::sub x3 x2 p) p)
                     (pfield::mul 2 y3 p))))
   :hints (("Goal"
            :use (:instance r2ps-sw-difference-of-lines-with-common-anchor
                            (first alpha)
                            (second (r2ps-sw-secant-slope x2 y2 x3 y3 p))
                            (x x3))
            :in-theory (e/d (r2ps-sw-line-value-of-secant-at-second-point pfield::add-same)
                            (pfield::sub
                             pfield::mul-of-sub-arg1
                             pfield::mul-of-sub-arg2
                             pfield::add-of-add-same))))))

(defthmd r2ps-sw-cancel-tangent-product
  (implies (and (dm::primep p)
                (posp p)
                (pfield::fep u p) (pfield::fep r p)
                (not (equal u 0))
                (equal twice-y (pfield::mul delta u p))
                (equal (pfield::mul m twice-y p) (pfield::mul u r p)))
           (equal (pfield::mul m delta p) r))
  :hints (("Goal"
           :use (:instance pfield::equal-of-mul-and-mul-same
                           (pfield::x u) (pfield::y (pfield::mul m delta p))
                           (pfield::z r) (pfield::p p))
           :in-theory (disable pfield::equal-of-mul-and-mul-same))))

; The inner chord may itself be tangent. The opposite chord from B to C
; is secant. The outer line is tangent at C, which is the reflected
; third intersection of the first chord.
(defthmd r2ps-sw-slope-product-when-outer-tangent
  (implies (and (dm::primep p)
                (posp p) (< 3 p)
                (pfield::fep x1 p) (pfield::fep x2 p) (pfield::fep x3 p)
                (pfield::fep y2 p) (pfield::fep y3 p)
                (pfield::fep alpha p)
                (not (equal x2 x3))
                (not (equal y3 0))
                (equal (r2ps-sw-line-quotient alpha x2 y2 x1 p a) 0)
                (equal x3 (r2ps-sw-third-x alpha x2 x1 p))
                (equal y3 (pfield::neg (r2ps-sw-line-value alpha x2 y2 x3 p) p)))
           (let ((gamma (r2ps-sw-secant-slope x2 y2 x3 y3 p))
                 (beta (r2ps-sw-tangent-slope x3 y3 p a)))
             (equal (pfield::mul (pfield::add alpha beta p) (pfield::sub gamma alpha p) p)
                    (pfield::sub x3 x1 p))))
  :hints (("Goal"
           :use (r2ps-sw-line-defect-derivative-at-third-intersection
                 r2ps-sw-tangent-product-with-reflected-line
                 r2ps-sw-y-gap-for-tangent-at-third-x
                 (:instance r2ps-sw-cancel-tangent-product
                            (u (pfield::sub x3 x2 p))
                            (r (pfield::sub x3 x1 p))
                            (m (pfield::add alpha (r2ps-sw-tangent-slope x3 y3 p a) p))
                            (delta (pfield::sub (r2ps-sw-secant-slope x2 y2 x3 y3 p) alpha p))
                            (twice-y (pfield::mul 2 y3 p))))
           :in-theory (disable pfield::sub
                               pfield::mul-of-add-arg1
                               pfield::mul-of-add-arg2
                               pfield::mul-of-sub-arg1
                               pfield::mul-of-sub-arg2
                               pfield::equal-of-mul-and-mul-same))))

(local
 (defthmd r2ps-sw-member-of-addition-for-outer-tangent
   (implies (and (dm::primep p)
                 (< 3 p)
                 (natp a) (natp b)
                 (nist-curve-member-p left p a b)
                 (nist-curve-member-p right p a b))
            (nist-curve-member-p (ecurve::curve-group-+ left right p a b) p a b))
   :hints (("Goal"
            :use (:instance ecurve::closure-of-curve-group-+
                            (ecurve::point1 left) (ecurve::point2 right)
                            (ecurve::p p) (ecurve::a a) (ecurve::b b))
            :in-theory (e/d (nist-curve-member-p)
                            (ecurve::closure-of-curve-group-+))))))

(defthm r2ps-sw-finite-same-x-implies-doubling
  (implies (and (dm::primep p)
                (< 3 p)
                (consp left) (consp right)
                (nist-curve-member-p left p a b)
                (nist-curve-member-p right p a b)
                (equal (car left) (car right))
                (consp (ecurve::curve-group-+ left right p a b)))
           (and (equal left right)
                (not (equal (cdr right) 0))))
  :rule-classes nil
  :hints (("Goal" :use r2ps-sw-equal-x-cases)))

(defthmd r2ps-sw-secant-slope-product-when-outer-finite
  (implies (and (dm::primep p)
                (< 3 p)
                (natp a) (natp b)
                (consp first) (consp middle) (consp last)
                (nist-curve-member-p first p a b)
                (nist-curve-member-p middle p a b)
                (nist-curve-member-p last p a b)
                (not (equal (car first) (car middle)))
                (not (equal (car middle) (car last)))
                (consp (ecurve::curve-group-+ (ecurve::curve-group-+ middle first p a b)
                                              last p a b)))
           (let* ((d (ecurve::curve-group-+ middle first p a b))
                  (alpha (r2ps-sw-chord-slope middle first p a))
                  (gamma (r2ps-sw-chord-slope middle last p a))
                  (beta (r2ps-sw-chord-slope d last p a)))
             (equal (pfield::mul (pfield::add alpha beta p) (pfield::sub gamma alpha p) p)
                    (pfield::sub (car last) (car first) p))))
  :hints (("Goal"
           :cases ((equal (car (ecurve::curve-group-+ middle first p a b))
                          (car last)))
           :use ((:instance r2ps-sw-affine-member-coordinates (point first))
                 (:instance r2ps-sw-affine-member-coordinates (point middle))
                 (:instance r2ps-sw-affine-member-coordinates (point last))
                 (:instance r2ps-sw-group-add-when-secant (left middle) (right first))
                 (:instance r2ps-sw-chord-quotient-zero (left middle) (right first))
                 (:instance r2ps-sw-member-of-addition-for-outer-tangent (left middle) (right first))
                 (:instance r2ps-sw-finite-same-x-implies-doubling
                            (left (ecurve::curve-group-+ middle first p a b))
                            (right last))
                 (:instance r2ps-sw-secant-slope-product
                            (x1 (car first)) (y1 (cdr first))
                            (x2 (car middle)) (y2 (cdr middle))
                            (x3 (car last)) (y3 (cdr last)))
                 (:instance r2ps-sw-slope-product-when-outer-tangent
                            (x1 (car first))
                            (x2 (car middle)) (y2 (cdr middle))
                            (x3 (car last)) (y3 (cdr last))
                            (alpha (r2ps-sw-secant-slope (car middle) (cdr middle)
                                                         (car first) (cdr first) p))))
           :in-theory (e/d (r2ps-sw-chord-slope r2ps-sw-line-sum r2ps-sw-line-sum-slope)
                           (pfield::sub
                            pfield::mul-of-add-arg1
                            pfield::mul-of-add-arg2
                            pfield::mul-of-sub-arg1
                            pfield::mul-of-sub-arg2)))))

(defthmd r2ps-sw-anchored-composition-is-line-sum
  (implies (and (posp p)
                (consp first) (consp middle) (consp last)
                (consp (ecurve::curve-group-+ middle first p a b))
                (consp (ecurve::curve-group-+ (ecurve::curve-group-+ middle first p a b)
                                              last p a b)))
           (let* ((d (ecurve::curve-group-+ middle first p a b))
                  (inner-slope (r2ps-sw-chord-slope middle first p a))
                  (outer-slope (r2ps-sw-chord-slope d last p a)))
             (equal (ecurve::curve-group-+ d last p a b)
                    (r2ps-sw-compose-line-sum inner-slope outer-slope
                                              (car middle) (cdr middle)
                                              (car first) (car last) p))))
  :hints (("Goal"
           :use ((:instance r2ps-sw-finite-add-is-line-sum (left middle) (right first))
                 (:instance r2ps-sw-finite-add-is-line-sum
                            (left (ecurve::curve-group-+ middle first p a b)) (right last)))
           :in-theory (enable r2ps-sw-compose-line-sum))))

(local
 (defthmd r2ps-sw-middle-anchored-finite-additions-agree
   (implies (and (dm::primep p)
                 (< 3 p)
                 (natp a) (natp b)
                 (consp first) (consp middle) (consp last)
                 (nist-curve-member-p first p a b)
                 (nist-curve-member-p middle p a b)
                 (nist-curve-member-p last p a b)
                 (not (equal (car first) (car middle)))
                 (not (equal (car middle) (car last)))
                 (not (equal (car first) (car last)))
                 (consp (ecurve::curve-group-+ (ecurve::curve-group-+ middle first p a b) last p a b))
                 (consp (ecurve::curve-group-+ (ecurve::curve-group-+ middle last p a b) first p a b)))
            (equal (ecurve::curve-group-+ (ecurve::curve-group-+ middle first p a b) last p a b)
                   (ecurve::curve-group-+ (ecurve::curve-group-+ middle last p a b) first p a b)))
  :hints (("Goal"
           :use (r2ps-sw-secant-slope-product-when-outer-finite
                 (:instance r2ps-sw-secant-slope-product-when-outer-finite (first last) (last first))
                 r2ps-sw-anchored-composition-is-line-sum
                 (:instance r2ps-sw-anchored-composition-is-line-sum (first last) (last first))
                 (:instance r2ps-sw-affine-member-coordinates (point first))
                 (:instance r2ps-sw-affine-member-coordinates (point middle))
                 (:instance r2ps-sw-affine-member-coordinates (point last))
                 (:instance r2ps-sw-compose-line-sums-same-from-slope-products
                            (x1 (car first))
                            (x2 (car middle)) (y2 (cdr middle))
                            (x3 (car last))
                            (alpha (r2ps-sw-chord-slope middle first p a))
                            (gamma (r2ps-sw-chord-slope middle last p a))
                            (beta (r2ps-sw-chord-slope (ecurve::curve-group-+ middle first p a b)
                                                       last p a))
                            (tau (r2ps-sw-chord-slope (ecurve::curve-group-+ middle last p a b)
                                                      first p a))))
           :in-theory (disable pfield::sub
                               pfield::mul-of-add-arg1
                               pfield::mul-of-add-arg2
                               pfield::mul-of-sub-arg1
                               pfield::mul-of-sub-arg2)))))

(defthmd r2ps-sw-add-associative-pairwise-distinct-finite
  (implies (and (dm::primep p)
                (< 3 p)
                (natp a) (natp b)
                (consp first) (consp middle) (consp last)
                (nist-curve-member-p first p a b)
                (nist-curve-member-p middle p a b)
                (nist-curve-member-p last p a b)
                (not (equal (car first) (car middle)))
                (not (equal (car middle) (car last)))
                (not (equal (car first) (car last)))
                (consp (ecurve::curve-group-+ (ecurve::curve-group-+ first middle p a b) last p a b))
                (consp (ecurve::curve-group-+ first (ecurve::curve-group-+ middle last p a b) p a b)))
           (equal (ecurve::curve-group-+ (ecurve::curve-group-+ first middle p a b) last p a b)
                  (ecurve::curve-group-+ first (ecurve::curve-group-+ middle last p a b) p a b)))
  :hints (("Goal"
           :use (r2ps-sw-middle-anchored-finite-additions-agree
                 (:instance r2ps-sw-add-commutative (left first) (right middle))
                 (:instance r2ps-sw-add-commutative
                            (left first) (right (ecurve::curve-group-+ middle last p a b)))
                 (:instance r2ps-sw-member-of-addition-for-outer-tangent (left middle) (right last))))))
