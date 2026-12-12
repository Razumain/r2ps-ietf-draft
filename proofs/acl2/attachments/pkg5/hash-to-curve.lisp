(in-package "ACL2")

(include-book "swu-curves")
(include-book "hash-to-field")

; RFC 9380 Sections 3, 7 and 8.3–8.4. For these two suites both h and
; h_eff are one, and scalar multiplication by one preserves the point.
(defund p384-clear-cofactor (point)
  (declare (xargs :guard (p384-curve-member-p point)))
  (p384-point-mul *p384-h* point))

(defthm p384-clear-cofactor-identity
  (equal (p384-clear-cofactor point) point)
  :hints (("Goal" :in-theory (enable p384-clear-cofactor p384-point-mul
                                     ecurve::curve-scalar-*))))

(defund p521-clear-cofactor (point)
  (declare (xargs :guard (p521-curve-member-p point)))
  (p521-point-mul *p521-h* point))

(defthm p521-clear-cofactor-identity
  (equal (p521-clear-cofactor point) point)
  :hints (("Goal" :in-theory (enable p521-clear-cofactor p521-point-mul
                                     ecurve::curve-scalar-*))))

; Raw RFC mapping. Identity is a possible group result. Invalid
; input is reported separately as :INVALID.
(defund p384-hash-to-curve (msg dst)
  (declare (xargs :guard t
                  :guard-hints
                  (("Goal" :use (:instance r2ps-hash-to-field-in-range (suite :p384))
                    :in-theory (e/d (pfield::fep)
                                    (r2ps-h2c-inputp r2ps-hash-to-field))))))
  (if (r2ps-h2c-inputp :p384 msg dst)
      (let* ((pair (r2ps-hash-to-field :p384 msg dst))
             (q0 (p384-map-to-curve-simple-swu (car pair)))
             (q1 (p384-map-to-curve-simple-swu (cadr pair))))
        (p384-clear-cofactor (p384-point-add q0 q1)))
    :invalid))

(defund p521-hash-to-curve (msg dst)
  (declare (xargs :guard t
                  :guard-hints
                  (("Goal" :use (:instance r2ps-hash-to-field-in-range (suite :p521))
                    :in-theory (e/d (pfield::fep)
                                    (r2ps-h2c-inputp r2ps-hash-to-field))))))
  (if (r2ps-h2c-inputp :p521 msg dst)
      (let* ((pair (r2ps-hash-to-field :p521 msg dst))
             (q0 (p521-map-to-curve-simple-swu (car pair)))
             (q1 (p521-map-to-curve-simple-swu (cadr pair))))
        (p521-clear-cofactor (p521-point-add q0 q1)))
    :invalid))

(defthm p384-hash-to-curve-member
  (implies (r2ps-h2c-inputp :p384 msg dst)
           (p384-curve-member-p (p384-hash-to-curve msg dst)))
  :hints (("Goal" :in-theory (e/d (p384-hash-to-curve)
                                  (r2ps-h2c-inputp r2ps-hash-to-field)))))

(defthm p521-hash-to-curve-member
  (implies (r2ps-h2c-inputp :p521 msg dst)
           (p521-curve-member-p (p521-hash-to-curve msg dst)))
  :hints (("Goal" :in-theory (e/d (p521-hash-to-curve)
                                  (r2ps-h2c-inputp r2ps-hash-to-field)))))

(defthm p384-hash-to-curve-invalid-input
  (implies (not (r2ps-h2c-inputp :p384 msg dst))
           (equal (p384-hash-to-curve msg dst) :invalid))
  :hints (("Goal" :in-theory (e/d (p384-hash-to-curve)
                                  (r2ps-h2c-inputp r2ps-hash-to-field)))))

(defthm p521-hash-to-curve-invalid-input
  (implies (not (r2ps-h2c-inputp :p521 msg dst))
           (equal (p521-hash-to-curve msg dst) :invalid))
  :hints (("Goal" :in-theory (e/d (p521-hash-to-curve)
                                  (r2ps-h2c-inputp r2ps-hash-to-field)))))

; DE-PWD consumes finite points. Return (MV T POINT) on acceptance and
; (MV NIL NIL) on failure, including when the raw mapping is the identity.
(defund p384-de-pwd-finalize-point (point)
  (declare (xargs :guard t))
  (if (p384-valid-point-p point)
      (mv t point)
    (mv nil nil)))

(defund p521-de-pwd-finalize-point (point)
  (declare (xargs :guard t))
  (if (p521-valid-point-p point)
      (mv t point)
    (mv nil nil)))

(defthm p384-de-pwd-finalize-point-accepts-valid-iff
  (equal (mv-nth 0 (p384-de-pwd-finalize-point point))
         (p384-valid-point-p point))
  :hints (("Goal" :in-theory (enable p384-de-pwd-finalize-point))))

(defthm p521-de-pwd-finalize-point-accepts-valid-iff
  (equal (mv-nth 0 (p521-de-pwd-finalize-point point))
         (p521-valid-point-p point))
  :hints (("Goal" :in-theory (enable p521-de-pwd-finalize-point))))

(defund p384-de-pwd-hash-to-curve (msg dst)
  (declare (xargs :guard t))
  (p384-de-pwd-finalize-point (p384-hash-to-curve msg dst)))

(defund p521-de-pwd-hash-to-curve (msg dst)
  (declare (xargs :guard t))
  (p521-de-pwd-finalize-point (p521-hash-to-curve msg dst)))

(defthm p384-de-pwd-hash-to-curve-success-is-finite
  (mv-let (valid point) (p384-de-pwd-hash-to-curve msg dst)
    (implies valid
             (and (p384-valid-point-p point)
                  (consp point)
                  (equal point (p384-hash-to-curve msg dst)))))
  :hints (("Goal" :in-theory (enable p384-de-pwd-hash-to-curve
                                     p384-de-pwd-finalize-point
                                     p384-valid-point-p))))

(defthm p521-de-pwd-hash-to-curve-success-is-finite
  (mv-let (valid point) (p521-de-pwd-hash-to-curve msg dst)
    (implies valid
             (and (p521-valid-point-p point)
                  (consp point)
                  (equal point (p521-hash-to-curve msg dst)))))
  :hints (("Goal" :in-theory (enable p521-de-pwd-hash-to-curve
                                     p521-de-pwd-finalize-point
                                     p521-valid-point-p))))
