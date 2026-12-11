(in-package "ACL2")

(include-book "ecdsa-math")
(include-book "kestrel/crypto/sha-2/sha-384" :dir :system)

(local (include-book "kestrel/typed-lists-light/integer-listp" :dir :system))

(local
 (defthm integer-listp-of-sha-384-bytes
   (integer-listp (sha2::sha-384-bytes message))
   :hints (("Goal" :in-theory (enable sha2::sha-384-bytes sha2::sha-384)))))

(local
 (defthm integer-listp-of-sha-512-bytes
   (integer-listp (sha2::sha-512-bytes message))
   :hints (("Goal" :in-theory (enable sha2::sha-512-bytes sha2::sha-512)))))

(defun r2ps-ecdsa-message-p (message)
  (declare (xargs :guard t))
  (and (unsigned-byte-listp 8 message)
       (<= (len message) sha2::*sha-384-max-message-bytes*)))

(defund r2ps-ecdsa-message-digest (message curve)
  (declare (xargs :guard (and (r2ps-ec-curve-p curve)
                              (r2ps-ecdsa-message-p message))
                  :guard-hints (("Goal" :in-theory (enable unsigned-byte-listp-rewrite)))))
  ; SHA-384 output is 384 bits and SHA-512 output is 512 bits, so
  ; each fits in its curve's order bit length without truncation.
  (if (eq curve :p384)
      (packbv 48 8 (sha2::sha-384-bytes message))
    (packbv 64 8 (sha2::sha-512-bytes message))))

(defthm natp-of-r2ps-ecdsa-message-digest
  (natp (r2ps-ecdsa-message-digest message curve))
  :rule-classes (:rewrite :type-prescription)
  :hints (("Goal" :in-theory (enable r2ps-ecdsa-message-digest))))

(defund r2ps-ecdsa-verify (message public-key raw-signature curve)
  (declare (xargs :guard t))
  (and (r2ps-ec-curve-p curve)
       (r2ps-ecdsa-message-p message)
       (let ((signature (r2ps-ecdsa-raw-decode raw-signature curve)))
         (and signature
              (r2ps-ecdsa-verify-integers
               (r2ps-ecdsa-message-digest message curve)
               public-key signature curve)))))

(defun es384-verify (message public-key raw-signature)
  (declare (xargs :guard t))
  (r2ps-ecdsa-verify message public-key raw-signature :p384))

(defun es512-verify (message public-key raw-signature)
  (declare (xargs :guard t))
  (r2ps-ecdsa-verify message public-key raw-signature :p521))
