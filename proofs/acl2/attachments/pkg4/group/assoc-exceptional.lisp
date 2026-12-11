(in-package "ACL2")

(include-book "outer-vertical")

(local (include-book "kestrel/prime-fields/prime-fields-rules" :dir :system))

(defthmd r2ps-sw-associative-with-infinity-input
  (implies (or (eq first :infinity)
               (eq second :infinity)
               (eq third :infinity))
           (equal (ecurve::curve-group-+
                   (ecurve::curve-group-+ first second p a b) third p a b)
                  (ecurve::curve-group-+
                   first (ecurve::curve-group-+ second third p a b) p a b))))

(defthmd r2ps-sw-associative-when-left-inner-vertical
  (implies (and (dm::primep p)
                (< 3 p)
                (natp a)
                (natp b)
                (nist-curve-member-p first p a b)
                (nist-curve-member-p second p a b)
                (nist-curve-member-p third p a b)
                (equal (ecurve::curve-group-+ first second p a b) :infinity)
                (equal (ecurve::curve-group-+
                        (ecurve::curve-group-+ third second p a b)
                        (ecurve::curve-negate second p) p a b)
                       third))
           (equal (ecurve::curve-group-+
                   (ecurve::curve-group-+ first second p a b) third p a b)
                  (ecurve::curve-group-+
                   first (ecurve::curve-group-+ second third p a b) p a b)))
  :hints (("Goal"
           :use ((:instance r2ps-sw-add-infinity-iff-left-negate
                            (left first) (right second))
                 (:instance r2ps-sw-add-commutative
                            (left second) (right third))
                 (:instance r2ps-sw-add-commutative
                            (left first)
                            (right (ecurve::curve-group-+ second third p a b)))))))

(defthmd r2ps-sw-associative-when-right-inner-vertical
  (implies (and (dm::primep p)
                (< 3 p)
                (natp a)
                (natp b)
                (nist-curve-member-p first p a b)
                (nist-curve-member-p second p a b)
                (nist-curve-member-p third p a b)
                (equal (ecurve::curve-group-+ second third p a b) :infinity)
                (equal (ecurve::curve-group-+
                        (ecurve::curve-group-+ first second p a b)
                        (ecurve::curve-negate second p) p a b)
                       first))
           (equal (ecurve::curve-group-+
                   (ecurve::curve-group-+ first second p a b) third p a b)
                  (ecurve::curve-group-+
                   first (ecurve::curve-group-+ second third p a b) p a b)))
  :hints (("Goal"
           :use ((:instance r2ps-sw-add-infinity-iff-negate
                            (left second) (right third))))))

(local
 (defthmd r2ps-sw-equal-x-identical-or-opposite
   (implies (and (dm::primep p)
                 (< 3 p)
                 (nist-curve-member-p left p a b)
                 (nist-curve-member-p right p a b)
                 (consp left)
                 (consp right)
                 (equal (car left) (car right)))
            (or (equal left right)
                (equal right (ecurve::curve-negate left p))))
   :hints (("Goal"
            :use r2ps-sw-equal-x-cases
            :in-theory (enable ecurve::curve-negate
                               nist-curve-member-p
                               ecurve::pointp
                               ecurve::point-in-pxp-p
                               pfield::fep)))))

(defthmd r2ps-sw-associative-when-equal-endpoint-x
  (implies (and (dm::primep p)
                (< 3 p)
                (natp a)
                (natp b)
                (nist-curve-member-p first p a b)
                (nist-curve-member-p second p a b)
                (nist-curve-member-p third p a b)
                (consp first)
                (consp third)
                (equal (car first) (car third))
                (equal (ecurve::curve-group-+
                        (ecurve::curve-group-+ second first p a b)
                        (ecurve::curve-negate first p) p a b)
                       second)
                (equal (ecurve::curve-group-+
                        (ecurve::curve-group-+ second third p a b)
                        (ecurve::curve-negate third p) p a b)
                       second))
           (equal (ecurve::curve-group-+
                   (ecurve::curve-group-+ first second p a b) third p a b)
                  (ecurve::curve-group-+
                   first (ecurve::curve-group-+ second third p a b) p a b)))
  :hints (("Goal"
           :use ((:instance r2ps-sw-equal-x-identical-or-opposite
                            (left first) (right third))
                 (:instance r2ps-sw-add-commutative
                            (left first) (right second))
                 (:instance r2ps-sw-add-commutative
                            (left first)
                            (right (ecurve::curve-group-+ second third p a b)))))))
