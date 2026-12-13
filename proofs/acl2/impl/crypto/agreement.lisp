;; 1FA ECDH-ES for the R2PS profile in 0d6f046, lines 232-252 and 1026-1028.
;; Peer points are decoded affine dotted pairs. Party identifiers are the
;; decoded UTF-8 octets, not the base64url strings in the protected header.
(in-package "ACL2")
(include-book "../../attachments/pkg4/ec/ecdh")
(include-book "../../attachments/pkg4/kdf/concat-kdf")
(include-book "../../wire/pkg6/utf8")
(merge-io-pairs dm::primep
  (include-book "kestrel/crypto/primes/nist-p-256-base-prime" :dir :system))

;; Same device curve parameters as pkg14 appendix-s256. The order is the
;; value in Kestrel's nist-p-256-group-prime. We use its value as a bound,
;; without a primality assumption on the group order.
(defconst *ci-a-p* #xffffffff00000001000000000000000000000000ffffffffffffffffffffffff)
(defconst *ci-a-a* (- *ci-a-p* 3))
(defconst *ci-a-b* #x5ac635d8aa3a93e7b3ebbd55769886bc651d06b0cc53b0f63bce3c3e27d2604b)
(defconst *ci-a-n* #xffffffff00000000ffffffffffffffffbce6faada7179e84f3b9cac2fc632551)
(defconst *ci-a-g*
  (cons #x6b17d1f2e12c4247f8bce6e563a440f277037d812deb33a0f4a13945d898c296
        #x4fe342e2fe1a7f9b8ee7eb4a7c0f9e162bce33576b315ececbb6406837bf51f5))

(defun ci-a-width (suite)
  (declare (xargs :guard t))
  (case suite (:s256 32) (:s384 48) (:s521 66) (otherwise 0)))

(defund ci-a-p256-finite (pt)
  (declare (xargs :guard t))
  (and (consp pt) (nist-curve-member-p pt *ci-a-p* *ci-a-a* *ci-a-b*)))

(defthm ci-a-p256-finite-x
  (implies (ci-a-p256-finite pt) (and (consp pt) (integerp (car pt))))
  :hints (("Goal" :in-theory (enable ci-a-p256-finite nist-curve-member-p
                                     ecurve::pointp ecurve::point-in-pxp-p))))

(defund ci-a-p256-mul (sk pt)
  (declare (xargs :guard t
                  :guard-hints (("Goal" :in-theory (enable ci-a-p256-finite
                                                            nist-curve-member-p)))))
  (and (posp sk) (< sk *ci-a-n*) (ci-a-p256-finite pt)
       (ecurve::curve-scalar-* sk pt *ci-a-p* *ci-a-a* *ci-a-b*)))

(defund ci-a-p256-z (sk peer)
  (declare (xargs :guard t))
  (let ((pt (ci-a-p256-mul sk peer)))
    (and (ci-a-p256-finite pt) (unpackbv 32 8 (car pt)))))

(defund ci-a-public (suite sk)
  (declare (xargs :guard t))
  (case suite
    (:s384 (r2ps-ec-public-key sk :p384))
    (:s521 (r2ps-ec-public-key sk :p521))
    (:s256 (ci-a-p256-mul sk *ci-a-g*))
    (otherwise nil)))

(defund ci-a-shared (suite sk peer)
  (declare (xargs :guard t))
  (case suite
    (:s384 (p384-ecdh sk peer))
    (:s521 (p521-ecdh sk peer))
    (:s256 (ci-a-p256-z sk peer))
    (otherwise nil)))

(defund ci-a-concat (z u v)
  (declare (xargs :guard t))
  (r2ps-jose-a256gcm-key z u v))

(defund ci-a-inputs (z u v)
  (declare (xargs :guard t))
  (and (r2ps-utf8p u) (r2ps-utf8p v)
       (r2ps-jose-concat-kdf-inputsp z *r2ps-jose-a256gcm-algorithm-id* u v 32)))

(defund ci-a-cek (suite direction sk peer client context)
  (declare (xargs :guard t))
  (let ((z (ci-a-shared suite sk peer)))
    (case direction
      (:request (and (ci-a-inputs z client context)
                     (ci-a-concat z client context)))
      (:response (and (ci-a-inputs z context client)
                      (ci-a-concat z context client)))
      (otherwise nil))))

(defthm ci-a-shared-width
  (implies (ci-a-shared suite sk peer)
           (and (byte-listp (ci-a-shared suite sk peer))
                (equal (len (ci-a-shared suite sk peer)) (ci-a-width suite))))
  :hints (("Goal" :in-theory (e/d (ci-a-shared ci-a-p256-z r2ps-ecdh)
                                  (r2ps-ec-mul r2ps-ec-finite-p
                                   r2ps-ec-private-scalar-p)))))

(local
 (defthm ci-a-byte-list
   (implies (and (all-unsigned-byte-p 8 xs) (true-listp xs))
            (byte-listp xs))
   :hints (("Goal" :induct (byte-listp xs)
            :in-theory (enable all-unsigned-byte-p byte-listp bytep)))))

(defthm ci-a-concat-octets
  (implies (ci-a-inputs z u v)
           (and (byte-listp (ci-a-concat z u v))
                (equal (len (ci-a-concat z u v)) 32)))
  :hints (("Goal" :in-theory (e/d (ci-a-inputs ci-a-concat
                                    r2ps-jose-a256gcm-key r2ps-jose-concat-kdf)
                                   (r2ps-jose-concat-kdf-inputsp)))))

;; Constraints on the decoded primitive boundaries. The shared input uses a
;; curve-checked scalar product and is fixed-width when present. The KDF
;; consumes exactly the two decoded party fields in U,V order.
(encapsulate
 (((ci-a-z * * *) => *)
  ((ci-a-kdf * * *) => *))
 (local (defun ci-a-z (suite sk peer)
          (ci-a-shared suite sk peer)))
 (local (defun ci-a-kdf (z u v)
          (ci-a-concat z u v)))

 (defthm ci-a-z-contract
   (equal (ci-a-z suite sk peer)
          (case suite
            (:s384 (r2ps-ecdh sk peer :p384))
            (:s521 (r2ps-ecdh sk peer :p521))
            (:s256 (ci-a-p256-z sk peer))
            (otherwise nil)))
   :rule-classes nil
   :hints (("Goal" :in-theory (enable ci-a-shared))))

 (defthm ci-a-z-octets
   (implies (ci-a-z suite sk peer)
            (and (byte-listp (ci-a-z suite sk peer))
                 (equal (len (ci-a-z suite sk peer)) (ci-a-width suite)))))

 (defthmd ci-a-kdf-contract
   (equal (ci-a-kdf z u v) (r2ps-jose-a256gcm-key z u v))
   :hints (("Goal" :in-theory (enable ci-a-concat))))

 (defthm ci-a-kdf-octets
   (implies (ci-a-inputs z u v)
            (and (byte-listp (ci-a-kdf z u v))
                 (equal (len (ci-a-kdf z u v)) 32)))))

(defund ci-a-derive (suite direction sk peer client context)
  (let ((z (ci-a-z suite sk peer)))
    (case direction
      (:request (and (ci-a-inputs z client context)
                     (ci-a-kdf z client context)))
      (:response (and (ci-a-inputs z context client)
                      (ci-a-kdf z context client)))
      (otherwise nil))))

(defthm ci-a-derive-octets
  (let ((key (ci-a-derive suite direction sk peer client context)))
    (implies key
             (and (byte-listp key)
                  (equal (len key) 32)
                  (byte-listp (ci-a-z suite sk peer))
                  (equal (len (ci-a-z suite sk peer)) (ci-a-width suite))
                  (r2ps-utf8p client) (r2ps-utf8p context)
                  (or (eq direction :request) (eq direction :response)))))
  :rule-classes nil
  :hints (("Goal" :in-theory (enable ci-a-derive ci-a-inputs))))

(defthm ci-a-derive-order
  (let ((z (ci-a-z suite sk peer)))
    (equal (ci-a-derive suite direction sk peer client context)
           (case direction
             (:request (and (ci-a-inputs z client context)
                            (r2ps-jose-a256gcm-key z client context)))
             (:response (and (ci-a-inputs z context client)
                             (r2ps-jose-a256gcm-key z context client)))
             (otherwise nil))))
  :rule-classes nil
  :hints (("Goal" :in-theory (enable ci-a-derive ci-a-kdf-contract))))

(defthm ci-a-cek-octets
  (let ((key (ci-a-cek suite direction sk peer client context)))
    (implies key
             (and (byte-listp key)
                  (equal (len key) 32)
                  (byte-listp (ci-a-shared suite sk peer))
                  (equal (len (ci-a-shared suite sk peer)) (ci-a-width suite))
                  (r2ps-utf8p client) (r2ps-utf8p context)
                  (or (eq direction :request) (eq direction :response)))))
  :rule-classes nil
  :hints (("Goal"
           :use (:functional-instance ci-a-derive-octets
                 (ci-a-z ci-a-shared) (ci-a-kdf ci-a-concat) (ci-a-derive ci-a-cek))
           :in-theory (enable ci-a-cek))
          ("Subgoal 3" :in-theory (enable ci-a-concat))
          ("Subgoal 1" :in-theory (enable ci-a-shared))))

(defthm ci-a-cek-order
  (let ((z (ci-a-shared suite sk peer)))
    (equal (ci-a-cek suite direction sk peer client context)
           (case direction
             (:request (and (ci-a-inputs z client context)
                            (r2ps-jose-a256gcm-key z client context)))
             (:response (and (ci-a-inputs z context client)
                             (r2ps-jose-a256gcm-key z context client)))
             (otherwise nil))))
  :rule-classes nil
  :hints (("Goal"
           :use (:functional-instance ci-a-derive-order
                 (ci-a-z ci-a-shared) (ci-a-kdf ci-a-concat) (ci-a-derive ci-a-cek)))))
