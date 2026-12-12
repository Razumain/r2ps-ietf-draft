; If the curve polynomial vanishes at x, its derivative cannot also vanish
; on a nonsingular short-Weierstrass curve. This covers the vertical tangent.
(in-package "ACL2")
(include-book "line-intersection")
(local (include-book "kestrel/prime-fields/prime-fields-rules" :dir :system))

(defund r2ps-sw-discriminant-factor (a b p)
  (pfield::add (pfield::mul 4 (pfield::mul a (pfield::mul a a p) p) p)
               (pfield::mul 27 (pfield::mul b b p) p)
               p))

(local
 (defthmd r2ps-sw-bezout-permute
   (equal (pfield::add x (pfield::add y z p) p)
          (pfield::add y (pfield::add x z p) p))))

; Collect the coefficients of a^2*x^2 after expanding the identity.
(local
 (defthm r2ps-sw-bezout-cancel-coefficients
   (implies (and (posp p) (pfield::fep v p))
            (equal (pfield::add
                    (pfield::mul 6 v p)
                    (pfield::add (pfield::neg (pfield::mul 18 v p) p)
                                 (pfield::mul 12 v p) p)
                    p)
                   0))
   :hints (("Goal" :use ((:instance r2ps-sw-bezout-permute
                            (x (pfield::mul 6 v p))
                            (y (pfield::neg (pfield::mul 18 v p) p))
                            (z (pfield::mul 12 v p))))
           :in-theory (disable pfield::add-commutative pfield::add-commutative-2)))))

; For f=x^3+a*x+b and f'=3*x^2+a, the following Bezout identity holds:
; 4*a^3+27*b^2 = 4*a^2*f' + 3*(3*b-2*a*x)*(3*f-x*f').
(local
 (defthmd r2ps-sw-discriminant-bezout
   (implies (and (posp p) (pfield::fep a p) (pfield::fep b p) (pfield::fep x p))
            (let* ((f (r2ps-sw-curve-rhs x p a b))
                   (df (pfield::add (pfield::mul 3 (pfield::mul x x p) p) a p)))
              (equal (r2ps-sw-discriminant-factor a b p)
                     (pfield::add
                      (pfield::mul (pfield::mul 4 (pfield::mul a a p) p) df p)
                      (pfield::mul 3
                       (pfield::mul (pfield::sub (pfield::mul 3 b p)
                                                (pfield::mul 2 (pfield::mul a x p) p) p)
                                    (pfield::sub (pfield::mul 3 f p)
                                                (pfield::mul x df p) p) p) p)
                      p))))
   :hints (("Goal" :in-theory (enable r2ps-sw-discriminant-factor
                                      r2ps-sw-curve-rhs pfield::sub)))))

(local
 (defthm r2ps-sw-bezout-add-zeros
   (equal (pfield::add 0 0 p) 0)
   :hints (("Goal" :in-theory (enable pfield::add)))))

(defthmd r2ps-sw-nonzero-derivative-at-root
  (implies (and (posp p) (pfield::fep a p) (pfield::fep b p) (pfield::fep x p)
                (not (equal (r2ps-sw-discriminant-factor a b p) 0))
                (equal (r2ps-sw-curve-rhs x p a b) 0))
           (not (equal (pfield::add (pfield::mul 3 (pfield::mul x x p) p) a p) 0)))
  :hints (("Goal" :use r2ps-sw-discriminant-bezout
           :in-theory (union-theories
                       (theory 'minimal-theory)
                       '(pfield::mul-of-0-arg1 pfield::mul-of-0-arg2
                         pfield::sub-same r2ps-sw-bezout-add-zeros
                         posp)))))

(defthm r2ps-p384-discriminant-nonzero
  (not (equal (r2ps-sw-discriminant-factor *p384-a* *p384-b* *p384-p*) 0)))

(defthm r2ps-p521-discriminant-nonzero
  (not (equal (r2ps-sw-discriminant-factor *p521-a* *p521-b* *p521-p*) 0)))
