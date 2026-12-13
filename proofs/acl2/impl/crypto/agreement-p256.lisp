;; W7.1. Specialize night-1 group/associativity to the device curve.
;; The scalar argument follows group/scalar-linearity.lisp, whose exported
;; scalar theorem takes only :p384 and :p521. All extra induction machinery
;; is local. The executable group operations are unchanged Kestrel functions.
(in-package "ACL2")
(include-book "agreement-equality")
(local (include-book "kestrel/arithmetic-light/even-and-odd" :dir :system))
(local (include-book "kestrel/arithmetic-light/times" :dir :system))

(local
 (defund ci-a-member (pt)
   (declare (xargs :guard t))
   (nist-curve-member-p pt *ci-a-p* *ci-a-a* *ci-a-b*)))

(local
 (defmacro ci-a-plus (x y)
   `(ecurve::curve-group-+ ,x ,y *ci-a-p* *ci-a-a* *ci-a-b*)))

(local
 (defmacro ci-a-times (n x)
   `(ecurve::curve-scalar-* ,n ,x *ci-a-p* *ci-a-a* *ci-a-b*)))

(local
 (defthm ci-a-device-assoc
   (implies (and (ci-a-member x) (ci-a-member y) (ci-a-member z))
            (equal (ci-a-plus (ci-a-plus x y) z)
                   (ci-a-plus x (ci-a-plus y z))))
   :hints (("Goal"
            :use (:instance r2ps-sw-add-associative
                            (first x) (second y) (third z)
                            (p *ci-a-p*) (a *ci-a-a*) (b *ci-a-b*))
            :in-theory (enable ci-a-member)))))

(local
 (defthm ci-a-device-plus-closed
   (implies (and (ci-a-member x) (ci-a-member y))
            (ci-a-member (ci-a-plus x y)))
   :hints (("Goal" :in-theory (enable ci-a-member nist-curve-member-p)))))

(local
 (defthm ci-a-device-identity
   (and (equal (ci-a-plus :infinity x) x)
        (equal (ci-a-plus x :infinity) x)
        (ci-a-member :infinity)
        (ci-a-member *ci-a-g*))))

(local
 (defthmd ci-a-times-open
   (equal (ci-a-times n point)
          (cond ((zp n) :infinity)
                ((equal n 1) point)
                ((evenp n)
                 (let ((half (ci-a-times (/ n 2) point)))
                   (ci-a-plus half half)))
                (t (ci-a-plus point (ci-a-times (1- n) point)))))
   :hints (("Goal" :expand ((ci-a-times n point))))))

(local
 (defun ci-a-sum (n point)
   (declare (xargs :measure (nfix n) :verify-guards nil))
   (if (zp n) :infinity (ci-a-plus point (ci-a-sum (1- n) point)))))

(local
 (defthm ci-a-sum-member
   (implies (ci-a-member point)
            (ci-a-member (ci-a-sum n point)))))

(local
 (defthm ci-a-sum-add
   (implies (and (ci-a-member point) (natp m) (natp n))
            (equal (ci-a-sum (+ m n) point)
                   (ci-a-plus (ci-a-sum m point) (ci-a-sum n point))))
   :hints (("Goal" :induct (ci-a-sum m point)))))

(local
 (defthmd ci-a-sum-twice
   (implies (and (ci-a-member point) (natp n))
            (equal (ci-a-sum (* 2 n) point)
                   (ci-a-plus (ci-a-sum n point) (ci-a-sum n point))))
   :hints (("Goal" :use (:instance ci-a-sum-add (m n))
                   :cases ((equal (+ n n) (* 2 n)))
                   :in-theory (disable ci-a-sum-add)))))

(local
 (defun ci-a-scalar-induction (n)
   (declare (xargs :measure (nfix n)))
   (cond ((or (zp n) (equal n 1)) nil)
         ((evenp n) (ci-a-scalar-induction (/ n 2)))
         (t (ci-a-scalar-induction (1- n))))))

(local
 (defthm ci-a-times-is-sum
   (implies (and (ci-a-member point) (natp n))
            (equal (ci-a-times n point) (ci-a-sum n point)))
   :hints (("Goal" :induct (ci-a-scalar-induction n)
                   :in-theory (disable ci-a-sum-add))
           ("Subgoal *1/3" :use ci-a-times-open)
           ("Subgoal *1/2" :use (ci-a-times-open (:instance ci-a-sum-twice (n (/ n 2)))))
           ("Subgoal *1/1" :use ci-a-times-open))))

(local
 (defthmd ci-a-product-step
   (implies (and (natp m) (natp n))
            (equal (+ n (* n (1- m))) (* m n)))))

(local
 (defthm ci-a-sum-compose
   (implies (and (ci-a-member point) (natp m) (natp n))
            (equal (ci-a-sum m (ci-a-sum n point))
                   (ci-a-sum (* m n) point)))
   :hints (("Goal" :induct (ci-a-sum m point))
           ("Subgoal *1/2"
            :use (:instance ci-a-sum-add (m n) (n (* (1- m) n)))
            :in-theory (e/d (ci-a-product-step) (ci-a-sum-add distributivity))
            :nonlinearp t))))

(local
 (defthmd ci-a-device-product
   (implies (and (natp m) (natp n))
            (equal (ci-a-times m (ci-a-times n *ci-a-g*))
                   (ci-a-times (* m n) *ci-a-g*)))))

(local
 (defthm ci-a-device-times-infinity
   (implies (natp n)
            (equal (ci-a-times n :infinity) :infinity))
   :hints (("Goal" :induct (ci-a-sum n :infinity)))))

(local
 (defthm ci-a-device-finite-or-identity
   (implies (and (ci-a-member pt) (not (ci-a-p256-finite pt)))
            (equal pt :infinity))
   :rule-classes nil
   :hints (("Goal" :in-theory (enable ci-a-member ci-a-p256-finite
                                      nist-curve-member-p ecurve::pointp)))))

(local
 (defun ci-a-coordinate (pt)
   (declare (xargs :guard t))
   (and (ci-a-p256-finite pt) (unpackbv 32 8 (car pt)))))

;; If the public point is the identity, the wrapper rejects it. For the
;; purpose of comparing the two outputs, this agrees with rejecting the
;; identity after multiplication. No group-order assertion is required.
(local
 (defthmd ci-a-device-coordinate
   (implies (and (posp m) (< m *ci-a-n*) (ci-a-member pt))
            (equal (ci-a-p256-z m pt)
                   (ci-a-coordinate (ci-a-times m pt))))
   :hints (("Goal" :use ci-a-device-finite-or-identity
                   :in-theory (e/d (ci-a-p256-z ci-a-p256-mul)
                                   (ci-a-times-is-sum))))))

(local
 (defthmd ci-a-device-composed
   (implies (and (posp m) (< m *ci-a-n*) (posp n) (< n *ci-a-n*))
            (equal (ci-a-shared :s256 m (ci-a-public :s256 n))
                   (ci-a-coordinate (ci-a-times (* m n) *ci-a-g*))))
   :hints (("Goal"
            :use ((:instance ci-a-device-coordinate (pt (ci-a-times n *ci-a-g*)))
                  ci-a-device-product)
            :in-theory (e/d (ci-a-shared ci-a-public ci-a-p256-mul)
                            (ci-a-coordinate))))))

(defthmd ci-a-s256-shared-agrees
  (implies (and (posp a) (< a *ci-a-n*) (posp b) (< b *ci-a-n*))
           (equal (ci-a-shared :s256 a (ci-a-public :s256 b))
                  (ci-a-shared :s256 b (ci-a-public :s256 a))))
  :hints (("Goal" :in-theory (enable ci-a-device-composed))))

(defthmd ci-a-s256-cek-agrees
  (implies (and (posp a) (< a *ci-a-n*) (posp b) (< b *ci-a-n*))
           (equal (ci-a-cek :s256 direction a (ci-a-public :s256 b) client context)
                  (ci-a-cek :s256 direction b (ci-a-public :s256 a) client context)))
  :hints (("Goal" :use ci-a-s256-shared-agrees :in-theory (enable ci-a-cek))))
