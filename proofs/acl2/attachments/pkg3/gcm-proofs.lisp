(in-package "ACL2")

(include-book "gcm-core")

(defthm len-of-gcm-xor-octets
  (equal (len (gcm-xor-octets octets stream)) (len octets))
  :hints (("Goal" :induct (gcm-xor-octets octets stream)
           :in-theory (enable gcm-xor-octets))))

(defthm unsigned-byte-listp-of-gcm-xor-octets
  (unsigned-byte-listp 8 (gcm-xor-octets octets stream))
  :hints (("Goal" :induct (gcm-xor-octets octets stream)
           :in-theory (enable gcm-xor-octets unsigned-byte-listp))))

(defthm gcm-xor-octets-involution
  (implies (unsigned-byte-listp 8 octets)
           (equal (gcm-xor-octets (gcm-xor-octets octets stream) stream)
                  octets))
  :hints (("Goal" :induct (gcm-xor-octets octets stream)
           :in-theory (enable gcm-xor-octets unsigned-byte-listp))))

(defthm len-of-gcm-gctr
  (equal (len (gcm-gctr key counter octets)) (len octets))
  :hints (("Goal" :in-theory (enable gcm-gctr))))

(defthm unsigned-byte-listp-of-gcm-gctr
  (unsigned-byte-listp 8 (gcm-gctr key counter octets))
  :hints (("Goal" :in-theory (enable gcm-gctr))))

(defthm gcm-gctr-involution
  (implies (unsigned-byte-listp 8 octets)
           (equal (gcm-gctr key counter (gcm-gctr key counter octets))
                  octets))
  :hints (("Goal" :in-theory (enable gcm-gctr))))

(defthm aes256-gcm-input-p-of-gcm-gctr
  (implies (aes256-gcm-input-p key iv aad octets)
           (aes256-gcm-input-p key iv aad (gcm-gctr key counter octets)))
  :hints (("Goal" :in-theory (enable aes256-gcm-input-p))))

(defthm len-of-gcm-tag
  (equal (len (gcm-tag key h j0 aad ciphertext)) 16)
  :hints (("Goal" :in-theory (enable gcm-tag))))

(defthm unsigned-byte-listp-of-gcm-tag
  (unsigned-byte-listp 8 (gcm-tag key h j0 aad ciphertext))
  :hints (("Goal" :in-theory (enable gcm-tag))))

(defthm aes256-gcm-encryption-lengths
  (implies (aes256-gcm-input-p key iv aad plaintext)
           (mv-let (ciphertext tag) (aes256-gcm-encrypt key iv aad plaintext)
             (and (equal (len ciphertext) (len plaintext))
                  (equal (len tag) 16))))
  :hints (("Goal" :in-theory (enable aes256-gcm-encrypt))))

(defthm aes256-gcm-encrypt-tag-is-expected-tag
  (implies (aes256-gcm-input-p key iv aad plaintext)
           (mv-let (ciphertext tag) (aes256-gcm-encrypt key iv aad plaintext)
             (equal tag (aes256-gcm-expected-tag key iv aad ciphertext))))
  :hints (("Goal" :in-theory (enable aes256-gcm-encrypt
                                    aes256-gcm-expected-tag))))

(defthm aes256-gcm-accepts-iff-tag-matches
  (equal (mv-nth 0 (aes256-gcm-decrypt key iv aad ciphertext tag))
         (and (aes256-gcm-input-p key iv aad ciphertext)
              (equal tag (aes256-gcm-expected-tag key iv aad ciphertext))))
  :hints (("Goal" :in-theory (enable aes256-gcm-decrypt
                                    aes256-gcm-expected-tag))))

(defthm aes256-gcm-rejects-incorrect-tag
  (implies (not (equal tag (aes256-gcm-expected-tag key iv aad ciphertext)))
           (mv-let (valid plaintext) (aes256-gcm-decrypt key iv aad ciphertext tag)
             (and (not valid) (equal plaintext nil))))
  :hints (("Goal" :in-theory (enable aes256-gcm-decrypt
                                    aes256-gcm-expected-tag))))

(defthm aes256-gcm-decryption-length
  (mv-let (valid plaintext) (aes256-gcm-decrypt key iv aad ciphertext tag)
    (implies valid (equal (len plaintext) (len ciphertext))))
  :hints (("Goal" :in-theory (enable aes256-gcm-decrypt))))

(defthm aes256-gcm-decrypt-of-encrypt
  (implies (aes256-gcm-input-p key iv aad plaintext)
           (mv-let (ciphertext tag) (aes256-gcm-encrypt key iv aad plaintext)
             (mv-let (valid recovered) (aes256-gcm-decrypt key iv aad ciphertext tag)
               (and valid (equal recovered plaintext)))))
  :hints (("Goal" :in-theory (enable aes256-gcm-encrypt aes256-gcm-decrypt
                                    aes256-gcm-input-p))))

(defthm aes256-gcm-rejects-tampered-encryption-tag
  (implies (aes256-gcm-input-p key iv aad plaintext)
           (mv-let (ciphertext tag) (aes256-gcm-encrypt key iv aad plaintext)
             (implies (not (equal supplied-tag tag))
                      (mv-let (valid recovered)
                        (aes256-gcm-decrypt key iv aad ciphertext supplied-tag)
                        (and (not valid) (equal recovered nil))))))
  :hints (("Goal" :in-theory (enable aes256-gcm-encrypt aes256-gcm-decrypt))))

; Different associated data may have the same tag. Rejection follows
; when the recomputed tag changes, with or without a change in AAD length.
(defthm aes256-gcm-rejects-changed-aad-when-tag-changes
  (implies (aes256-gcm-input-p key iv aad plaintext)
           (mv-let (ciphertext tag) (aes256-gcm-encrypt key iv aad plaintext)
             (implies (not (equal tag (aes256-gcm-expected-tag key iv supplied-aad
                                                             ciphertext)))
                      (mv-let (valid recovered)
                        (aes256-gcm-decrypt key iv supplied-aad ciphertext tag)
                        (and (not valid) (equal recovered nil))))))
  :hints (("Goal" :in-theory (enable aes256-gcm-encrypt aes256-gcm-decrypt
                                    aes256-gcm-expected-tag))))
