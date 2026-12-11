;; Scalar algebra reduced to associativity of the concrete Kestrel operation.
;; The quantified predicate below describes the remaining curve proof
;; obligation. No instance of it is asserted in this book.

(in-package "ACL2")

(include-book "scalar-binary")

(local (include-book "kestrel/arithmetic-light/even-and-odd" :dir :system))
(local (include-book "kestrel/arithmetic-light/times" :dir :system))

(defun-sk r2ps-ec-associative-p (curve)
  (forall (p q r)
          (implies (and (r2ps-ec-member-p p curve)
                        (r2ps-ec-member-p q curve)
                        (r2ps-ec-member-p r curve))
                   (equal (r2ps-ec-add (r2ps-ec-add p q curve) r curve)
                          (r2ps-ec-add p (r2ps-ec-add q r curve) curve)))))
(in-theory (disable r2ps-ec-associative-p))

(local
 (defthm r2ps-ec-assoc-when-associative-p
   (implies (and (r2ps-ec-associative-p curve)
                 (r2ps-ec-member-p p curve)
                 (r2ps-ec-member-p q curve)
                 (r2ps-ec-member-p r curve))
            (equal (r2ps-ec-add (r2ps-ec-add p q curve) r curve)
                   (r2ps-ec-add p (r2ps-ec-add q r curve) curve)))
   :hints (("Goal" :use r2ps-ec-associative-p-necc
                   :in-theory (disable r2ps-ec-associative-p-necc)))))

(local
 (defthm r2ps-ec-left-identity
   (equal (r2ps-ec-add :infinity point curve) point)
   :hints (("Goal" :in-theory (enable p384-point-add p521-point-add)))))

(local
 (defthm r2ps-ec-right-identity
   (equal (r2ps-ec-add point :infinity curve) point)
   :hints (("Goal" :in-theory (enable p384-point-add p521-point-add)))))

(local
 (defthm r2ps-ec-identity-member
   (r2ps-ec-member-p :infinity curve)
   :hints (("Goal" :in-theory (enable p384-curve-member-p
                                      p521-curve-member-p
                                      nist-curve-member-p
                                      ecurve::pointp
                                      ecurve::point-in-pxp-p)))))

(local
 (defthmd r2ps-ec-mul-open
   (equal (r2ps-ec-mul n point curve)
          (cond ((zp n) :infinity)
                ((equal n 1) point)
                ((evenp n)
                 (let ((half (r2ps-ec-mul (/ n 2) point curve)))
                   (r2ps-ec-add half half curve)))
                (t (r2ps-ec-add point (r2ps-ec-mul (1- n) point curve) curve))))
   :hints (("Goal" :in-theory (enable p384-point-mul p521-point-mul
                                      p384-point-add p521-point-add
                                      ecurve::curve-scalar-*)))))

(local (in-theory (disable r2ps-ec-mul r2ps-ec-add r2ps-ec-member-p)))

(local
 (defun r2ps-ec-repeated-add (n point curve)
   (declare (xargs :measure (nfix n) :verify-guards nil))
   (if (zp n)
       :infinity
     (r2ps-ec-add point (r2ps-ec-repeated-add (1- n) point curve) curve))))

(local
 (defthm r2ps-ec-member-of-repeated-add
   (implies (r2ps-ec-member-p point curve)
            (r2ps-ec-member-p (r2ps-ec-repeated-add n point curve) curve))))

(local
 (defthm r2ps-ec-repeated-add-of-sum
   (implies (and (r2ps-ec-associative-p curve)
                 (r2ps-ec-member-p point curve)
                 (natp m) (natp n))
            (equal (r2ps-ec-repeated-add (+ m n) point curve)
                   (r2ps-ec-add (r2ps-ec-repeated-add m point curve)
                                (r2ps-ec-repeated-add n point curve)
                                curve)))
   :hints (("Goal" :induct (r2ps-ec-repeated-add m point curve)))))

(local
 (defthmd r2ps-ec-repeated-add-of-twice
   (implies (and (r2ps-ec-associative-p curve)
                 (r2ps-ec-member-p point curve)
                 (natp n))
            (equal (r2ps-ec-repeated-add (* 2 n) point curve)
                   (r2ps-ec-add (r2ps-ec-repeated-add n point curve)
                                (r2ps-ec-repeated-add n point curve)
                                curve)))
   :hints (("Goal" :use (:instance r2ps-ec-repeated-add-of-sum (m n))
                   :cases ((equal (+ n n) (* 2 n)))
                   :in-theory (disable r2ps-ec-repeated-add-of-sum)))))

(local
 (defun r2ps-ec-scalar-induction (n)
   (declare (xargs :measure (nfix n)))
   (cond ((or (zp n) (equal n 1)) nil)
         ((evenp n) (r2ps-ec-scalar-induction (/ n 2)))
         (t (r2ps-ec-scalar-induction (1- n))))))

(local
 (defthm r2ps-ec-mul-is-repeated-add
   (implies (and (r2ps-ec-associative-p curve)
                 (r2ps-ec-member-p point curve)
                 (natp n))
            (equal (r2ps-ec-mul n point curve)
                   (r2ps-ec-repeated-add n point curve)))
   :hints (("Goal" :induct (r2ps-ec-scalar-induction n)
                   :in-theory (disable r2ps-ec-repeated-add-of-sum))
           ("Subgoal *1/3" :use r2ps-ec-mul-open)
           ("Subgoal *1/2" :use (r2ps-ec-mul-open
                                  (:instance r2ps-ec-repeated-add-of-twice (n (/ n 2)))))
           ("Subgoal *1/1" :use r2ps-ec-mul-open))))

(local
 (defthmd r2ps-scalar-product-step
   (implies (and (natp m) (natp n))
            (equal (+ n (* n (1- m)))
                   (* m n)))))

(local
 (defthm r2ps-ec-repeated-add-composes
   (implies (and (r2ps-ec-associative-p curve)
                 (r2ps-ec-member-p point curve)
                 (natp m) (natp n))
            (equal (r2ps-ec-repeated-add m (r2ps-ec-repeated-add n point curve) curve)
                   (r2ps-ec-repeated-add (* m n) point curve)))
   :hints (("Goal" :induct (r2ps-ec-repeated-add m point curve))
           ("Subgoal *1/2"
            :use (:instance r2ps-ec-repeated-add-of-sum
                            (m n) (n (* (1- m) n)))
            :in-theory (e/d (r2ps-scalar-product-step)
                            (r2ps-ec-repeated-add-of-sum distributivity))
            :nonlinearp t))))

(defthmd r2ps-ec-mul-add-scalars-under-associativity
  (implies (and (r2ps-ec-associative-p curve)
                (r2ps-ec-member-p point curve)
                (natp m) (natp n))
           (equal (r2ps-ec-mul (+ m n) point curve)
                  (r2ps-ec-add (r2ps-ec-mul m point curve)
                               (r2ps-ec-mul n point curve)
                               curve))))

(defthmd r2ps-ec-mul-compose-under-associativity
  (implies (and (r2ps-ec-associative-p curve)
                (r2ps-ec-member-p point curve)
                (natp m) (natp n))
           (equal (r2ps-ec-mul m (r2ps-ec-mul n point curve) curve)
                  (r2ps-ec-mul (* m n) point curve))))
