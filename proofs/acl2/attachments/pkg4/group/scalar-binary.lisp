;; Definitional scalar identities for the actual double-and-add operation.

(in-package "ACL2")

(include-book "../ec/ec-key")

(local (include-book "kestrel/arithmetic-light/even-and-odd" :dir :system))
(local (include-book "kestrel/arithmetic-light/times" :dir :system))

(defthm r2ps-sw-scalar-zero
  (equal (ecurve::curve-scalar-* 0 point p a b) :infinity)
  :hints (("Goal" :in-theory (enable ecurve::curve-scalar-*))))

(defthm r2ps-sw-scalar-one
  (equal (ecurve::curve-scalar-* 1 point p a b) point)
  :hints (("Goal" :in-theory (enable ecurve::curve-scalar-*))))

(defthm r2ps-sw-scalar-two
  (equal (ecurve::curve-scalar-* 2 point p a b)
         (ecurve::curve-group-+ point point p a b))
  :hints (("Goal" :in-theory (enable ecurve::curve-scalar-*))))

(defthm r2ps-sw-scalar-of-double
  (implies (natp n)
           (equal (ecurve::curve-scalar-* (* 2 n) point p a b)
                  (let ((half (ecurve::curve-scalar-* n point p a b)))
                    (ecurve::curve-group-+ half half p a b))))
  :hints (("Goal"
           :expand ((ecurve::curve-scalar-* (* 2 n) point p a b))
           :cases ((zp n)))))

(defthm r2ps-ec-mul-of-double-scalar
  (implies (and (r2ps-ec-curve-p curve) (natp n))
           (equal (r2ps-ec-mul (* 2 n) point curve)
                  (r2ps-ec-mul 2 (r2ps-ec-mul n point curve) curve)))
  :hints (("Goal" :in-theory (enable p384-point-mul p521-point-mul))))
