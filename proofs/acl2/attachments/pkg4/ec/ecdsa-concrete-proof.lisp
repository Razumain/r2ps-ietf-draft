(in-package "ACL2")

(include-book "ecdsa-direct")
(include-book "../group/associativity")

(local
 (defthm r2ps-ecdsa-supported-curve-when-direct-signature
   (implies (r2ps-ecdsa-sign-direct message private-key curve)
            (r2ps-ec-curve-p curve))
   :hints (("Goal"
            :in-theory (e/d (r2ps-ecdsa-sign-direct)
                            (r2ps-ec-curve-p))))))

(defthm r2ps-ecdsa-sign-direct-verifies
  (implies (r2ps-ecdsa-sign-direct message private-key curve)
           (r2ps-ecdsa-verify message
                             (r2ps-ec-public-key private-key curve)
                             (r2ps-ecdsa-sign-direct message private-key curve)
                             curve))
  :hints (("Goal"
           :use (r2ps-ecdsa-sign-direct-verifies-under-associativity
                 r2ps-ecdsa-supported-curve-when-direct-signature
                 r2ps-ec-associative-for-supported-curves)
           :in-theory (disable r2ps-ec-curve-p))))

(defthmd r2ps-ecdsa-sign-equals-direct
  (equal (r2ps-ecdsa-sign message private-key curve)
         (r2ps-ecdsa-sign-direct message private-key curve))
  :hints (("Goal"
           :cases ((r2ps-ec-curve-p curve)))
          ("Subgoal 2"
           :in-theory (e/d (r2ps-ecdsa-sign r2ps-ecdsa-sign-direct)
                           (r2ps-ec-curve-p)))
          ("Subgoal 1"
           :use r2ps-ecdsa-sign-equals-direct-under-associativity
           :in-theory (disable r2ps-ec-curve-p))))

(defthm es384-sign-direct-verifies
  (implies (es384-sign-direct message private-key)
           (es384-verify message
                         (r2ps-ec-public-key private-key :p384)
                         (es384-sign-direct message private-key))))

(defthm es512-sign-direct-verifies
  (implies (es512-sign-direct message private-key)
           (es512-verify message
                         (r2ps-ec-public-key private-key :p521)
                         (es512-sign-direct message private-key))))

(defthmd es384-sign-equals-direct
  (equal (es384-sign message private-key)
         (es384-sign-direct message private-key))
  :hints (("Goal" :in-theory (enable r2ps-ecdsa-sign-equals-direct))))

(defthmd es512-sign-equals-direct
  (equal (es512-sign message private-key)
         (es512-sign-direct message private-key))
  :hints (("Goal" :in-theory (enable r2ps-ecdsa-sign-equals-direct))))
