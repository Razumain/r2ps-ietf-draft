; RFC 5869 HKDF over the three R2PS HMAC instantiations.
(in-package "ACL2")
(include-book "hmac-sha-384")
(include-book "kestrel/crypto/hmac/hmac-sha-256" :dir :system)
(include-book "kestrel/crypto/hmac/hmac-sha-512" :dir :system)
(local (include-book "std/lists/take" :dir :system))
(local (include-book "std/lists/append" :dir :system))

(defun r2ps-hkdf-hash-p (hash)
  (declare (xargs :guard t))
  (member-eq hash '(:sha256 :sha384 :sha512)))

(defun r2ps-hkdf-size (hash)
  (declare (xargs :guard t))
  (case hash (:sha256 32) (:sha384 48) (otherwise 64)))

(defun r2ps-hkdf-bytes-p (x)
  (declare (xargs :guard t))
  (if (atom x) (null x)
    (and (unsigned-byte-p 8 (car x)) (r2ps-hkdf-bytes-p (cdr x)))))

; ec-call keeps Kestrel's bit-oriented guarded primitives intact. All
; external message interfaces below take octets. Output lengths are in octets.
(defund r2ps-hkdf-mac (hash key msg)
  (declare (xargs :guard (and (r2ps-hkdf-hash-p hash)
                              (r2ps-hkdf-bytes-p key) (r2ps-hkdf-bytes-p msg))))
  (let ((bits (ec-call (bytes-to-bits msg))))
    (case hash
      (:sha256 (ec-call (hmac::hmac-sha-256 key bits)))
      (:sha384 (ec-call (hmac::hmac-sha-384 key bits)))
      (otherwise (ec-call (hmac::hmac-sha-512 key bits))))))

(defthm len-of-r2ps-hkdf-mac
  (equal (len (r2ps-hkdf-mac hash key msg)) (r2ps-hkdf-size hash))
  :hints (("Goal" :in-theory (enable r2ps-hkdf-mac))))

(defun r2ps-hkdf-extract (hash salt ikm)
  (declare (xargs :guard (and (r2ps-hkdf-hash-p hash)
                              (r2ps-hkdf-bytes-p salt) (r2ps-hkdf-bytes-p ikm))))
  (ec-call (r2ps-hkdf-mac hash (if salt salt (repeat (r2ps-hkdf-size hash) 0)) ikm)))

(defun r2ps-hkdf-blocks (hash prk info prev index count)
  (declare (xargs :measure (nfix count)
                  :guard (and (r2ps-hkdf-hash-p hash)
                              (true-listp info) (true-listp prev)
                              (natp index) (natp count))))
  (if (zp count) nil
    (let ((block (ec-call (r2ps-hkdf-mac hash prk (append prev info (list index))))))
      (append block (r2ps-hkdf-blocks hash prk info block (+ 1 index) (- count 1))))))

(defthm len-of-r2ps-hkdf-blocks
  (equal (len (r2ps-hkdf-blocks hash prk info prev index count))
         (* (nfix count) (r2ps-hkdf-size hash)))
  :hints (("Goal" :induct (r2ps-hkdf-blocks hash prk info prev index count))))

(defun r2ps-hkdf-length-p (hash n)
  (declare (xargs :guard t))
  (and (natp n) (<= n (* 255 (r2ps-hkdf-size hash)))))

(defun r2ps-hkdf-expand (hash prk info n)
  (declare (xargs :guard t))
  (if (and (r2ps-hkdf-hash-p hash) (r2ps-hkdf-bytes-p prk)
           (r2ps-hkdf-bytes-p info) (<= (r2ps-hkdf-size hash) (len prk))
           (r2ps-hkdf-length-p hash n))
      (take n (ec-call (r2ps-hkdf-blocks hash prk info nil 1
                                          (ceiling n (r2ps-hkdf-size hash)))))
    :invalid))

(defthm len-of-r2ps-hkdf-expand
  (implies (and (r2ps-hkdf-hash-p hash) (r2ps-hkdf-bytes-p prk)
                (r2ps-hkdf-bytes-p info) (<= (r2ps-hkdf-size hash) (len prk))
                (r2ps-hkdf-length-p hash n))
           (equal (len (r2ps-hkdf-expand hash prk info n)) n))
  :hints (("Goal" :in-theory (disable r2ps-hkdf-blocks))))
