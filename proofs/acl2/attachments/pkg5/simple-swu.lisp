(in-package "ACL2")

(include-book "../pkg1/curves/nist-curve-parameters")
(include-book "kestrel/prime-fields/prime-fields" :dir :system)

(set-verify-guards-eagerness 0)

; RFC 9380, Sections 6.4 and 6.6.2, and Appendix F.2.1.2.
; These are the curves whose characteristic is 3 modulo 4.

(defund swu-square (x p)
  (declare (xargs :guard (and (integerp p) (pfield::fep x p))))
  (pfield::mul x x p))

(defund swu-cube (x p)
  (declare (xargs :guard (and (integerp p) (pfield::fep x p))))
  (pfield::mul x (swu-square x p) p))

(defund swu-curve-rhs (x p a b)
  (declare (xargs :guard (and (integerp p)
                              (pfield::fep x p)
                              (pfield::fep a p)
                              (pfield::fep b p))))
  (pfield::add (pfield::mul (pfield::add (swu-square x p) a p) x p)
               b p))

(defund swu-denominator-term (t0 p)
  (declare (xargs :guard (and (integerp p) (pfield::fep t0 p))))
  (pfield::add (swu-square t0 p) t0 p))

(defund swu-first-x (d p a b z)
  (declare (xargs :guard (and (dm::primep p)
                              (< 2 p)
                              (pfield::fep d p)
                              (pfield::fep a p)
                              (pfield::fep b p)
                              (pfield::fep z p)
                              (not (equal a 0))
                              (not (equal z 0)))))
  (if (equal d 0)
      (pfield::div b (pfield::mul z a p) p)
    ; -B/A * (1 + 1/d), using a single field division.
    (pfield::div (pfield::neg (pfield::mul b (pfield::add d 1 p) p) p)
                 (pfield::mul a d p)
                 p)))

(defund swu-root-candidate (x p)
  (declare (xargs :guard (and (integerp p)
                              (< 2 p)
                              (equal (mod p 4) 3)
                              (pfield::fep x p))))
  (pfield::pow x (/ (+ p 1) 4) p))

(defund swu-select-y-sign (u y p)
  (declare (xargs :guard (and (integerp p)
                              (pfield::fep u p)
                              (pfield::fep y p))))
  (if (equal (mod u 2) (mod y 2)) y (pfield::neg y p)))

(defund swu-map (u p a b z sqrt-minus-z)
  (declare (xargs :guard (and (dm::primep p)
                              (< 2 p)
                              (equal (mod p 4) 3)
                              (pfield::fep u p)
                              (pfield::fep a p)
                              (pfield::fep b p)
                              (pfield::fep z p)
                              (pfield::fep sqrt-minus-z p)
                              (not (equal a 0))
                              (not (equal z 0)))))
  (let* ((t0 (pfield::mul z (swu-square u p) p))
         (d (swu-denominator-term t0 p))
         (x1 (swu-first-x d p a b z))
         (gx1 (swu-curve-rhs x1 p a b))
         (r (swu-root-candidate gx1 p)))
    (if (equal (swu-square r p) gx1)
        (cons x1 (swu-select-y-sign u r p))
      (let* ((x2 (pfield::mul t0 x1 p))
             ; In the non-square branch, r^2 = -g(x1).
             ; sqrt(-Z) and t0*u turn r into a root of g(x2).
             (y2 (pfield::mul (pfield::mul t0 u p)
                              (pfield::mul sqrt-minus-z r p) p)))
        (cons x2 (swu-select-y-sign u y2 p))))))

; RFC 9380 Sections 8.3 and 8.4 specify Z = -12 and Z = -4.
(defconst *p384-swu-z* (- *p384-p* 12))
(defconst *p521-swu-z* (- *p521-p* 4))
(defconst *p384-swu-sqrt-minus-z* (pfield::pow 12 (/ (+ *p384-p* 1) 4) *p384-p*))
(defconst *p521-swu-sqrt-minus-z* 2)

(defund p384-map-to-curve-simple-swu (u)
  (declare (xargs :guard (pfield::fep u *p384-p*)))
  (swu-map u *p384-p* *p384-a* *p384-b* *p384-swu-z* *p384-swu-sqrt-minus-z*))

(defund p521-map-to-curve-simple-swu (u)
  (declare (xargs :guard (pfield::fep u *p521-p*)))
  (swu-map u *p521-p* *p521-a* *p521-b* *p521-swu-z* *p521-swu-sqrt-minus-z*))
