(in-package "ACL2")

(include-book "simple-swu")
(local (include-book "kestrel/prime-fields/prime-fields-rules" :dir :system))
(local (include-book "arithmetic-3/top" :dir :system))

(local
 (defthmd swu-square-of-pow
   (implies (and (posp p)
                 (< 1 p)
                 (pfield::fep x p)
                 (natp n))
            (equal (swu-square (pfield::pow x n p) p)
                   (pfield::pow x (* 2 n) p)))
   :hints (("Goal" :use (:instance pfield::pow-of-+ (pfield::a x) (pfield::b n) (pfield::c n) (pfield::p p))
            :in-theory (e/d (swu-square) (pfield::pow-of-+))))))

(local
 (defthm swu-two-plus-minus1
   (implies (integerp p)
            (equal (+ 2 (pfield::minus1 p)) (+ 1 p)))
   :hints (("Goal" :in-theory (enable pfield::minus1)))))

(local
 (defthmd swu-pow-at-p-plus-one
   (implies (and (dm::primep p)
                 (posp p)
                 (< 2 p)
                 (pfield::fep x p))
            (equal (pfield::pow x (+ 1 p) p)
                   (swu-square x p)))
   :hints (("Goal" :cases ((equal x 0))
            :use ((:instance pfield::pow-of-+ (pfield::a x) (pfield::b (pfield::minus1 p)) (pfield::c 2) (pfield::p p))
                  (:instance pfield::pow-of-+ (pfield::a x) (pfield::b 1) (pfield::c 1) (pfield::p p)))
            :in-theory (e/d (swu-square)
                            (pfield::pow-of-+))))))

(local
 (defthmd swu-fourth-power-of-root-candidate
   (implies (and (dm::primep p)
                 (posp p)
                 (< 2 p)
                 (pfield::fep x p)
                 (posp (/ (+ p 1) 4)))
            (equal (swu-square (swu-square (swu-root-candidate x p) p) p)
                   (swu-square x p)))
   :hints (("Goal" :in-theory (enable swu-root-candidate swu-square-of-pow
                                      swu-pow-at-p-plus-one)))))

(local
 (defthmd swu-product-of-difference-and-sum
   (implies (posp p)
            (equal (pfield::mul (pfield::sub x y p) (pfield::add x y p) p)
                   (pfield::sub (swu-square x p) (swu-square y p) p)))
   :hints (("Goal" :in-theory (enable swu-square)))))

(local
 (defthmd swu-equal-squares-imply-equal-up-to-sign
   (implies (and (dm::primep p)
                 (posp p)
                 (pfield::fep x p)
                 (pfield::fep y p)
                 (equal (swu-square x p) (swu-square y p)))
            (or (equal x y) (equal x (pfield::neg y p))))
   :hints (("Goal" :use swu-product-of-difference-and-sum
            :in-theory (e/d (pfield::equal-of-0-and-add)
                            (pfield::sub
                             pfield::mul-of-add-arg1
                             pfield::mul-of-sub-arg1
                             pfield::mul-of-sub-arg2
                             pfield::equal-of-neg
                             pfield::mul-of-add-arg2))))))

(defthm fep-of-swu-square
  (implies (posp p)
           (pfield::fep (swu-square x p) p))
  :hints (("Goal" :in-theory (enable swu-square))))

(defthm fep-of-swu-root-candidate
  (implies (and (posp p) (< 1 p))
           (pfield::fep (swu-root-candidate x p) p))
  :hints (("Goal" :in-theory (enable swu-root-candidate))))

; When the usual p = 3 (mod 4) candidate is not a square root of x,
; it is a square root of -x.
(defthmd swu-root-candidate-square-when-not-root
  (implies (and (dm::primep p)
                (posp p)
                (< 2 p)
                (pfield::fep x p)
                (posp (/ (+ p 1) 4))
                (not (equal (swu-square (swu-root-candidate x p) p) x)))
           (equal (swu-square (swu-root-candidate x p) p) (pfield::neg x p)))
  :hints (("Goal" :use (swu-fourth-power-of-root-candidate
                       (:instance swu-equal-squares-imply-equal-up-to-sign
                        (x (swu-square (swu-root-candidate x p) p))
                        (y x))))))

(defthm swu-square-of-select-y-sign
  (implies (and (posp p) (pfield::fep y p))
           (equal (swu-square (swu-select-y-sign u y p) p)
                  (swu-square y p)))
  :hints (("Goal" :in-theory (enable swu-select-y-sign swu-square))))
