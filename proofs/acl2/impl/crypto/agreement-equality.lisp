;; W7.1. Agreement for night-1's two curve specializations. This book is
;; separate so users of the executable implementation need not import the
;; group proof. The first import brings the field and order prime tables.
(in-package "ACL2")
(include-book "../../attachments/pkg4/ec/ecdsa-concrete-proof")
(merge-io-pairs dm::primep (include-book "agreement"))

(local (in-theory (disable r2ps-ec-mul r2ps-ec-generator r2ps-ec-order
                           r2ps-ec-curve-p r2ps-ec-finite-p r2ps-ec-member-p)))

(local
 (defthmd ci-a-composed-point
   (implies (and (r2ps-ec-curve-p curve)
                 (r2ps-ec-private-scalar-p a curve)
                 (r2ps-ec-private-scalar-p b curve))
            (equal (r2ps-ec-mul a (r2ps-ec-public-key b curve) curve)
                   (r2ps-ec-mul (* a b) (r2ps-ec-generator curve) curve)))
   :hints (("Goal"
            :use (:instance r2ps-ec-mul-compose-under-associativity
                            (m a) (n b) (point (r2ps-ec-generator curve)))
            :in-theory (enable r2ps-ec-public-key)))))

(defthmd ci-a-pkg4-shared-agrees
  (implies (and (r2ps-ec-curve-p curve)
                (r2ps-ec-private-scalar-p a curve)
                (r2ps-ec-private-scalar-p b curve))
           (equal (r2ps-ecdh a (r2ps-ec-public-key b curve) curve)
                  (r2ps-ecdh b (r2ps-ec-public-key a curve) curve)))
  :hints (("Goal"
           :use ((:instance r2ps-ec-public-key-finite-under-associativity
                            (private-key a))
                 (:instance r2ps-ec-public-key-finite-under-associativity
                            (private-key b)))
           :in-theory (e/d (r2ps-ecdh ci-a-composed-point)
                           (r2ps-ec-private-scalar-p)))))

(defund ci-a-pkg4-scalars (suite a b)
  (declare (xargs :guard t))
  (case suite
    (:s384 (and (r2ps-ec-private-scalar-p a :p384) (r2ps-ec-private-scalar-p b :p384)))
    (:s521 (and (r2ps-ec-private-scalar-p a :p521) (r2ps-ec-private-scalar-p b :p521)))
    (otherwise nil)))

(defthmd ci-a-shared-agrees
  (implies (ci-a-pkg4-scalars suite a b)
           (equal (ci-a-shared suite a (ci-a-public suite b))
                  (ci-a-shared suite b (ci-a-public suite a))))
  :hints (("Goal"
           :use ((:instance ci-a-pkg4-shared-agrees (curve :p384))
                 (:instance ci-a-pkg4-shared-agrees (curve :p521)))
           :in-theory (e/d (ci-a-shared ci-a-public ci-a-pkg4-scalars)
                           (r2ps-ec-private-scalar-p)))))

(defthmd ci-a-cek-agrees
  (implies (ci-a-pkg4-scalars suite a b)
           (equal (ci-a-cek suite direction a (ci-a-public suite b) client context)
                  (ci-a-cek suite direction b (ci-a-public suite a) client context)))
  :hints (("Goal"
           :use ci-a-shared-agrees
           :in-theory (enable ci-a-cek))))
