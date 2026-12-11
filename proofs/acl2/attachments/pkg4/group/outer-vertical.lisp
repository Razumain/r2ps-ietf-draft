(in-package "ACL2")

(include-book "curve-negation")

(defthm r2ps-sw-member-of-add
  (implies (and (dm::primep p)
                (< 3 p)
                (natp a)
                (natp b)
                (nist-curve-member-p left p a b)
                (nist-curve-member-p right p a b))
           (nist-curve-member-p (ecurve::curve-group-+ left right p a b)
                                p a b))
  :hints (("Goal" :in-theory (enable nist-curve-member-p))))

(defthmd r2ps-sw-add-infinity-iff-left-negate
  (implies (and (dm::primep p)
                (< 3 p)
                (nist-curve-member-p left p a b)
                (nist-curve-member-p right p a b))
           (iff (equal (ecurve::curve-group-+ left right p a b) :infinity)
                (equal left (ecurve::curve-negate right p))))
  :hints (("Goal"
           :use (r2ps-sw-add-commutative
                 (:instance r2ps-sw-add-infinity-iff-negate
                            (left right) (right left))))))

(local
 (defthmd r2ps-sw-reflect-reversed-negated-sum
   (implies (and (dm::primep p)
                 (< 3 p)
                 (natp a)
                 (natp b)
                 (nist-curve-member-p left p a b)
                 (nist-curve-member-p right p a b)
                 (equal (ecurve::curve-group-+ (ecurve::curve-negate right p)
                                                (ecurve::curve-negate left p)
                                                p a b)
                        total))
            (equal (ecurve::curve-group-+ left right p a b)
                   (ecurve::curve-negate total p)))
   :hints (("Goal"
            :use (r2ps-sw-add-commutative
                  (:instance r2ps-sw-negate-of-add
                             (left (ecurve::curve-negate right p))
                             (right (ecurve::curve-negate left p))))))))

; If (P+Q)+R is vertical then P+Q=-R. Cancel Q to get -R-Q=P,
; then reflect the equation to get R+Q=-P. This also handles a
; tangent at either inner addition through the same cancellation law.
(defthmd r2ps-sw-outer-vertical-left
  (let ((left-sum (ecurve::curve-group-+ first second p a b)))
    (implies (and (dm::primep p)
                  (< 3 p)
                  (natp a)
                  (natp b)
                  (nist-curve-member-p first p a b)
                  (nist-curve-member-p second p a b)
                  (nist-curve-member-p third p a b)
                  (equal (ecurve::curve-group-+ left-sum third p a b)
                         :infinity)
                  (equal (ecurve::curve-group-+ left-sum
                                                 (ecurve::curve-negate second p)
                                                 p a b)
                         first))
             (equal (ecurve::curve-group-+
                     first (ecurve::curve-group-+ second third p a b) p a b)
                    :infinity)))
  :hints (("Goal"
           :use ((:instance r2ps-sw-add-infinity-iff-left-negate
                            (left (ecurve::curve-group-+ first second p a b))
                            (right third))
                 (:instance r2ps-sw-reflect-reversed-negated-sum
                            (left second) (right third) (total first))
                 (:instance r2ps-sw-add-infinity-iff-negate
                            (left first)
                            (right (ecurve::curve-group-+ second third p a b)))))))

(defthmd r2ps-sw-outer-vertical-right
  (let ((right-sum (ecurve::curve-group-+ second third p a b)))
    (implies (and (dm::primep p)
                  (< 3 p)
                  (natp a)
                  (natp b)
                  (nist-curve-member-p first p a b)
                  (nist-curve-member-p second p a b)
                  (nist-curve-member-p third p a b)
                  (equal (ecurve::curve-group-+ first right-sum p a b)
                         :infinity)
                  (equal (ecurve::curve-group-+ right-sum
                                                 (ecurve::curve-negate second p)
                                                 p a b)
                         third))
             (equal (ecurve::curve-group-+
                     (ecurve::curve-group-+ first second p a b) third p a b)
                    :infinity)))
  :hints (("Goal"
           :use ((:instance r2ps-sw-outer-vertical-left (first third) (third first))
                 (:instance r2ps-sw-add-commutative
                            (left second) (right third))
                 (:instance r2ps-sw-add-commutative
                            (left first) (right second))
                 (:instance r2ps-sw-add-commutative
                            (left first)
                            (right (ecurve::curve-group-+ second third p a b)))
                 (:instance r2ps-sw-add-commutative
                            (left (ecurve::curve-group-+ first second p a b))
                            (right third))))))
