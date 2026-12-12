(in-package "ACL2")

(include-book "ecdsa-math")
(merge-io-pairs dm::primep
  (include-book "p384-group-prime")
  (include-book "p521-group-prime"))

(local (include-book "kestrel/arithmetic-light/mod" :dir :system))
(local (include-book "kestrel/arithmetic-light/times" :dir :system))

(defthm r2ps-ec-order-prime
  (dm::primep (r2ps-ec-order curve))
  :hints (("Goal" :cases ((eq curve :p384)))))

(local
 (defthmd r2ps-mod-mult-inverse
   (implies (and (integerp p)
                 (< 1 p)
                 (dm::primep p)
                 (integerp x)
                 (pfield::fep a p)
                 (not (equal a 0)))
            (equal (mod (* a (mod (* (pfield::inv a p) x) p)) p)
                   (mod x p)))
   :hints (("Goal"
            :use (:instance pfield::mul-of-mul-of-inv
                            (pfield::a a) (pfield::x (mod x p)) (pfield::p p))
            :in-theory (e/d (pfield::mul pfield::fep)
                            (pfield::mul-of-mul-of-inv))))))

(local
 (defthmd r2ps-mod-inverse-after-product
   (implies (and (integerp p)
                 (< 1 p)
                 (dm::primep p)
                 (integerp x)
                 (pfield::fep residue p)
                 (pfield::fep factor p)
                 (not (equal factor 0))
                 (equal (mod x p) (mod (* residue factor) p)))
            (equal (mod (* (pfield::inv factor p) x) p) residue))
   :hints (("Goal"
            :use ((:instance r2ps-mod-mult-inverse (a factor) (x residue))
                  (:instance mod-of-*-subst-arg2
                             (x (pfield::inv factor p))
                             (x1 x)
                             (free (* residue factor))))
            :in-theory (enable pfield::fep)))))

(local
 (defthmd r2ps-mod-inverse-signing-nonce
   (implies (and (integerp p)
                 (< 1 p)
                 (dm::primep p)
                 (integerp x)
                 (pfield::fep nonce p)
                 (not (equal nonce 0))
                 (pfield::fep s p)
                 (not (equal s 0))
                 (equal s (mod (* (pfield::inv nonce p) x) p)))
            (equal (mod (* (pfield::inv s p) x) p) nonce))
   :hints (("Goal"
            :use ((:instance r2ps-mod-mult-inverse (a nonce))
                  (:instance r2ps-mod-inverse-after-product
                             (factor s) (residue nonce)))
            :in-theory (enable pfield::fep)))))

(local
 (defthmd r2ps-mod-of-add-of-product-of-residue
   (implies (and (integerp x)
                 (integerp y)
                 (integerp factor)
                 (posp p))
            (equal (mod (+ x (* factor (mod y p))) p)
                   (mod (+ x (* factor y)) p)))
   :hints (("Goal"
            :use ((:instance mod-of-+-of-mod-arg2
                             (x1 x) (x2 (* factor (mod y p))) (y p))
                  (:instance mod-of-+-of-mod-arg2
                             (x1 x) (x2 (* factor y)) (y p)))
            :in-theory (disable mod-of-+-of-mod-arg2)))))

(local
 (defthmd r2ps-ecdsa-linear-term-normalization
   (implies (and (integerp digest)
                 (integerp r)
                 (integerp private-key)
                 (integerp inverse)
                 (posp order))
            (equal (mod (+ (mod (* digest inverse) order)
                           (* (mod (* r inverse) order) private-key))
                        order)
                   (mod (* inverse (+ digest (* r private-key))) order)))
   :hints (("Goal" :in-theory (enable r2ps-mod-of-add-of-product-of-residue)))))

; This proves the ECDSA scalar identity under the prime subgroup order.
; It uses no elliptic-curve group operation.
(defthmd r2ps-ecdsa-signing-scalar-equation
  (implies (and (integerp order)
                (< 1 order)
                (dm::primep order)
                (integerp digest)
                (integerp r)
                (integerp private-key)
                (pfield::fep nonce order)
                (not (equal nonce 0))
                (pfield::fep s order)
                (not (equal s 0))
                (equal s (mod (* (pfield::inv nonce order)
                                 (+ digest (* r private-key)))
                              order)))
           (equal (mod (+ (mod (* digest (pfield::inv s order)) order)
                          (* (mod (* r (pfield::inv s order)) order)
                             private-key))
                       order)
                  nonce))
  :hints (("Goal"
           :use ((:instance r2ps-ecdsa-linear-term-normalization
                            (inverse (pfield::inv s order)))
                 (:instance r2ps-mod-inverse-signing-nonce
                            (p order) (x (+ digest (* r private-key)))))
           :in-theory (enable r2ps-mod-of-add-of-product-of-residue))))
