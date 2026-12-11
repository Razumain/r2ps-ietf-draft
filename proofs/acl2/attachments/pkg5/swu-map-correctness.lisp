(in-package "ACL2")

(include-book "swu-square-root")
(local (include-book "kestrel/prime-fields/prime-fields-rules" :dir :system))

(defthm fep-of-swu-cube
  (implies (posp p)
           (pfield::fep (swu-cube x p) p))
  :hints (("Goal" :in-theory (enable swu-cube))))

(defthm fep-of-swu-curve-rhs
  (implies (posp p)
           (pfield::fep (swu-curve-rhs x p a b) p))
  :hints (("Goal" :in-theory (enable swu-curve-rhs))))

(defthm fep-of-swu-denominator-term
  (implies (posp p)
           (pfield::fep (swu-denominator-term t0 p) p))
  :hints (("Goal" :in-theory (enable swu-denominator-term))))

(defthm fep-of-swu-first-x
  (implies (and (posp p) (< 1 p))
           (pfield::fep (swu-first-x d p a b z) p))
  :hints (("Goal" :in-theory (enable swu-first-x))))

(defthm fep-of-swu-select-y-sign
  (implies (and (posp p) (pfield::fep y p))
           (pfield::fep (swu-select-y-sign u y p) p))
  :hints (("Goal" :in-theory (enable swu-select-y-sign))))

(defthm consp-of-swu-map
  (consp (swu-map u p a b z sqrt-minus-z))
  :hints (("Goal" :in-theory (enable swu-map))))

(defthm fep-of-car-of-swu-map
  (implies (and (posp p) (< 1 p))
           (pfield::fep (car (swu-map u p a b z sqrt-minus-z)) p))
  :hints (("Goal" :in-theory (enable swu-map))))

(defthm fep-of-cdr-of-swu-map
  (implies (and (posp p) (< 1 p))
           (pfield::fep (cdr (swu-map u p a b z sqrt-minus-z)) p))
  :hints (("Goal" :in-theory (enable swu-map))))

(local
 (defthmd swu-cancel-first-x-denominator
   (implies (and (dm::primep p)
                 (posp p)
                 (< 2 p)
                 (pfield::fep a p)
                 (pfield::fep d p)
                 (not (equal a 0))
                 (not (equal d 0)))
            (equal (pfield::mul (pfield::mul a d p)
                                (swu-first-x d p a b z) p)
                   (pfield::neg (pfield::mul b (pfield::add d 1 p) p) p)))
   :hints (("Goal" :in-theory (e/d (swu-first-x)
                                   (pfield::mul-associative))))))

; For t = Z*u^2 and d = t^2+t, expanding the curve equation gives
; g(t*x)-t^3*g(x) = (1-t) * (a*d*x + b*(1+d)).
(local
 (defthmd swu-curve-rhs-at-scaled-x
   (implies (and (posp p) (< 1 p)
                 (pfield::fep t0 p)
                 (pfield::fep x p)
                 (pfield::fep a p)
                 (pfield::fep b p))
            (equal (pfield::sub (swu-curve-rhs (pfield::mul t0 x p) p a b)
                                (pfield::mul (swu-cube t0 p)
                                             (swu-curve-rhs x p a b) p) p)
                   (pfield::mul
                    (pfield::sub 1 t0 p)
                    (pfield::add
                     (pfield::mul (pfield::mul a (swu-denominator-term t0 p) p)
                                  x p)
                     (pfield::mul b (pfield::add (swu-denominator-term t0 p) 1 p) p)
                     p)
                    p)))
   :hints (("Goal" :in-theory (enable swu-curve-rhs swu-cube
                                      swu-square swu-denominator-term)))))

(local
 (defthmd swu-second-rhs-at-first-x
   (implies (and (dm::primep p)
                 (posp p)
                 (< 2 p)
                 (pfield::fep a p)
                 (pfield::fep b p)
                 (pfield::fep t0 p)
                 (not (equal a 0))
                 (not (equal (swu-denominator-term t0 p) 0)))
            (let ((x (swu-first-x (swu-denominator-term t0 p) p a b z)))
              (equal (swu-curve-rhs (pfield::mul t0 x p) p a b)
                     (pfield::mul (swu-cube t0 p) (swu-curve-rhs x p a b) p))))
   :hints (("Goal" :use (:instance swu-curve-rhs-at-scaled-x
                         (x (swu-first-x (swu-denominator-term t0 p) p a b z)))
            :in-theory (e/d (swu-cancel-first-x-denominator
                             pfield::equal-of-0-and-add-of-neg-arg2)
                            (pfield::sub
                             pfield::mul-associative
                             pfield::mul-of-add-arg1
                             pfield::mul-of-add-arg2
                             pfield::mul-of-sub-arg1
                             pfield::mul-of-sub-arg2))))))

(local
 (defthmd swu-square-of-product
   (implies (posp p)
            (equal (swu-square (pfield::mul x y p) p)
                   (pfield::mul (swu-square x p) (swu-square y p) p)))
   :hints (("Goal" :in-theory (enable swu-square)))))

(local
 (defthmd swu-scaled-root-square
   (implies (and (dm::primep p)
                 (posp p)
                 (< 2 p)
                 (posp (/ (+ p 1) 4))
                 (pfield::fep gx1 p)
                 (equal (swu-square sqrt-minus-z p) (pfield::neg z p))
                 (not (equal (swu-square (swu-root-candidate gx1 p) p) gx1)))
            (let* ((t0 (pfield::mul z (swu-square u p) p))
                   (r (swu-root-candidate gx1 p))
                   (y2 (pfield::mul (pfield::mul t0 u p)
                                    (pfield::mul sqrt-minus-z r p) p)))
              (equal (swu-square y2 p)
                     (pfield::mul (swu-cube t0 p) gx1 p))))
   :hints (("Goal" :use (:instance swu-root-candidate-square-when-not-root (x gx1))
            :in-theory (enable swu-square-of-product swu-cube)))))

(defthmd swu-map-satisfies-curve-equation
  (implies (and (dm::primep p)
                (posp p)
                (< 2 p)
                (posp (/ (+ p 1) 4))
                (pfield::fep a p)
                (pfield::fep b p)
                (not (equal a 0))
                (equal (swu-square sqrt-minus-z p) (pfield::neg z p))
                (let ((exceptional-rhs (swu-curve-rhs (swu-first-x 0 p a b z) p a b)))
                  (equal (swu-square (swu-root-candidate exceptional-rhs p) p) exceptional-rhs)))
           (let ((point (swu-map u p a b z sqrt-minus-z)))
             (equal (swu-square (cdr point) p)
                    (swu-curve-rhs (car point) p a b))))
  :hints (("Goal"
           :cases ((equal (swu-denominator-term (pfield::mul z (swu-square u p) p) p) 0))
           :in-theory (e/d (swu-map
                            swu-second-rhs-at-first-x
                            swu-scaled-root-square)
                           (pfield::mul-associative
                            pfield::mul-commutative
                            pfield::mul-commutative-2)))))
