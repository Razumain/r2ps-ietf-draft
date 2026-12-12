(in-package "ACL2")

(include-book "../group/affine-addition")
(local (include-book "kestrel/prime-fields/prime-fields-rules" :dir :system))

(defund r2ps-sw-line-value (slope anchor-x anchor-y x p)
  (pfield::add anchor-y
               (pfield::mul slope (pfield::sub x anchor-x p) p)
               p))

(defund r2ps-sw-third-x (slope x1 x2 p)
  (pfield::sub (pfield::sub (pfield::mul slope slope p) x1 p) x2 p))

(defund r2ps-sw-curve-rhs (x p a b)
  (pfield::add (pfield::mul x (pfield::mul x x p) p)
               (pfield::add (pfield::mul a x p) b p)
               p))

; For a line through (x1,y1), the polynomial f(X)-L(X)^2 differs
; from its value at x1 by (X-x1) times this monic quadratic.
(defund r2ps-sw-line-quotient (slope x1 y1 x p a)
  (pfield::sub
   (pfield::add (pfield::mul x x p)
                (pfield::add (pfield::mul x x1 p)
                             (pfield::add (pfield::mul x1 x1 p) a p)
                             p)
                p)
   (pfield::mul slope
                (pfield::add (r2ps-sw-line-value slope x1 y1 x p) y1 p)
                p)
   p))

(defthm fep-of-r2ps-sw-secant-slope
  (implies (and (posp p) (< 1 p))
           (pfield::fep (r2ps-sw-secant-slope x1 y1 x2 y2 p) p))
  :hints (("Goal" :in-theory (enable r2ps-sw-secant-slope))))

(defthm fep-of-r2ps-sw-line-value
  (implies (posp p)
           (pfield::fep (r2ps-sw-line-value slope x1 y1 x p) p))
  :hints (("Goal" :in-theory (enable r2ps-sw-line-value))))

(defthm fep-of-r2ps-sw-third-x
  (implies (posp p)
           (pfield::fep (r2ps-sw-third-x slope x1 x2 p) p))
  :hints (("Goal" :in-theory (enable r2ps-sw-third-x))))

(defthm fep-of-r2ps-sw-curve-rhs
  (implies (posp p)
           (pfield::fep (r2ps-sw-curve-rhs x p a b) p))
  :hints (("Goal" :in-theory (enable r2ps-sw-curve-rhs))))

(defthm fep-of-r2ps-sw-line-quotient
  (implies (posp p)
           (pfield::fep (r2ps-sw-line-quotient slope x1 y1 x p a) p))
  :hints (("Goal" :in-theory (enable r2ps-sw-line-quotient))))

(defthmd r2ps-sw-line-value-at-anchor
  (implies (and (posp p) (pfield::fep y1 p))
           (equal (r2ps-sw-line-value slope x1 y1 x1 p) y1))
  :hints (("Goal" :in-theory (enable r2ps-sw-line-value))))

(defthmd r2ps-sw-line-value-of-secant-at-second-point
  (implies (and (dm::primep p)
                (posp p)
                (pfield::fep x1 p)
                (pfield::fep x2 p)
                (pfield::fep y2 p)
                (not (equal x1 x2)))
           (equal (r2ps-sw-line-value (r2ps-sw-secant-slope x1 y1 x2 y2 p)
                                      x1 y1 x2 p)
                  y2))
  :hints (("Goal" :in-theory (e/d (r2ps-sw-line-value r2ps-sw-secant-line)
                                  (pfield::sub
                                   pfield::mul-of-sub-arg1
                                   pfield::mul-of-sub-arg2)))))

(local
 (defthmd r2ps-sw-line-defect-at-anchor
   (implies (and (posp p) (pfield::fep x p) (pfield::fep x1 p)
                 (pfield::fep y1 p) (pfield::fep slope p))
            (let ((lx (r2ps-sw-line-value slope x1 y1 x p)))
              (equal (pfield::sub (r2ps-sw-curve-rhs x p a b) (pfield::mul lx lx p) p)
                     (pfield::add (pfield::sub (r2ps-sw-curve-rhs x1 p a b)
                                               (pfield::mul y1 y1 p) p)
                                  (pfield::mul (pfield::sub x x1 p)
                                               (r2ps-sw-line-quotient slope x1 y1 x p a)
                                               p)
                                  p))))
   :hints (("Goal" :in-theory (enable r2ps-sw-line-value
                                      r2ps-sw-line-quotient
                                      r2ps-sw-curve-rhs
                                      pfield::sub)))))

(defthmd r2ps-sw-line-quotient-difference
  (implies (and (posp p)
                (pfield::fep x1 p) (pfield::fep x2 p) (pfield::fep x p))
           (equal (pfield::sub (r2ps-sw-line-quotient slope x1 y1 x p a)
                               (r2ps-sw-line-quotient slope x1 y1 x2 p a)
                               p)
                  (pfield::mul (pfield::sub x x2 p)
                               (pfield::sub x (r2ps-sw-third-x slope x1 x2 p) p)
                               p)))
  :hints (("Goal" :in-theory (enable r2ps-sw-line-value
                                     r2ps-sw-line-quotient
                                     r2ps-sw-third-x
                                     pfield::sub))))

(defthmd r2ps-sw-line-defect-factorization
  (implies (and (posp p)
                (pfield::fep x1 p) (pfield::fep x2 p) (pfield::fep x p)
                (pfield::fep y1 p) (pfield::fep slope p)
                (equal (pfield::mul y1 y1 p) (r2ps-sw-curve-rhs x1 p a b))
                (equal (r2ps-sw-line-quotient slope x1 y1 x2 p a) 0))
           (let ((lx (r2ps-sw-line-value slope x1 y1 x p))
                 (x3 (r2ps-sw-third-x slope x1 x2 p)))
             (equal (pfield::sub (r2ps-sw-curve-rhs x p a b) (pfield::mul lx lx p) p)
                    (pfield::mul (pfield::sub x x1 p)
                                 (pfield::mul (pfield::sub x x2 p)
                                              (pfield::sub x x3 p) p)
                                 p))))
  :hints (("Goal" :use (r2ps-sw-line-defect-at-anchor
                       r2ps-sw-line-quotient-difference)
           :in-theory (disable pfield::sub
                               pfield::mul-of-sub-arg1
                               pfield::mul-of-sub-arg2
                               pfield::mul-of-add-arg1
                               pfield::mul-of-add-arg2))))

(defthmd r2ps-sw-line-quotient-at-second-point
  (implies (and (dm::primep p) (posp p)
                (pfield::fep x1 p) (pfield::fep x2 p)
                (pfield::fep y1 p) (pfield::fep slope p)
                (not (equal x1 x2))
                (equal (pfield::mul y1 y1 p) (r2ps-sw-curve-rhs x1 p a b))
                (let ((y2 (r2ps-sw-line-value slope x1 y1 x2 p)))
                  (equal (pfield::mul y2 y2 p) (r2ps-sw-curve-rhs x2 p a b))))
           (equal (r2ps-sw-line-quotient slope x1 y1 x2 p a) 0))
  :hints (("Goal" :use (:instance r2ps-sw-line-defect-at-anchor (x x2))
           :in-theory (disable pfield::sub
                               pfield::mul-of-sub-arg1
                               pfield::mul-of-sub-arg2))))

(defthmd r2ps-sw-secant-defect-factorization
  (implies (and (dm::primep p)
                (posp p)
                (pfield::fep x1 p) (pfield::fep x2 p) (pfield::fep x p)
                (pfield::fep y1 p) (pfield::fep y2 p)
                (not (equal x1 x2))
                (equal (pfield::mul y1 y1 p) (r2ps-sw-curve-rhs x1 p a b))
                (equal (pfield::mul y2 y2 p) (r2ps-sw-curve-rhs x2 p a b)))
           (let* ((slope (r2ps-sw-secant-slope x1 y1 x2 y2 p))
                  (lx (r2ps-sw-line-value slope x1 y1 x p))
                  (x3 (r2ps-sw-third-x slope x1 x2 p)))
             (equal (pfield::sub (r2ps-sw-curve-rhs x p a b) (pfield::mul lx lx p) p)
                    (pfield::mul (pfield::sub x x1 p)
                                 (pfield::mul (pfield::sub x x2 p)
                                              (pfield::sub x x3 p) p)
                                 p))))
  :hints (("Goal"
           :use ((:instance r2ps-sw-line-defect-factorization
                            (slope (r2ps-sw-secant-slope x1 y1 x2 y2 p)))
                 (:instance r2ps-sw-line-quotient-at-second-point
                            (slope (r2ps-sw-secant-slope x1 y1 x2 y2 p))))
           :in-theory (e/d (r2ps-sw-line-value-of-secant-at-second-point)
                           (pfield::sub
                            pfield::mul-of-sub-arg1
                            pfield::mul-of-sub-arg2
                            pfield::mul-of-add-arg1
                            pfield::mul-of-add-arg2)))))
