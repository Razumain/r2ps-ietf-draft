; W7.1. Device ES256 verification only. Night 1 pkg4's two named
; specializations exclude P-256. Reuse its generic NIST membership
; predicate and Kestrel operations. The signature comes from outside.
(in-package "ACL2")

(include-book "../../attachments/pkg4/ec/ecdsa-concrete-proof")
(include-book "../../wire/pkg11/headers")

(local (include-book "kestrel/lists-light/nthcdr" :dir :system))
(local (include-book "kestrel/lists-light/take" :dir :system))
(local (include-book "kestrel/typed-lists-light/integer-listp" :dir :system))
(local (include-book "kestrel/arithmetic-light/mod" :dir :system))

(merge-io-pairs dm::primep
  (include-book "kestrel/crypto/primes/nist-p-256-base-prime" :dir :system))

; Same P-256 parameters as pkg14 appendix-s256. The order is from
; Kestrel crypto/primes/nist-p-256-group-prime. Only the base prime
; certificate is needed for these operations.
(defconst *ci-j-p* #xffffffff00000001000000000000000000000000ffffffffffffffffffffffff)
(defconst *ci-j-a* (- *ci-j-p* 3))
(defconst *ci-j-b* #x5ac635d8aa3a93e7b3ebbd55769886bc651d06b0cc53b0f63bce3c3e27d2604b)
(defconst *ci-j-g*
  (cons #x6b17d1f2e12c4247f8bce6e563a440f277037d812deb33a0f4a13945d898c296
        #x4fe342e2fe1a7f9b8ee7eb4a7c0f9e162bce33576b315ececbb6406837bf51f5))
(defconst *ci-j-n* #xffffffff00000000ffffffffffffffffbce6faada7179e84f3b9cac2fc632551)

(defund ci-j-device-point-p (pk)
  (declare (xargs :guard t))
  (and (consp pk)
       (nist-curve-member-p pk *ci-j-p* *ci-j-a* *ci-j-b*)))

(defund ci-j-device-pair (sig)
  (declare (xargs :guard t))
  (and (unsigned-byte-listp 8 sig) (equal (len sig) 64)
       (let ((r (packbv 32 8 (take 32 sig)))
             (s (packbv 32 8 (nthcdr 32 sig))))
         (and (posp r) (< r *ci-j-n*) (posp s) (< s *ci-j-n*) (cons r s)))))

(defund ci-j-device-sum (u v pk)
  (declare (xargs :guard (and (natp u) (natp v) (ci-j-device-point-p pk))
                  :guard-hints (("Goal" :in-theory (enable ci-j-device-point-p
                                                          nist-curve-member-p)))))
  (ecurve::curve-group-+
   (ecurve::curve-scalar-* u *ci-j-g* *ci-j-p* *ci-j-a* *ci-j-b*)
   (ecurve::curve-scalar-* v pk *ci-j-p* *ci-j-a* *ci-j-b*)
   *ci-j-p* *ci-j-a* *ci-j-b*))

(local
 (defthm ci-j-integer-sha256
   (integer-listp (sha2::sha-256-bytes msg))
   :hints (("Goal" :in-theory (enable sha2::sha-256-bytes sha2::sha-256)))))

; Standard ECDSA verification equation with full SHA-256 digest.
(defund ci-j-device-verify (msg pk sig)
  (declare (xargs :guard t
                  :guard-hints (("Goal" :in-theory (enable pfield::fep
                                                          unsigned-byte-listp-rewrite)))))
  (let ((pair (ci-j-device-pair sig)))
    (and (consp pair)
         (ci-j-device-point-p pk)
         (unsigned-byte-listp 8 msg)
         (<= (len msg) sha2::*sha-256-max-message-bytes*)
         (let ((r (car pair)) (s (cdr pair)))
           (and (posp r) (posp s) (< s *ci-j-n*)
                (let* ((z (packbv 32 8 (sha2::sha-256-bytes msg)))
                       (w (pfield::inv s *ci-j-n*))
                       (sum (ci-j-device-sum (mod (* z w) *ci-j-n*)
                                             (mod (* r w) *ci-j-n*) pk)))
                  (and (consp sum) (natp (car sum))
                       (equal r (mod (car sum) *ci-j-n*)))))))))
