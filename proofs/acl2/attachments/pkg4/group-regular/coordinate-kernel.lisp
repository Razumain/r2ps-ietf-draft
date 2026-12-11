(in-package "ACL2")

(include-book "line-intersection")
(local (include-book "kestrel/prime-fields/prime-fields-rules" :dir :system))

; Reflect the third intersection with a line anchored at (x1,y1).
(defund r2ps-sw-line-sum (slope x1 y1 x2 p)
  (let ((x3 (r2ps-sw-third-x slope x1 x2 p)))
    (cons x3 (pfield::neg (r2ps-sw-line-value slope x1 y1 x3 p) p))))

; Both inner lines are anchored at the middle point (x2,y2).
(defund r2ps-sw-compose-line-sum (inner-slope outer-slope x2 y2 x1 x3 p)
  (let ((middle (r2ps-sw-line-sum inner-slope x2 y2 x1 p)))
    (r2ps-sw-line-sum outer-slope (car middle) (cdr middle) x3 p)))

(local
 (defthmd r2ps-sw-line-sum-x-normalized
   (implies (and (posp p)
                 (pfield::fep x1 p) (pfield::fep x2 p)
                 (pfield::fep alpha p) (pfield::fep gamma p)
                 (pfield::fep m p))
            (let* ((x3 (pfield::add x1 (pfield::mul m (pfield::sub gamma alpha p) p) p))
                   (beta (pfield::sub m alpha p))
                   (middle-x (r2ps-sw-third-x alpha x2 x1 p)))
              (equal (r2ps-sw-third-x beta middle-x x3 p)
                     (pfield::add x2
                                  (pfield::mul m (pfield::sub m (pfield::add alpha gamma p) p) p)
                                  p))))
   :hints (("Goal" :in-theory (enable r2ps-sw-third-x pfield::sub)))))

(local
 (defthmd r2ps-sw-other-line-sum-x-normalized
   (implies (and (posp p)
                 (pfield::fep x1 p) (pfield::fep x2 p)
                 (pfield::fep alpha p) (pfield::fep gamma p)
                 (pfield::fep m p))
            (let* ((x3 (pfield::add x1 (pfield::mul m (pfield::sub gamma alpha p) p) p))
                   (tau (pfield::sub m gamma p))
                   (middle-x (r2ps-sw-third-x gamma x2 x3 p)))
              (equal (r2ps-sw-third-x tau middle-x x1 p)
                     (pfield::add x2
                                  (pfield::mul m (pfield::sub m (pfield::add alpha gamma p) p) p)
                                  p))))
   :hints (("Goal" :in-theory (enable r2ps-sw-third-x pfield::sub)))))

(local
 (defthm r2ps-sw-add-double-minus-one
   (implies (and (posp p) (pfield::fep x p) (pfield::fep tail p))
            (equal (pfield::add (pfield::mul 2 x p)
                                (pfield::add (pfield::neg x p) tail p)
                                p)
                   (pfield::add x tail p)))
   :hints (("Goal" :in-theory (e/d (pfield::mul-of-2)
                                   (pfield::add-of-add-same))))))

(local
 (defthmd r2ps-sw-line-sum-y-normalized
   (implies (and (posp p)
                 (pfield::fep x1 p) (pfield::fep x2 p)
                 (pfield::fep y2 p)
                 (pfield::fep alpha p) (pfield::fep gamma p)
                 (pfield::fep m p))
            (let* ((x3 (pfield::add x1 (pfield::mul m (pfield::sub gamma alpha p) p) p))
                   (beta (pfield::sub m alpha p))
                   (tau (pfield::sub m gamma p))
                   (middle1 (r2ps-sw-line-sum alpha x2 y2 x1 p))
                   (middle2 (r2ps-sw-line-sum gamma x2 y2 x3 p))
                   (x (pfield::add x2
                                   (pfield::mul m (pfield::sub m (pfield::add alpha gamma p) p) p)
                                   p)))
              (equal (r2ps-sw-line-value beta (car middle1) (cdr middle1) x p)
                     (r2ps-sw-line-value tau (car middle2) (cdr middle2) x p))))
   :hints (("Goal" :in-theory (enable r2ps-sw-line-sum r2ps-sw-line-value
                                      r2ps-sw-third-x pfield::sub)))))

(local
 (defthmd r2ps-sw-compose-line-sums-same-normalized
   (implies (and (posp p)
                 (pfield::fep x1 p) (pfield::fep x2 p)
                 (pfield::fep y2 p)
                 (pfield::fep alpha p) (pfield::fep gamma p)
                 (pfield::fep m p))
            (let ((x3 (pfield::add x1 (pfield::mul m (pfield::sub gamma alpha p) p) p)))
              (equal (r2ps-sw-compose-line-sum alpha (pfield::sub m alpha p) x2 y2 x1 x3 p)
                     (r2ps-sw-compose-line-sum gamma (pfield::sub m gamma p) x2 y2 x3 x1 p))))
   :hints (("Goal" :use (r2ps-sw-line-sum-x-normalized
                        r2ps-sw-other-line-sum-x-normalized
                        r2ps-sw-line-sum-y-normalized)
            :in-theory (e/d (r2ps-sw-compose-line-sum
                             r2ps-sw-line-sum)
                            (pfield::sub
                             pfield::mul-of-sub-arg1
                             pfield::mul-of-sub-arg2
                             pfield::mul-of-add-arg1
                             pfield::mul-of-add-arg2))))))

(local
 (defthmd r2ps-sw-subtract-first-addend
   (implies (and (posp p) (pfield::fep x p) (pfield::fep y p))
            (equal (pfield::sub (pfield::add x y p) x p) y))
   :hints (("Goal" :in-theory (enable pfield::sub)))))

(defthmd r2ps-sw-compose-line-sums-same
  (implies (and (posp p)
                (pfield::fep x1 p) (pfield::fep x2 p) (pfield::fep x3 p)
                (pfield::fep y2 p) (pfield::fep m p)
                (pfield::fep alpha p) (pfield::fep beta p)
                (pfield::fep gamma p) (pfield::fep tau p)
                (equal (pfield::add alpha beta p) m)
                (equal (pfield::add gamma tau p) m)
                (equal (pfield::mul m (pfield::sub gamma alpha p) p)
                       (pfield::sub x3 x1 p)))
           (equal (r2ps-sw-compose-line-sum alpha beta x2 y2 x1 x3 p)
                  (r2ps-sw-compose-line-sum gamma tau x2 y2 x3 x1 p)))
  :hints (("Goal" :use (r2ps-sw-compose-line-sums-same-normalized
                       (:instance r2ps-sw-subtract-first-addend (x alpha) (y beta))
                       (:instance r2ps-sw-subtract-first-addend (x gamma) (y tau))
                       (:instance pfield::sub-same-2
                                  (pfield::x x3) (pfield::y x1) (pfield::p p)))
           :in-theory (e/d (r2ps-sw-subtract-first-addend)
                           (pfield::sub pfield::mul-of-sub-arg1
                               pfield::mul-of-sub-arg2)))))
