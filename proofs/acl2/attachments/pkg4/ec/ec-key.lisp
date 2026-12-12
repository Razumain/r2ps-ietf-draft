(in-package "ACL2")

(include-book "../../pkg1/curves/nist-curves")
(include-book "kestrel/bv-lists/unpackbv" :dir :system)

; The curve selector is shared by the SHA-2 JOSE signature profiles and ECDH.
(defun r2ps-ec-curve-p (curve)
  (declare (xargs :guard t))
  (or (eq curve :p384) (eq curve :p521)))

(defun r2ps-ec-order (curve)
  (declare (xargs :guard (r2ps-ec-curve-p curve)))
  (if (eq curve :p384) *p384-n* *p521-n*))

(defun r2ps-ec-order-bits (curve)
  (declare (xargs :guard (r2ps-ec-curve-p curve)))
  (if (eq curve :p384) 384 521))

(defun r2ps-ec-coordinate-bytes (curve)
  (declare (xargs :guard (r2ps-ec-curve-p curve)))
  (if (eq curve :p384) *p384-coordinate-bytes* *p521-coordinate-bytes*))

(defun r2ps-ec-generator (curve)
  (declare (xargs :guard (r2ps-ec-curve-p curve)))
  (if (eq curve :p384) *p384-g* *p521-g*))

(defun r2ps-ec-member-p (point curve)
  (declare (xargs :guard (r2ps-ec-curve-p curve)))
  (if (eq curve :p384)
      (p384-curve-member-p point)
    (p521-curve-member-p point)))

(defun r2ps-ec-finite-p (point curve)
  (declare (xargs :guard (r2ps-ec-curve-p curve)))
  (if (eq curve :p384)
      (p384-valid-point-p point)
    (p521-valid-point-p point)))

(defthm r2ps-ec-generator-member
  (r2ps-ec-member-p (r2ps-ec-generator curve) curve)
  :hints (("Goal" :use (p384-generator-valid p521-generator-valid))))

(defthm r2ps-ec-finite-is-member
  (implies (r2ps-ec-finite-p point curve)
           (r2ps-ec-member-p point curve)))

(defthm r2ps-ec-coordinates-fit
  (implies (r2ps-ec-finite-p point curve)
           (and (consp point)
                (unsigned-byte-p (* 8 (r2ps-ec-coordinate-bytes curve))
                                 (car point))
                (unsigned-byte-p (* 8 (r2ps-ec-coordinate-bytes curve))
                                 (cdr point)))))

(defthm r2ps-ec-coordinates-integer
  (implies (r2ps-ec-finite-p point curve)
           (and (integerp (car point)) (integerp (cdr point))))
  :rule-classes (:rewrite :forward-chaining)
  :hints (("Goal"
           :use r2ps-ec-coordinates-fit
           :in-theory (e/d (unsigned-byte-p)
                           (r2ps-ec-coordinates-fit r2ps-ec-finite-p
                            r2ps-ec-coordinate-bytes)))))

(defun r2ps-ec-mul (scalar point curve)
  (declare (xargs :guard (and (r2ps-ec-curve-p curve)
                              (natp scalar)
                              (r2ps-ec-member-p point curve))))
  (if (eq curve :p384)
      (p384-point-mul scalar point)
    (p521-point-mul scalar point)))

(defthm r2ps-ec-member-of-mul
  (implies (and (natp scalar) (r2ps-ec-member-p point curve))
           (r2ps-ec-member-p (r2ps-ec-mul scalar point curve) curve)))

(defun r2ps-ec-add (left right curve)
  (declare (xargs :guard (and (r2ps-ec-curve-p curve)
                              (r2ps-ec-member-p left curve)
                              (r2ps-ec-member-p right curve))))
  (if (eq curve :p384)
      (p384-point-add left right)
    (p521-point-add left right)))

(defthm r2ps-ec-member-of-add
  (implies (and (r2ps-ec-member-p left curve)
                (r2ps-ec-member-p right curve))
           (r2ps-ec-member-p (r2ps-ec-add left right curve) curve)))

(defun r2ps-ec-private-scalar-p (scalar curve)
  (declare (xargs :guard (r2ps-ec-curve-p curve)))
  (and (posp scalar) (< scalar (r2ps-ec-order curve))))

(defund r2ps-ec-public-key (scalar curve)
  (declare (xargs :guard t))
  (and (r2ps-ec-curve-p curve)
       (r2ps-ec-private-scalar-p scalar curve)
       (r2ps-ec-mul scalar (r2ps-ec-generator curve) curve)))
