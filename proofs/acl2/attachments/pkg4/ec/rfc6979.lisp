(in-package "ACL2")

(include-book "ecdsa-math")
(include-book "../../pkg1/kdf/hmac-sha-384")
(include-book "kestrel/crypto/hmac/hmac-sha-512" :dir :system)
(include-book "kestrel/bv-lists/bytes-to-bits" :dir :system)
(include-book "kestrel/lists-light/repeat" :dir :system)

(local (include-book "kestrel/lists-light/append" :dir :system))
(local (include-book "kestrel/arithmetic-light/ash" :dir :system))
(local (include-book "kestrel/arithmetic-light/mod" :dir :system))

; RFC 6979, Sections 2.3 and 3.2. The nonce state (K,V) has the same
; number of octets as each profile's hash output.
(defun r2ps-ecdsa-hash-bytes (curve)
  (declare (xargs :guard (r2ps-ec-curve-p curve)))
  (if (eq curve :p384) 48 64))

(defund r2ps-ecdsa-bits2int (bytes curve)
  (declare (xargs :guard (and (r2ps-ec-curve-p curve)
                              (unsigned-byte-listp 8 bytes))))
  (let* ((size (len bytes))
         (value (packbv size 8 bytes))
         (extra-bits (- (* 8 size) (r2ps-ec-order-bits curve))))
    (if (< 0 extra-bits) (ash value (- extra-bits)) value)))

(defthm natp-of-r2ps-ecdsa-bits2int
  (natp (r2ps-ecdsa-bits2int bytes curve))
  :rule-classes (:rewrite :type-prescription)
  :hints (("Goal" :in-theory (enable r2ps-ecdsa-bits2int))))

(defund r2ps-rfc6979-hmac (key data curve)
  (declare (xargs :guard (and (r2ps-ec-curve-p curve)
                              (unsigned-byte-listp 8 key)
                              (unsigned-byte-listp 8 data)
                              (<= (len key) 64)
                              (<= (len data) 197))
                  :guard-hints (("Goal" :in-theory (enable unsigned-byte-listp-rewrite)))))
  (let ((bits (bytes-to-bits data)))
    (if (eq curve :p384)
        (hmac::hmac-sha-384 key bits)
      (hmac::hmac-sha-512 key bits))))

(defthm r2ps-rfc6979-hmac-octets
  (unsigned-byte-listp 8 (r2ps-rfc6979-hmac key data curve))
  :hints (("Goal" :in-theory (enable r2ps-rfc6979-hmac
                                     unsigned-byte-listp-rewrite))))

(defthm r2ps-rfc6979-hmac-length
  (equal (len (r2ps-rfc6979-hmac key data curve))
         (r2ps-ecdsa-hash-bytes curve))
  :hints (("Goal" :in-theory (enable r2ps-rfc6979-hmac))))

(defthm unsigned-byte-listp-of-rfc6979-repeat
  (implies (unsigned-byte-p 8 x)
           (unsigned-byte-listp 8 (repeat count x)))
  :hints (("Goal" :in-theory (enable repeat unsigned-byte-listp))))

; The seed is int2octets(x) || bits2octets(H(m)).
(defund r2ps-rfc6979-init (digest private-key curve)
  (declare (xargs :guard (and (r2ps-ec-curve-p curve)
                              (natp digest)
                              (r2ps-ec-private-scalar-p private-key curve))))
  (let* ((width (r2ps-ec-coordinate-bytes curve))
         (seed (append (unpackbv width 8 private-key)
                       (unpackbv width 8 (mod digest (r2ps-ec-order curve)))))
         (k (repeat (r2ps-ecdsa-hash-bytes curve) 0))
         (v (repeat (r2ps-ecdsa-hash-bytes curve) 1))
         (k (r2ps-rfc6979-hmac k (append v (cons 0 seed)) curve))
         (v (r2ps-rfc6979-hmac k v curve))
         (k (r2ps-rfc6979-hmac k (append v (cons 1 seed)) curve))
         (v (r2ps-rfc6979-hmac k v curve)))
    (mv k v)))

(defthm r2ps-rfc6979-init-state
  (and (unsigned-byte-listp 8 (mv-nth 0 (r2ps-rfc6979-init digest private-key curve)))
       (unsigned-byte-listp 8 (mv-nth 1 (r2ps-rfc6979-init digest private-key curve)))
       (equal (len (mv-nth 0 (r2ps-rfc6979-init digest private-key curve)))
              (r2ps-ecdsa-hash-bytes curve))
       (equal (len (mv-nth 1 (r2ps-rfc6979-init digest private-key curve)))
              (r2ps-ecdsa-hash-bytes curve)))
  :hints (("Goal" :in-theory (enable r2ps-rfc6979-init))))

; P-384 needs one V block. The 521-bit order requires two SHA-512 blocks.
(defund r2ps-rfc6979-candidate (k v curve)
  (declare (xargs :guard (and (r2ps-ec-curve-p curve)
                              (unsigned-byte-listp 8 k)
                              (unsigned-byte-listp 8 v)
                              (equal (len k) (r2ps-ecdsa-hash-bytes curve))
                              (equal (len v) (r2ps-ecdsa-hash-bytes curve)))))
  (let ((first-v (r2ps-rfc6979-hmac k v curve)))
    (if (eq curve :p384)
        (mv first-v (r2ps-ecdsa-bits2int first-v curve))
      (let ((second-v (r2ps-rfc6979-hmac k first-v curve)))
        (mv second-v (r2ps-ecdsa-bits2int (append first-v second-v) curve))))))

(defthm r2ps-rfc6979-candidate-state
  (and (unsigned-byte-listp 8 (mv-nth 0 (r2ps-rfc6979-candidate k v curve)))
       (equal (len (mv-nth 0 (r2ps-rfc6979-candidate k v curve)))
              (r2ps-ecdsa-hash-bytes curve)))
  :hints (("Goal" :in-theory (enable r2ps-rfc6979-candidate))))

(defthm true-listp-of-r2ps-rfc6979-candidate
  (true-listp (mv-nth 0 (r2ps-rfc6979-candidate k v curve)))
  :hints (("Goal" :use r2ps-rfc6979-candidate-state)))

; As in Kestrel's deterministic-ecdsa-secp256k1 book, bound the retry
; loop so the functional specification is total. Exhaustion returns NIL.
(defund r2ps-rfc6979-try (fuel digest private-key k v curve)
  (declare (xargs :measure (nfix fuel)
                  :guard (and (natp fuel)
                              (r2ps-ec-curve-p curve)
                              (unsigned-byte-listp 8 k)
                              (unsigned-byte-listp 8 v)
                              (equal (len k) (r2ps-ecdsa-hash-bytes curve))
                              (equal (len v) (r2ps-ecdsa-hash-bytes curve)))))
  (if (zp fuel)
      nil
    (mv-let (next-v nonce) (r2ps-rfc6979-candidate k v curve)
      (or (r2ps-ecdsa-sign-with-k digest private-key nonce curve)
          (let* ((next-k (r2ps-rfc6979-hmac k (append next-v '(0)) curve))
                 (next-v (r2ps-rfc6979-hmac next-k next-v curve)))
            (r2ps-rfc6979-try (1- fuel) digest private-key next-k next-v curve))))))

(defund r2ps-rfc6979-sign (digest private-key curve fuel)
  (declare (xargs :guard (natp fuel)))
  (and (r2ps-ec-curve-p curve)
       (natp digest)
       (r2ps-ec-private-scalar-p private-key curve)
       (mv-let (k v) (r2ps-rfc6979-init digest private-key curve)
         (r2ps-rfc6979-try fuel digest private-key k v curve))))
