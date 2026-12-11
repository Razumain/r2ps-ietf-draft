;; Algebraic reversal of a finite chord sum along its reflected line.

(in-package "ACL2")

(include-book "tangent-addition")

(local (include-book "kestrel/prime-fields/prime-fields-rules" :dir :system))

(defthm fep-of-r2ps-sw-line-sum-abscissa
  (implies (posp p)
           (pfield::fep (car (r2ps-sw-line-sum slope x1 y1 x2 p)) p))
  :hints (("Goal" :in-theory (enable r2ps-sw-line-sum))))

(defthm fep-of-r2ps-sw-line-sum-ordinate
  (implies (posp p)
           (pfield::fep (cdr (r2ps-sw-line-sum slope x1 y1 x2 p)) p))
  :hints (("Goal" :in-theory (enable r2ps-sw-line-sum))))

(local
 (defthmd r2ps-sw-reversed-line-abscissa
   (implies (and (posp p) (pfield::fep x1 p) (pfield::fep x2 p))
            (equal (r2ps-sw-third-x (pfield::neg slope p)
                                      (r2ps-sw-third-x slope x1 x2 p)
                                      x1 p)
                   x2))
   :hints (("Goal" :in-theory (enable r2ps-sw-third-x pfield::sub)))))

(local
 (defthmd r2ps-sw-reversed-line-ordinate
   (implies (posp p)
            (let ((middle (r2ps-sw-line-sum slope x1 y1 x2 p)))
              (equal (pfield::neg (r2ps-sw-line-value (pfield::neg slope p)
                                                       (car middle) (cdr middle) x2 p)
                                   p)
                     (r2ps-sw-line-value slope x1 y1 x2 p))))
   :hints (("Goal" :in-theory (enable r2ps-sw-line-sum
                                      r2ps-sw-line-value pfield::sub)))))

(defthmd r2ps-sw-reverse-line-sum
  (implies (and (posp p) (pfield::fep x1 p) (pfield::fep x2 p))
           (let ((middle (r2ps-sw-line-sum slope x1 y1 x2 p)))
             (equal (r2ps-sw-line-sum (pfield::neg slope p)
                                      (car middle) (cdr middle) x1 p)
                    (cons x2 (r2ps-sw-line-value slope x1 y1 x2 p)))))
  :hints (("Goal"
           :use (r2ps-sw-reversed-line-abscissa r2ps-sw-reversed-line-ordinate)
           :in-theory (enable r2ps-sw-line-sum))))

(local
 (defthmd r2ps-sw-reverse-secant-numerator
   (implies (posp p)
            (let ((middle (r2ps-sw-line-sum slope x1 y1 x2 p)))
              (equal (pfield::sub (pfield::neg y1 p) (cdr middle) p)
                     (pfield::mul (pfield::neg slope p)
                                  (pfield::sub x1 (car middle) p)
                                  p))))
   :hints (("Goal" :in-theory (enable r2ps-sw-line-sum
                                      r2ps-sw-line-value pfield::sub)))))

(defthmd r2ps-sw-reverse-secant-slope
  (implies (and (dm::primep p)
                (posp p)
                (pfield::fep x1 p)
                (not (equal (car (r2ps-sw-line-sum slope x1 y1 x2 p)) x1)))
           (let ((middle (r2ps-sw-line-sum slope x1 y1 x2 p)))
             (equal (r2ps-sw-secant-slope (car middle) (cdr middle)
                                          x1 (pfield::neg y1 p) p)
                    (pfield::neg slope p))))
  :hints (("Goal"
           :in-theory (e/d (r2ps-sw-secant-slope r2ps-sw-reverse-secant-numerator)
                           (pfield::sub
                            pfield::mul-of-neg-arg1 pfield::mul-of-neg-arg2
                            pfield::mul-of-sub-arg1 pfield::mul-of-sub-arg2)))))

(local
 (defthmd r2ps-sw-reverse-tangent-numerator
   (implies (posp p)
            (equal (pfield::mul (pfield::mul 2 y p) slope p)
                   (pfield::mul (pfield::mul 2 (pfield::neg y p) p)
                                (pfield::neg slope p) p)))
   :hints (("Goal" :in-theory (enable pfield::sub)))))

(defthmd r2ps-sw-reverse-tangent-slope
  (implies (and (dm::primep p) (< 3 p) (pfield::fep y p)
                (not (equal y 0))
                (equal (r2ps-sw-curve-derivative x p a)
                       (pfield::mul (pfield::mul 2 y p) slope p)))
           (equal (r2ps-sw-tangent-slope x (pfield::neg y p) p a)
                  (pfield::neg slope p)))
  :hints (("Goal"
           :use (r2ps-sw-reverse-tangent-numerator
                 (:instance pfield::div-of-mul-same-arg1-arg1
                            (pfield::p p)
                            (pfield::x (pfield::neg slope p))
                            (pfield::y (pfield::mul 2 (pfield::neg y p) p))))
           :in-theory (e/d (r2ps-sw-tangent-slope)
                           (pfield::mul-of-neg-arg1 pfield::mul-of-neg-arg2
                            pfield::mul-associative
                            pfield::mul-commutative pfield::mul-commutative-2
                            pfield::equal-of-mul-and-mul-same
                            pfield::div-of-mul-same-arg1-arg1)))))
