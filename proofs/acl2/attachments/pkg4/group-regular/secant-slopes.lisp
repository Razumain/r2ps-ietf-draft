(in-package "ACL2")

(include-book "coordinate-kernel")
(local (include-book "kestrel/prime-fields/prime-fields-rules" :dir :system))

(defthmd r2ps-sw-difference-of-lines-with-common-anchor
  (implies (posp p)
           (equal (pfield::sub (r2ps-sw-line-value second x2 y2 x p)
                               (r2ps-sw-line-value first x2 y2 x p) p)
                  (pfield::mul (pfield::sub second first p)
                               (pfield::sub x x2 p) p)))
  :hints (("Goal" :in-theory (enable r2ps-sw-line-value pfield::sub))))

(defthmd r2ps-sw-sum-of-lines-with-opposite-values-at-anchor
  (implies (posp p)
           (let* ((other-y (pfield::neg (r2ps-sw-line-value first x2 y2 other-x p) p))
                  (line1 (r2ps-sw-line-value first x2 y2 x p))
                  (line2 (r2ps-sw-line-value second other-x other-y x p)))
             (equal (pfield::add line1 line2 p)
                    (pfield::mul (pfield::add first second p)
                                 (pfield::sub x other-x p) p))))
  :hints (("Goal" :in-theory (enable r2ps-sw-line-value pfield::sub))))

(defthmd r2ps-sw-square-difference
  (implies (posp p)
           (equal (pfield::mul (pfield::sub x y p) (pfield::add x y p) p)
                  (pfield::sub (pfield::mul x x p) (pfield::mul y y p) p)))
  :hints (("Goal" :in-theory (enable pfield::sub))))

(local
 (defthmd r2ps-sw-chord-products
   (implies (and (dm::primep p)
                 (posp p)
                 (< 3 p)
                 (pfield::fep x1 p) (pfield::fep x2 p) (pfield::fep x3 p)
                 (pfield::fep y1 p) (pfield::fep y2 p) (pfield::fep y3 p)
                 (not (equal x2 x1)) (not (equal x2 x3))
                 (equal (pfield::mul y1 y1 p) (r2ps-sw-curve-rhs x1 p a b))
                 (equal (pfield::mul y2 y2 p) (r2ps-sw-curve-rhs x2 p a b))
                 (equal (pfield::mul y3 y3 p) (r2ps-sw-curve-rhs x3 p a b)))
            (let* ((alpha (r2ps-sw-secant-slope x2 y2 x1 y1 p))
                   (d (r2ps-sw-third-x alpha x2 x1 p))
                   (lx (r2ps-sw-line-value alpha x2 y2 x3 p)))
              (equal (pfield::mul (pfield::sub y3 lx p) (pfield::add y3 lx p) p)
                     (pfield::mul (pfield::sub x3 x2 p)
                                  (pfield::mul (pfield::sub x3 x1 p)
                                               (pfield::sub x3 d p) p)
                                  p))))
   :hints (("Goal" :use (:instance r2ps-sw-secant-defect-factorization
                                   (x1 x2) (x2 x1) (y1 y2) (y2 y1) (x x3))
            :in-theory (e/d (r2ps-sw-square-difference)
                            (pfield::sub
                             pfield::mul-of-sub-arg1
                             pfield::mul-of-sub-arg2
                             pfield::mul-of-add-arg1
                             pfield::mul-of-add-arg2))))))

(defthmd r2ps-sw-cancel-two-chord-factors
  (implies (and (dm::primep p)
                (posp p) (< 1 p)
                (pfield::fep u p) (pfield::fep v p)
                (pfield::fep delta p) (pfield::fep m p)
                (pfield::fep r p)
                (not (equal u 0)) (not (equal v 0))
                (equal (pfield::mul (pfield::mul delta u p)
                                    (pfield::mul m v p) p)
                       (pfield::mul u (pfield::mul r v p) p)))
           (equal (pfield::mul m delta p) r))
  :hints (("Goal"
           :use (:instance pfield::equal-of-mul-and-mul-same
                           (pfield::x (pfield::mul u v p))
                           (pfield::y (pfield::mul m delta p))
                           (pfield::z r)
                           (pfield::p p))
           :in-theory (disable pfield::equal-of-mul-and-mul-same))))

(defthmd r2ps-sw-slope-difference-at-third-point
  (implies (and (dm::primep p)
                (posp p)
                (pfield::fep x2 p) (pfield::fep x3 p)
                (pfield::fep y3 p)
                (not (equal x2 x3)))
           (let ((gamma (r2ps-sw-secant-slope x2 y2 x3 y3 p)))
             (equal (pfield::sub y3 (r2ps-sw-line-value alpha x2 y2 x3 p) p)
                    (pfield::mul (pfield::sub gamma alpha p) (pfield::sub x3 x2 p) p))))
  :hints (("Goal"
           :use (:instance r2ps-sw-difference-of-lines-with-common-anchor
                           (first alpha)
                           (second (r2ps-sw-secant-slope x2 y2 x3 y3 p))
                           (x x3))
           :in-theory (e/d (r2ps-sw-line-value-of-secant-at-second-point)
                           (pfield::sub
                            pfield::mul-of-sub-arg1
                            pfield::mul-of-sub-arg2)))))

(defthmd r2ps-sw-slope-sum-at-third-point
  (implies (and (dm::primep p)
                (posp p)
                (pfield::fep x3 p)
                (pfield::fep y3 p)
                (not (equal x3 (r2ps-sw-third-x alpha x2 x1 p))))
           (let* ((d (r2ps-sw-third-x alpha x2 x1 p))
                  (yd (pfield::neg (r2ps-sw-line-value alpha x2 y2 d p) p))
                  (beta (r2ps-sw-secant-slope d yd x3 y3 p)))
             (equal (pfield::add y3 (r2ps-sw-line-value alpha x2 y2 x3 p) p)
                    (pfield::mul (pfield::add alpha beta p) (pfield::sub x3 d p) p))))
  :hints (("Goal"
           :use (:instance r2ps-sw-sum-of-lines-with-opposite-values-at-anchor
                           (first alpha)
                           (other-x (r2ps-sw-third-x alpha x2 x1 p))
                           (second (r2ps-sw-secant-slope
                                    (r2ps-sw-third-x alpha x2 x1 p)
                                    (pfield::neg
                                     (r2ps-sw-line-value
                                      alpha x2 y2 (r2ps-sw-third-x alpha x2 x1 p) p) p)
                                    x3 y3 p))
                           (x x3))
           :in-theory (e/d (r2ps-sw-line-value-of-secant-at-second-point)
                           (pfield::sub
                            pfield::mul-of-add-arg1
                            pfield::mul-of-add-arg2
                            pfield::mul-of-sub-arg1
                            pfield::mul-of-sub-arg2)))))

(defun r2ps-sw-line-sum-slope (inner-slope x2 y2 x1 x3 y3 p)
  (let ((middle (r2ps-sw-line-sum inner-slope x2 y2 x1 p)))
    (r2ps-sw-secant-slope (car middle) (cdr middle) x3 y3 p)))

(defthm fep-of-r2ps-sw-line-sum-slope
  (implies (and (posp p) (< 1 p))
           (pfield::fep (r2ps-sw-line-sum-slope inner-slope x2 y2 x1 x3 y3 p) p))
  :hints (("Goal" :in-theory (enable r2ps-sw-line-sum-slope))))

; Factoring f(x3)-L_AB(x3)^2 gives a product of line values on
; one side and the three x-coordinate differences on the other.
; Cancel the shared differences x3-x2 and x3-x_{A+B}.
(defthmd r2ps-sw-secant-slope-product
  (implies (and (dm::primep p)
                (posp p)
                (< 3 p)
                (pfield::fep x1 p) (pfield::fep x2 p) (pfield::fep x3 p)
                (pfield::fep y1 p) (pfield::fep y2 p) (pfield::fep y3 p)
                (not (equal x2 x1)) (not (equal x2 x3))
                (equal (pfield::mul y1 y1 p) (r2ps-sw-curve-rhs x1 p a b))
                (equal (pfield::mul y2 y2 p) (r2ps-sw-curve-rhs x2 p a b))
                (equal (pfield::mul y3 y3 p) (r2ps-sw-curve-rhs x3 p a b))
                (let ((alpha (r2ps-sw-secant-slope x2 y2 x1 y1 p)))
                  (not (equal x3 (r2ps-sw-third-x alpha x2 x1 p)))))
           (let* ((alpha (r2ps-sw-secant-slope x2 y2 x1 y1 p))
                  (gamma (r2ps-sw-secant-slope x2 y2 x3 y3 p))
                  (beta (r2ps-sw-line-sum-slope alpha x2 y2 x1 x3 y3 p))
                  (m (pfield::add alpha beta p)))
             (equal (pfield::mul m (pfield::sub gamma alpha p) p)
                    (pfield::sub x3 x1 p))))
  :hints (("Goal"
           :use (r2ps-sw-chord-products
                 (:instance r2ps-sw-slope-difference-at-third-point
                            (alpha (r2ps-sw-secant-slope x2 y2 x1 y1 p)))
                 (:instance r2ps-sw-slope-sum-at-third-point
                            (alpha (r2ps-sw-secant-slope x2 y2 x1 y1 p)))
                 (:instance r2ps-sw-cancel-two-chord-factors
                            (u (pfield::sub x3 x2 p))
                            (v (pfield::sub x3
                                           (r2ps-sw-third-x
                                            (r2ps-sw-secant-slope x2 y2 x1 y1 p) x2 x1 p)
                                           p))
                            (r (pfield::sub x3 x1 p))
                            (delta (pfield::sub (r2ps-sw-secant-slope x2 y2 x3 y3 p)
                                                (r2ps-sw-secant-slope x2 y2 x1 y1 p) p))
                            (m (pfield::add
                                (r2ps-sw-secant-slope x2 y2 x1 y1 p)
                                (r2ps-sw-line-sum-slope
                                 (r2ps-sw-secant-slope x2 y2 x1 y1 p) x2 y2 x1 x3 y3 p)
                                p))))
           :in-theory (e/d (r2ps-sw-line-sum-slope r2ps-sw-line-sum)
                           (pfield::sub
                            pfield::mul-of-add-arg1
                            pfield::mul-of-add-arg2
                            pfield::mul-of-sub-arg1
                            pfield::mul-of-sub-arg2)))))
