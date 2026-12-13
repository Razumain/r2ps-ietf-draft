;; JSON numbers denote exact finite decimals. A reduced denominator
;; can only contain factors 2 and 5. Produce a decimal scale witness.
(in-package "ACL2")

(defun r2ps-decimal-places (d)
  (declare (xargs :guard (posp d) :measure (nfix d)))
  (cond ((or (not (posp d)) (<= d 1)) 0)
        ((integerp (* 1/2 d)) (+ 1 (r2ps-decimal-places (* 1/2 d))))
        ((integerp (* 1/5 d)) (+ 1 (r2ps-decimal-places (* 1/5 d))))
        (t 0)))

(defund r2ps-decimal-scale (x)
  (declare (xargs :guard (rationalp x)))
  (expt 10 (r2ps-decimal-places (denominator x))))

(defund r2ps-json-numberp (x)
  (declare (xargs :guard t))
  (and (rationalp x) (integerp (* x (r2ps-decimal-scale x)))))

(defthm r2ps-json-number-has-decimal-witness
  (implies (r2ps-json-numberp x)
           (and (rationalp x)
                (natp (r2ps-decimal-places (denominator x)))
                (integerp (* x (expt 10 (r2ps-decimal-places (denominator x)))))))
  :hints (("Goal" :in-theory (enable r2ps-json-numberp r2ps-decimal-scale)))
  :rule-classes nil)

(defthm r2ps-json-integer-accepted
  (implies (integerp x) (r2ps-json-numberp x))
  :hints (("Goal" :in-theory (enable r2ps-json-numberp r2ps-decimal-scale))))
