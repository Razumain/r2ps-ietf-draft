(in-package "ACL2")

(include-book "nist-curve-parameters")
(include-book "p384-field-prime")
(merge-io-pairs dm::primep (include-book "p521-field-prime"))
(include-book "kestrel/crypto/ecurve/short-weierstrass" :dir :system)

; Kestrel stores affine points as dotted pairs (x . y) and uses :INFINITY
; for the identity. Public-key validation accepts only finite points.
(defund nist-curve-member-p (point p a b)
  (declare (xargs :guard (and (natp p)
                              (< 3 p)
                              (dm::primep p)
                              (pfield::fep a p)
                              (pfield::fep b p))))
  (and (ecurve::pointp point)
       (ecurve::point-in-pxp-p point p)
       (ecurve::point-on-weierstrass-elliptic-curve-p point p a b)))

(local
 (defthm point-on-curve-when-nist-curve-member-p
   (implies (nist-curve-member-p point p a b)
            (and (ecurve::pointp point)
                 (ecurve::point-in-pxp-p point p)
                 (ecurve::point-on-weierstrass-elliptic-curve-p point p a b)))
   :hints (("Goal" :in-theory (enable nist-curve-member-p)))))

(defconst *p384-curve*
  (ecurve::short-weierstrass *p384-p* *p384-a* *p384-b*))

(defund p384-curve-member-p (point)
  (declare (xargs :guard t))
  (nist-curve-member-p point *p384-p* *p384-a* *p384-b*))

(defund p384-valid-point-p (point)
  (declare (xargs :guard t))
  (and (consp point)
       (p384-curve-member-p point)))

(defthm p384-generator-valid
  (p384-valid-point-p *p384-g*))

(defthm p384-curve-member-when-valid
  (implies (p384-valid-point-p point)
           (p384-curve-member-p point))
  :hints (("Goal" :in-theory (enable p384-valid-point-p))))

(defthm p384-coordinates-fit
  (implies (p384-valid-point-p point)
           (and (consp point)
                (unsigned-byte-p 384 (car point))
                (unsigned-byte-p 384 (cdr point))))
  :hints (("Goal" :in-theory (enable p384-valid-point-p
                                     p384-curve-member-p
                                     nist-curve-member-p
                                     ecurve::pointp
                                     ecurve::point-in-pxp-p
                                     unsigned-byte-p))))

(defund p384-point-mul (scalar point)
  (declare (xargs :guard (and (natp scalar)
                              (p384-curve-member-p point))
                  :guard-hints (("Goal" :in-theory (enable p384-curve-member-p)))))
  (ecurve::curve-scalar-* scalar point *p384-p* *p384-a* *p384-b*))

(defund p384-point-add (left right)
  (declare (xargs :guard (and (p384-curve-member-p left)
                              (p384-curve-member-p right))
                  :guard-hints (("Goal" :in-theory (enable p384-curve-member-p)))))
  (ecurve::curve-group-+ left right *p384-p* *p384-a* *p384-b*))

(defthm p384-point-mul-closure
  (implies (and (natp scalar) (p384-curve-member-p point))
           (p384-curve-member-p (p384-point-mul scalar point)))
  :hints (("Goal" :in-theory (enable p384-point-mul
                                     p384-curve-member-p
                                     nist-curve-member-p))))

(defthm p384-point-add-closure
  (implies (and (p384-curve-member-p left) (p384-curve-member-p right))
           (p384-curve-member-p (p384-point-add left right)))
  :hints (("Goal" :in-theory (enable p384-point-add
                                     p384-curve-member-p
                                     nist-curve-member-p))))

(defconst *p521-curve*
  (ecurve::short-weierstrass *p521-p* *p521-a* *p521-b*))

(defund p521-curve-member-p (point)
  (declare (xargs :guard t))
  (nist-curve-member-p point *p521-p* *p521-a* *p521-b*))

(defund p521-valid-point-p (point)
  (declare (xargs :guard t))
  (and (consp point)
       (p521-curve-member-p point)))

(defthm p521-generator-valid
  (p521-valid-point-p *p521-g*))

(defthm p521-curve-member-when-valid
  (implies (p521-valid-point-p point)
           (p521-curve-member-p point))
  :hints (("Goal" :in-theory (enable p521-valid-point-p))))

(defthm p521-coordinates-fit
  (implies (p521-valid-point-p point)
           (and (consp point)
                (unsigned-byte-p 528 (car point))
                (unsigned-byte-p 528 (cdr point))))
  :hints (("Goal" :in-theory (enable p521-valid-point-p
                                     p521-curve-member-p
                                     nist-curve-member-p
                                     ecurve::pointp
                                     ecurve::point-in-pxp-p
                                     unsigned-byte-p))))

(defund p521-point-mul (scalar point)
  (declare (xargs :guard (and (natp scalar)
                              (p521-curve-member-p point))
                  :guard-hints (("Goal" :in-theory (enable p521-curve-member-p)))))
  (ecurve::curve-scalar-* scalar point *p521-p* *p521-a* *p521-b*))

(defund p521-point-add (left right)
  (declare (xargs :guard (and (p521-curve-member-p left)
                              (p521-curve-member-p right))
                  :guard-hints (("Goal" :in-theory (enable p521-curve-member-p)))))
  (ecurve::curve-group-+ left right *p521-p* *p521-a* *p521-b*))

(defthm p521-point-mul-closure
  (implies (and (natp scalar) (p521-curve-member-p point))
           (p521-curve-member-p (p521-point-mul scalar point)))
  :hints (("Goal" :in-theory (enable p521-point-mul
                                     p521-curve-member-p
                                     nist-curve-member-p))))

(defthm p521-point-add-closure
  (implies (and (p521-curve-member-p left) (p521-curve-member-p right))
           (p521-curve-member-p (p521-point-add left right)))
  :hints (("Goal" :in-theory (enable p521-point-add
                                     p521-curve-member-p
                                     nist-curve-member-p))))
