(in-package "ACL2")

(include-book "secant-slopes")
(local (include-book "kestrel/prime-fields/prime-fields-rules" :dir :system))

(local
 (defthmd r2ps-sw-negate-scaled-difference
   (equal (pfield::neg (pfield::mul m (pfield::sub alpha gamma p) p) p)
          (pfield::mul m (pfield::sub gamma alpha p) p))
   :hints (("Goal"
            :use (:instance pfield::mul-of-neg-arg2
                            (pfield::y m) (pfield::x (pfield::sub alpha gamma p))
                            (pfield::p p))
            :in-theory (disable pfield::sub
                                pfield::mul-of-sub-arg1
                                pfield::mul-of-sub-arg2
                                pfield::mul-of-neg-arg1
                                pfield::mul-of-neg-arg2)))))

(local
 (defthmd r2ps-sw-slope-product-reverse-signs
   (implies (and (posp p) (pfield::fep x1 p) (pfield::fep x3 p))
            (equal (equal (pfield::mul m (pfield::sub alpha gamma p) p)
                          (pfield::sub x1 x3 p))
                   (equal (pfield::mul m (pfield::sub gamma alpha p) p)
                          (pfield::sub x3 x1 p))))
   :hints (("Goal"
            :use (:instance pfield::equal-of-neg-and-neg
                            (pfield::x1 (pfield::mul m (pfield::sub gamma alpha p) p))
                            (pfield::x2 (pfield::sub x3 x1 p))
                            (pfield::p p))
            :in-theory (e/d (r2ps-sw-negate-scaled-difference)
                            (pfield::sub
                             pfield::mul-of-sub-arg1
                             pfield::mul-of-sub-arg2
                             pfield::equal-of-neg-and-neg
                             pfield::equal-of-neg))))))


(local
 (defthm r2ps-sw-slope-sums-equal
   (implies (and (dm::primep p)
                 (posp p)
                 (pfield::fep x1 p) (pfield::fep x3 p)
                 (pfield::fep m1 p) (pfield::fep m2 p)
                 (not (equal x1 x3))
                 (equal (pfield::mul m1 (pfield::sub gamma alpha p) p)
                        (pfield::sub x3 x1 p))
                 (equal (pfield::mul m2 (pfield::sub alpha gamma p) p)
                        (pfield::sub x1 x3 p)))
            (equal m1 m2))
   :rule-classes nil
   :hints (("Goal"
            :use ((:instance r2ps-sw-slope-product-reverse-signs (m m2))
                  (:instance pfield::equal-of-mul-and-mul-same
                             (pfield::x (pfield::sub gamma alpha p))
                             (pfield::y m1) (pfield::z m2) (pfield::p p)))
            :cases ((equal (pfield::sub gamma alpha p) 0))
            :in-theory (disable pfield::sub
                                pfield::mul-of-sub-arg1
                                pfield::mul-of-sub-arg2
                                pfield::equal-of-mul-and-mul-same)))))

(defthmd r2ps-sw-compose-line-sums-same-from-slope-products
  (implies (and (dm::primep p)
                (posp p)
                (pfield::fep x1 p) (pfield::fep x2 p) (pfield::fep x3 p)
                (pfield::fep y2 p)
                (pfield::fep alpha p) (pfield::fep beta p)
                (pfield::fep gamma p) (pfield::fep tau p)
                (not (equal x1 x3))
                (equal (pfield::mul (pfield::add alpha beta p)
                                    (pfield::sub gamma alpha p) p)
                       (pfield::sub x3 x1 p))
                (equal (pfield::mul (pfield::add gamma tau p)
                                    (pfield::sub alpha gamma p) p)
                       (pfield::sub x1 x3 p)))
           (equal (r2ps-sw-compose-line-sum alpha beta x2 y2 x1 x3 p)
                  (r2ps-sw-compose-line-sum gamma tau x2 y2 x3 x1 p)))
  :hints (("Goal"
           :use ((:instance r2ps-sw-slope-sums-equal
                            (m1 (pfield::add alpha beta p))
                            (m2 (pfield::add gamma tau p)))
                 (:instance r2ps-sw-compose-line-sums-same
                            (m (pfield::add alpha beta p))))
           :in-theory (disable pfield::sub
                               pfield::mul-of-add-arg1
                               pfield::mul-of-add-arg2
                               pfield::mul-of-sub-arg1
                               pfield::mul-of-sub-arg2))))

(local
 (defthmd r2ps-sw-compose-line-sums-same-for-secants
   (implies (and (dm::primep p)
                 (posp p)
                 (< 3 p)
                 (pfield::fep x1 p) (pfield::fep x2 p) (pfield::fep x3 p)
                 (pfield::fep y1 p) (pfield::fep y2 p) (pfield::fep y3 p)
                 (not (equal x2 x1))
                 (not (equal x2 x3))
                 (not (equal x1 x3))
                 (equal (pfield::mul y1 y1 p) (r2ps-sw-curve-rhs x1 p a b))
                 (equal (pfield::mul y2 y2 p) (r2ps-sw-curve-rhs x2 p a b))
                 (equal (pfield::mul y3 y3 p) (r2ps-sw-curve-rhs x3 p a b))
                 (let ((alpha (r2ps-sw-secant-slope x2 y2 x1 y1 p))
                       (gamma (r2ps-sw-secant-slope x2 y2 x3 y3 p)))
                   (and (not (equal x3 (r2ps-sw-third-x alpha x2 x1 p)))
                        (not (equal x1 (r2ps-sw-third-x gamma x2 x3 p))))))
            (let* ((alpha (r2ps-sw-secant-slope x2 y2 x1 y1 p))
                   (gamma (r2ps-sw-secant-slope x2 y2 x3 y3 p))
                   (beta (r2ps-sw-line-sum-slope alpha x2 y2 x1 x3 y3 p))
                   (tau (r2ps-sw-line-sum-slope gamma x2 y2 x3 x1 y1 p)))
              (equal (r2ps-sw-compose-line-sum alpha beta x2 y2 x1 x3 p)
                     (r2ps-sw-compose-line-sum gamma tau x2 y2 x3 x1 p))))
   :hints (("Goal"
            :use (r2ps-sw-secant-slope-product
                  (:instance r2ps-sw-secant-slope-product
                             (x1 x3) (y1 y3) (x3 x1) (y3 y1))
                  (:instance r2ps-sw-compose-line-sums-same-from-slope-products
                             (alpha (r2ps-sw-secant-slope x2 y2 x1 y1 p))
                             (gamma (r2ps-sw-secant-slope x2 y2 x3 y3 p))
                             (beta (r2ps-sw-line-sum-slope
                                    (r2ps-sw-secant-slope x2 y2 x1 y1 p) x2 y2 x1 x3 y3 p))
                             (tau (r2ps-sw-line-sum-slope
                                   (r2ps-sw-secant-slope x2 y2 x3 y3 p) x2 y2 x3 x1 y1 p))))
            :in-theory (disable r2ps-sw-line-sum-slope
                                pfield::sub
                                pfield::mul-of-add-arg1
                                pfield::mul-of-add-arg2
                                pfield::mul-of-sub-arg1
                                pfield::mul-of-sub-arg2)))))

(local
 (defthmd r2ps-sw-line-sum-as-kestrel-form
   (implies (posp p)
            (let ((x3 (r2ps-sw-third-x slope x1 x2 p)))
              (equal (r2ps-sw-line-sum slope x1 y1 x2 p)
                     (cons x3 (pfield::sub (pfield::mul slope (pfield::sub x1 x3 p) p) y1 p)))))
   :hints (("Goal" :in-theory (enable r2ps-sw-line-sum r2ps-sw-line-value pfield::sub)))))

(defthmd r2ps-sw-group-add-when-secant
  (implies (and (posp p)
                (consp left) (consp right)
                (not (equal (car left) (car right))))
           (equal (ecurve::curve-group-+ left right p a b)
                  (r2ps-sw-line-sum
                   (r2ps-sw-secant-slope (car left) (cdr left) (car right) (cdr right) p)
                   (car left) (cdr left) (car right) p)))
  :hints (("Goal" :in-theory (enable ecurve::curve-group-+
                                     r2ps-sw-line-sum-as-kestrel-form
                                     r2ps-sw-third-x
                                     r2ps-sw-secant-slope))))

(local
 (defthmd r2ps-sw-third-x-symmetric
   (implies (posp p)
            (equal (r2ps-sw-third-x slope x1 x2 p)
                   (r2ps-sw-third-x slope x2 x1 p)))
   :hints (("Goal" :in-theory (enable r2ps-sw-third-x pfield::sub)))))

(defthmd r2ps-sw-group-add-when-secant-swapped
  (implies (and (dm::primep p)
                (posp p)
                (consp left) (consp right)
                (pfield::fep (car left) p)
                (pfield::fep (car right) p)
                (not (equal (car left) (car right))))
           (equal (ecurve::curve-group-+ left right p a b)
                  (r2ps-sw-line-sum
                   (r2ps-sw-secant-slope (car right) (cdr right) (car left) (cdr left) p)
                   (car right) (cdr right) (car left) p)))
  :hints (("Goal"
           :use (r2ps-sw-group-add-when-secant
                 (:instance r2ps-sw-secant-slope-symmetric
                            (x1 (car left)) (y1 (cdr left))
                            (x2 (car right)) (y2 (cdr right)))
                 (:instance r2ps-sw-secant-intercept-symmetric
                            (x1 (car left)) (y1 (cdr left))
                            (x2 (car right)) (y2 (cdr right))
                            (x (r2ps-sw-third-x
                                (r2ps-sw-secant-slope (car left) (cdr left)
                                                      (car right) (cdr right) p)
                                (car left) (car right) p)))
                 (:instance r2ps-sw-third-x-symmetric
                            (slope (r2ps-sw-secant-slope (car left) (cdr left)
                                                        (car right) (cdr right) p))
                            (x1 (car left)) (x2 (car right))))
           :in-theory (e/d (r2ps-sw-line-sum-as-kestrel-form)
                           (pfield::sub
                            pfield::mul-of-sub-arg1
                            pfield::mul-of-sub-arg2)))))

(local
 (defthm consp-of-r2ps-sw-line-sum
   (consp (r2ps-sw-line-sum slope x1 y1 x2 p))
   :hints (("Goal" :in-theory (enable r2ps-sw-line-sum)))))

(local
 (defthm car-of-r2ps-sw-line-sum
   (equal (car (r2ps-sw-line-sum slope x1 y1 x2 p))
          (r2ps-sw-third-x slope x1 x2 p))
   :hints (("Goal" :in-theory (enable r2ps-sw-line-sum)))))

(local
 (defthmd r2ps-sw-left-secant-compose
   (implies (and (dm::primep p)
                 (posp p)
                 (consp first) (consp middle) (consp last)
                 (pfield::fep (car first) p)
                 (pfield::fep (car middle) p)
                 (not (equal (car first) (car middle)))
                 (not (equal (car (ecurve::curve-group-+ first middle p a b))
                             (car last))))
            (let* ((x1 (car first))
                   (x2 (car middle)) (y2 (cdr middle))
                   (x3 (car last)) (y3 (cdr last))
                   (alpha (r2ps-sw-secant-slope x2 y2 x1 (cdr first) p))
                   (beta (r2ps-sw-line-sum-slope alpha x2 y2 x1 x3 y3 p)))
              (equal (ecurve::curve-group-+ (ecurve::curve-group-+ first middle p a b)
                                            last p a b)
                     (r2ps-sw-compose-line-sum alpha beta x2 y2 x1 x3 p))))
   :hints (("Goal"
            :use ((:instance r2ps-sw-group-add-when-secant-swapped (left first) (right middle))
                  (:instance r2ps-sw-group-add-when-secant
                             (left (ecurve::curve-group-+ first middle p a b))
                             (right last)))
            :in-theory (enable r2ps-sw-compose-line-sum r2ps-sw-line-sum-slope)))))

(local
 (defthmd r2ps-sw-right-secant-compose
   (implies (and (dm::primep p)
                 (posp p)
                 (consp first) (consp middle) (consp last)
                 (pfield::fep (car first) p)
                 (not (equal (car middle) (car last)))
                 (not (equal (car (ecurve::curve-group-+ middle last p a b))
                             (car first))))
            (let* ((x1 (car first)) (y1 (cdr first))
                   (x2 (car middle)) (y2 (cdr middle))
                   (x3 (car last))
                   (gamma (r2ps-sw-secant-slope x2 y2 x3 (cdr last) p))
                   (tau (r2ps-sw-line-sum-slope gamma x2 y2 x3 x1 y1 p)))
              (equal (ecurve::curve-group-+ first
                                            (ecurve::curve-group-+ middle last p a b)
                                            p a b)
                     (r2ps-sw-compose-line-sum gamma tau x2 y2 x3 x1 p))))
   :hints (("Goal"
            :use ((:instance r2ps-sw-group-add-when-secant (left middle) (right last))
                  (:instance r2ps-sw-group-add-when-secant-swapped
                             (left first)
                             (right (ecurve::curve-group-+ middle last p a b))))
            :in-theory (enable r2ps-sw-compose-line-sum r2ps-sw-line-sum-slope)))))

(defthmd r2ps-sw-affine-member-coordinates
  (implies (and (consp point) (nist-curve-member-p point p a b))
           (and (pfield::fep (car point) p)
                (pfield::fep (cdr point) p)
                (equal (pfield::mul (cdr point) (cdr point) p)
                       (r2ps-sw-curve-rhs (car point) p a b))))
  :hints (("Goal" :in-theory (enable nist-curve-member-p
                                     ecurve::pointp
                                     ecurve::point-in-pxp-p
                                     ecurve::point-on-weierstrass-elliptic-curve-p
                                     r2ps-sw-curve-rhs))))

(defthmd r2ps-sw-add-associative-pairwise-distinct-secants
  (implies (and (dm::primep p)
                (< 3 p)
                (consp first) (consp middle) (consp last)
                (nist-curve-member-p first p a b)
                (nist-curve-member-p middle p a b)
                (nist-curve-member-p last p a b)
                (not (equal (car first) (car middle)))
                (not (equal (car middle) (car last)))
                (not (equal (car first) (car last)))
                (not (equal (car (ecurve::curve-group-+ first middle p a b))
                            (car last)))
                (not (equal (car (ecurve::curve-group-+ middle last p a b))
                            (car first))))
           (equal (ecurve::curve-group-+ (ecurve::curve-group-+ first middle p a b)
                                         last p a b)
                  (ecurve::curve-group-+ first
                                         (ecurve::curve-group-+ middle last p a b)
                                         p a b)))
  :hints (("Goal"
           :use (r2ps-sw-left-secant-compose
                 r2ps-sw-right-secant-compose
                 (:instance r2ps-sw-affine-member-coordinates (point first))
                 (:instance r2ps-sw-affine-member-coordinates (point middle))
                 (:instance r2ps-sw-affine-member-coordinates (point last))
                 (:instance r2ps-sw-group-add-when-secant-swapped (left first) (right middle))
                 (:instance r2ps-sw-group-add-when-secant (left middle) (right last))
                 (:instance r2ps-sw-compose-line-sums-same-for-secants
                            (x1 (car first)) (y1 (cdr first))
                            (x2 (car middle)) (y2 (cdr middle))
                            (x3 (car last)) (y3 (cdr last))))
           :in-theory (disable r2ps-sw-line-sum-slope))))
