;; Algebraic laws of the concrete Kestrel affine addition.

(in-package "ACL2")

(include-book "../ec/ec-key")

(local (include-book "kestrel/prime-fields/prime-fields-rules" :dir :system))

(local
 (defthm r2ps-pfield-difference-of-squares
   (implies (posp p)
            (equal (pfield::mul (pfield::sub x y p) (pfield::add x y p) p)
                   (pfield::sub (pfield::mul x x p) (pfield::mul y y p) p)))
   :rule-classes nil
   :hints (("Goal" :in-theory (enable pfield::sub)))))

(defthmd r2ps-pfield-equal-square-cases
  (implies (and (dm::primep p) (posp p)
                (pfield::fep x p) (pfield::fep y p)
                (equal (pfield::mul x x p) (pfield::mul y y p)))
           (or (equal x y)
               (equal (pfield::add x y p) 0)))
  :hints (("Goal" :use r2ps-pfield-difference-of-squares
                  :in-theory (disable pfield::sub
                                      pfield::mul-of-add-arg1
                                      pfield::mul-of-add-arg2
                                      pfield::mul-of-sub-arg1
                                      pfield::mul-of-sub-arg2))))

(defthmd r2ps-sw-equal-x-cases
  (implies (and (dm::primep p)
                (< 3 p)
                (nist-curve-member-p left p a b)
                (nist-curve-member-p right p a b)
                (consp left)
                (consp right)
                (equal (car left) (car right)))
           (or (equal left right)
               (equal (pfield::add (cdr left) (cdr right) p) 0)))
  :hints (("Goal"
           :use (:instance r2ps-pfield-equal-square-cases
                           (x (cdr left)) (y (cdr right)))
           :in-theory (enable nist-curve-member-p
                              ecurve::pointp
                              ecurve::point-in-pxp-p
                              ecurve::point-on-weierstrass-elliptic-curve-p
                              pfield::fep))))

(defthm r2ps-sw-add-negate-right
  (equal (ecurve::curve-group-+ point (ecurve::curve-negate point p) p a b)
         :infinity)
  :hints (("Goal" :in-theory (enable ecurve::curve-group-+
                                     ecurve::curve-negate))))

(defthm r2ps-sw-add-negate-left
  (equal (ecurve::curve-group-+ (ecurve::curve-negate point p) point p a b)
         :infinity)
  :hints (("Goal" :in-theory (enable ecurve::curve-group-+
                                     ecurve::curve-negate))))

(local
 (defthm r2ps-pfield-div-of-two-negs
   (implies (and (dm::primep p) (posp p))
            (equal (pfield::div (pfield::neg x p) (pfield::neg y p) p)
                   (pfield::div x y p)))
   :rule-classes nil
   :hints (("Goal" :in-theory (enable pfield::div)))))

(defund r2ps-sw-secant-slope (x1 y1 x2 y2 p)
  (pfield::div (pfield::sub y2 y1 p) (pfield::sub x2 x1 p) p))

(defthmd r2ps-sw-secant-slope-symmetric
  (implies (and (dm::primep p) (posp p))
           (equal (r2ps-sw-secant-slope x1 y1 x2 y2 p)
                  (r2ps-sw-secant-slope x2 y2 x1 y1 p)))
  :hints (("Goal"
           :use (:instance r2ps-pfield-div-of-two-negs
                           (x (pfield::sub y2 y1 p))
                           (y (pfield::sub x2 x1 p)))
           :in-theory (e/d (r2ps-sw-secant-slope) (pfield::sub)))))

(defthmd r2ps-sw-secant-line
  (implies (and (dm::primep p)
                (posp p)
                (pfield::fep x1 p)
                (pfield::fep x2 p)
                (not (equal x1 x2)))
           (equal (pfield::mul (r2ps-sw-secant-slope x1 y1 x2 y2 p)
                               (pfield::sub x2 x1 p)
                               p)
                  (pfield::sub y2 y1 p)))
  :hints (("Goal"
           :use (:instance pfield::mul-of-div-same-arg2
                           (pfield::p p)
                           (x (pfield::sub x2 x1 p))
                           (y (pfield::sub y2 y1 p)))
           :in-theory (e/d (r2ps-sw-secant-slope)
                           (pfield::sub
                            pfield::mul-of-sub-arg1
                            pfield::mul-of-sub-arg2
                            pfield::mul-of-div-same-arg2)))))

(local
 (defthm r2ps-sw-secant-intercept-difference
   (implies (posp p)
            (equal (pfield::sub (pfield::sub (pfield::mul slope (pfield::sub x1 x p) p) y1 p)
                                (pfield::sub (pfield::mul slope (pfield::sub x2 x p) p) y2 p)
                                p)
                   (pfield::sub (pfield::sub y2 y1 p)
                                (pfield::mul slope (pfield::sub x2 x1 p) p)
                                p)))
   :rule-classes nil
   :hints (("Goal" :in-theory (enable pfield::sub)))))

(defthmd r2ps-sw-secant-intercept-symmetric
  (implies (and (dm::primep p)
                (posp p)
                (pfield::fep x1 p)
                (pfield::fep x2 p)
                (not (equal x1 x2)))
           (let ((slope (r2ps-sw-secant-slope x1 y1 x2 y2 p)))
             (equal (pfield::sub (pfield::mul slope (pfield::sub x1 x p) p) y1 p)
                    (pfield::sub (pfield::mul slope (pfield::sub x2 x p) p) y2 p))))
  :hints (("Goal"
           :use (:instance r2ps-sw-secant-intercept-difference
                           (slope (r2ps-sw-secant-slope x1 y1 x2 y2 p)))
           :in-theory (e/d (r2ps-sw-secant-line) (pfield::sub)))))

(local
 (defthm r2ps-pfield-sub-sub-symmetric
   (equal (pfield::sub (pfield::sub w x p) y p)
          (pfield::sub (pfield::sub w y p) x p))
   :hints (("Goal" :in-theory (enable pfield::sub)))))

(local
 (defthmd r2ps-sw-use-secant-slope
   (equal (pfield::div (pfield::sub y2 y1 p) (pfield::sub x2 x1 p) p)
          (r2ps-sw-secant-slope x1 y1 x2 y2 p))
   :hints (("Goal" :in-theory (enable r2ps-sw-secant-slope)))))

(defthmd r2ps-sw-add-commutative
  (implies (and (dm::primep p)
                (< 3 p)
                (nist-curve-member-p left p a b)
                (nist-curve-member-p right p a b))
           (equal (ecurve::curve-group-+ left right p a b)
                  (ecurve::curve-group-+ right left p a b)))
  :hints (("Goal"
           :use r2ps-sw-equal-x-cases
           :in-theory (e/d (ecurve::curve-group-+
                            r2ps-sw-use-secant-slope
                            r2ps-sw-secant-slope-symmetric
                            r2ps-sw-secant-intercept-symmetric
                            nist-curve-member-p
                            ecurve::pointp
                            ecurve::point-in-pxp-p
                            pfield::fep)
                           (pfield::sub
                            pfield::mul-of-sub-arg1
                            pfield::mul-of-sub-arg2)))))

(defthmd r2ps-ec-add-commutative
  (implies (and (r2ps-ec-curve-p curve)
                (r2ps-ec-member-p left curve)
                (r2ps-ec-member-p right curve))
           (equal (r2ps-ec-add left right curve)
                  (r2ps-ec-add right left curve)))
  :hints (("Goal" :in-theory (enable r2ps-sw-add-commutative
                                     p384-point-add p521-point-add
                                     p384-curve-member-p p521-curve-member-p))))
