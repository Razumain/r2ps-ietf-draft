(in-package "ACL2")

(include-book "swu-map-correctness")
(include-book "../pkg1/curves/nist-curves")
(local (include-book "kestrel/prime-fields/prime-fields-rules" :dir :system))
(local (include-book "arithmetic-3/top" :dir :system))

(verify-guards swu-square)
(verify-guards swu-cube)
(verify-guards swu-curve-rhs)
(verify-guards swu-denominator-term)
(verify-guards swu-first-x)
(verify-guards swu-root-candidate)
(verify-guards swu-select-y-sign)
(verify-guards swu-map)
(verify-guards p384-map-to-curve-simple-swu)
(verify-guards p521-map-to-curve-simple-swu)

(local
 (defthmd swu-curve-membership-of-affine
   (implies (and (posp p)
                 (< 2 p)
                 (pfield::fep x p)
                 (pfield::fep y p)
                 (pfield::fep a p)
                 (pfield::fep b p))
            (equal (nist-curve-member-p (cons x y) p a b)
                   (equal (swu-square y p) (swu-curve-rhs x p a b))))
   :hints (("Goal" :in-theory (enable nist-curve-member-p
                                      ecurve::pointp
                                      ecurve::point-in-pxp-p
                                      ecurve::point-on-weierstrass-elliptic-curve-p
                                      swu-square swu-curve-rhs)))))

(local
 (defthmd swu-curve-membership-of-result
   (implies (and (posp p)
                 (< 2 p)
                 (pfield::fep a p)
                 (pfield::fep b p))
            (equal (nist-curve-member-p (swu-map u p a b z sqrt-minus-z) p a b)
                   (let ((point (swu-map u p a b z sqrt-minus-z)))
                     (equal (swu-square (cdr point) p)
                            (swu-curve-rhs (car point) p a b)))))
   :hints (("Goal"
            :use (:instance swu-curve-membership-of-affine
                  (x (car (swu-map u p a b z sqrt-minus-z)))
                  (y (cdr (swu-map u p a b z sqrt-minus-z))))))))

; These constant obligations are the square roots used by the executable
; algorithm. The curve parameters and field primality come from package 1.
(local
 (defthm p384-swu-exceptional-rhs-is-square
   (let ((g (swu-curve-rhs (swu-first-x 0 *p384-p* *p384-a* *p384-b* *p384-swu-z*)
                           *p384-p* *p384-a* *p384-b*)))
     (equal (swu-square (swu-root-candidate g *p384-p*) *p384-p*) g))
   :hints (("Goal" :in-theory (e/d (swu-first-x)
                                   ((:e swu-first-x)))))))

(local
 (defthm p521-swu-exceptional-rhs-is-square
   (let ((g (swu-curve-rhs (swu-first-x 0 *p521-p* *p521-a* *p521-b* *p521-swu-z*)
                           *p521-p* *p521-a* *p521-b*)))
     (equal (swu-square (swu-root-candidate g *p521-p*) *p521-p*) g))
   :hints (("Goal" :in-theory (e/d (swu-first-x)
                                   ((:e swu-first-x)))))))

(defthm p384-map-to-curve-simple-swu-valid
  (p384-valid-point-p (p384-map-to-curve-simple-swu u))
  :hints (("Goal" :in-theory (e/d (p384-valid-point-p p384-curve-member-p
                                    p384-map-to-curve-simple-swu
                                    swu-curve-membership-of-result
                                    swu-map-satisfies-curve-equation)
                                 ((:e swu-first-x))))))

(defthm p521-map-to-curve-simple-swu-valid
  (p521-valid-point-p (p521-map-to-curve-simple-swu u))
  :hints (("Goal" :in-theory (e/d (p521-valid-point-p p521-curve-member-p
                                    p521-map-to-curve-simple-swu
                                    swu-curve-membership-of-result
                                    swu-map-satisfies-curve-equation)
                                 ((:e swu-first-x))))))
