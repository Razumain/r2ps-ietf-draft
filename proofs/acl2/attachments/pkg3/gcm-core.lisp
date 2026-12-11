(in-package "ACL2")

(include-book "kestrel/crypto/aes/aes-spec" :dir :system)
(include-book "kestrel/bv-lists/packbv" :dir :system)
(include-book "kestrel/bv-lists/unpackbv" :dir :system)
(include-book "kestrel/bv/bvplus" :dir :system)
(include-book "kestrel/bv/bvcat" :dir :system)
(include-book "kestrel/bv/slice" :dir :system)
(include-book "std/typed-lists/unsigned-byte-listp" :dir :system)
(local (include-book "kestrel/lists-light/nthcdr" :dir :system))
(local (include-book "kestrel/lists-light/take" :dir :system))

(set-verify-guards-eagerness 0)

; NIST SP 800-38D (November 2007), sections 6 and 7.
; Data, associated data, IVs and tags are octet lists. The internal
; 128-bit block is an integer with the first octet most significant.

(defund aes256-gcm-block (key block)
  (declare (xargs :guard (and (aes::keyp key 8)
                              (unsigned-byte-p 128 block))))
  (packbv 16 8 (aes::aes-256-encrypt (unpackbv 16 8 block) key)))

(defthm unsigned-byte-p-128-of-aes256-gcm-block
  (unsigned-byte-p 128 (aes256-gcm-block key block))
  :hints (("Goal" :in-theory (enable aes256-gcm-block))))

; Algorithm 1. The most significant bit represents the coefficient of
; degree zero. Shifting right and XORing R reduces by x^128+x^7+x^2+x+1.
(defund gcm-gf128-mul-step (bits x v z)
  (declare (xargs :measure (nfix bits)
                  :guard (and (natp bits)
                              (<= bits 128)
                              (unsigned-byte-p 128 x)
                              (unsigned-byte-p 128 v)
                              (unsigned-byte-p 128 z))))
  (if (zp bits)
      z
    (let* ((bit-index (1- bits))
           (z (if (equal (getbit bit-index x) 0) z (bvxor 128 z v)))
           (shifted (slice 127 1 v))
           (v (if (equal (getbit 0 v) 0)
                  shifted
                (bvxor 128 shifted #xe1000000000000000000000000000000))))
      (gcm-gf128-mul-step bit-index x v z))))

(defund gcm-gf128-mul (x y)
  (declare (xargs :guard (and (unsigned-byte-p 128 x)
                              (unsigned-byte-p 128 y))))
  (gcm-gf128-mul-step 128 x y 0))

; Algorithm 2, starting from an existing accumulator. PACKBV pads a
; short final block on the right with zero octets.
(defund gcm-ghash-update (h y octets)
  (declare (xargs :measure (len octets)
                  :guard (and (unsigned-byte-p 128 h)
                              (unsigned-byte-p 128 y)
                              (unsigned-byte-listp 8 octets))))
  (if (endp octets)
      y
    (gcm-ghash-update h
                      (gcm-gf128-mul (bvxor 128 y (packbv 16 8 octets)) h)
                      (nthcdr 16 octets))))

(defund gcm-ghash (h aad ciphertext)
  (declare (xargs :guard (and (unsigned-byte-p 128 h)
                              (unsigned-byte-listp 8 aad)
                              (unsigned-byte-listp 8 ciphertext)
                              (< (len aad) (expt 2 61))
                              (< (len ciphertext) (expt 2 61)))))
  (let* ((y (gcm-ghash-update h 0 aad))
         (y (gcm-ghash-update h y ciphertext))
         (length-block (bvcat 64 (* 8 (len aad))
                              64 (* 8 (len ciphertext)))))
    (gcm-gf128-mul (bvxor 128 y length-block) h)))

; Section 7.1, step 2. A non-96-bit IV uses its own zero-padded
; GHASH, followed by a block whose low 64 bits give the IV bit length.
(defund gcm-j0 (h iv)
  (declare (xargs :guard (and (unsigned-byte-p 128 h)
                              (unsigned-byte-listp 8 iv)
                              (consp iv)
                              (< (len iv) (expt 2 61)))))
  (if (equal (len iv) 12)
      (bvcat 96 (packbv 12 8 iv) 32 1)
    (gcm-gf128-mul (bvxor 128 (gcm-ghash-update h 0 iv) (* 8 (len iv))) h)))

(defund gcm-inc32 (counter)
  (declare (xargs :guard (unsigned-byte-p 128 counter)))
  (bvcat 96 (slice 127 32 counter) 32 (bvplus 32 counter 1)))

; Algorithm 3, with a byte-aligned final block. Build exactly the
; requested prefix of the counter keystream.
(defund gcm-gctr-stream (key counter remaining)
  (declare (xargs :measure (nfix remaining)
                  :guard (and (aes::keyp key 8)
                              (unsigned-byte-p 128 counter)
                              (natp remaining))))
  (if (zp remaining)
      nil
    (let ((block (unpackbv 16 8 (aes256-gcm-block key counter))))
      (if (<= remaining 16)
          (take remaining block)
        (append block (gcm-gctr-stream key
                                      (gcm-inc32 counter)
                                      (- remaining 16)))))))

(defund gcm-xor-octets (octets stream)
  (declare (xargs :guard (and (unsigned-byte-listp 8 octets)
                              (unsigned-byte-listp 8 stream)
                              (<= (len octets) (len stream)))))
  (if (endp octets)
      nil
    (cons (bvxor 8 (car stream) (car octets))
          (gcm-xor-octets (cdr octets) (cdr stream)))))

(defund gcm-gctr (key counter octets)
  (declare (xargs :guard (and (aes::keyp key 8)
                              (unsigned-byte-p 128 counter)
                              (unsigned-byte-listp 8 octets))))
  (gcm-xor-octets octets (gcm-gctr-stream key counter (len octets))))

; Section 5.2.1.1. Only octet-aligned arguments and full 128-bit tags
; are supported. The payload maximum is (2^39 - 256) bits.
(defund aes256-gcm-input-p (key iv aad payload)
  (declare (xargs :guard t))
  (and (aes::keyp key 8)
       (unsigned-byte-listp 8 iv)
       (consp iv)
       (< (len iv) (expt 2 61))
       (unsigned-byte-listp 8 aad)
       (< (len aad) (expt 2 61))
       (unsigned-byte-listp 8 payload)
       (<= (len payload) (- (expt 2 36) 32))))

(defund aes256-gcm-context (key iv)
  (declare (xargs :guard (and (aes::keyp key 8)
                              (unsigned-byte-listp 8 iv)
                              (consp iv)
                              (< (len iv) (expt 2 61)))))
  (let ((h (aes256-gcm-block key 0)))
    (mv h (gcm-j0 h iv))))

(defund gcm-tag (key h j0 aad ciphertext)
  (declare (xargs :guard (and (aes::keyp key 8)
                              (unsigned-byte-p 128 h)
                              (unsigned-byte-p 128 j0)
                              (unsigned-byte-listp 8 aad)
                              (unsigned-byte-listp 8 ciphertext)
                              (< (len aad) (expt 2 61))
                              (< (len ciphertext) (expt 2 61)))))
  ; GCTR at J0 over one complete GHASH block is a single XOR.
  (unpackbv 16 8 (bvxor 128 (aes256-gcm-block key j0)
                      (gcm-ghash h aad ciphertext))))

(defund aes256-gcm-expected-tag (key iv aad ciphertext)
  (declare (xargs :guard (aes256-gcm-input-p key iv aad ciphertext)))
  (mv-let (h j0) (aes256-gcm-context key iv)
    (gcm-tag key h j0 aad ciphertext)))

; Returns (MV ciphertext tag), or (MV NIL NIL) on invalid input.
(defund aes256-gcm-encrypt (key iv aad plaintext)
  (declare (xargs :guard t))
  (if (aes256-gcm-input-p key iv aad plaintext)
      (mv-let (h j0) (aes256-gcm-context key iv)
        (let ((ciphertext (gcm-gctr key (gcm-inc32 j0) plaintext)))
          (mv ciphertext (gcm-tag key h j0 aad ciphertext))))
    (mv nil nil)))

; Returns (MV T plaintext) on success and (MV NIL NIL) on failure.
; The validity flag distinguishes empty authenticated plaintext.
(defund aes256-gcm-decrypt (key iv aad ciphertext tag)
  (declare (xargs :guard t))
  (if (aes256-gcm-input-p key iv aad ciphertext)
      (mv-let (h j0) (aes256-gcm-context key iv)
        (if (equal tag (gcm-tag key h j0 aad ciphertext))
            (mv t (gcm-gctr key (gcm-inc32 j0) ciphertext))
          (mv nil nil)))
    (mv nil nil)))
