; RFC 9380 sections 5.3.1 and 5.3.3, octet-oriented expand_message_xmd.
(in-package "ACL2")
(include-book "kestrel/crypto/sha-2/sha-256" :dir :system)
(include-book "kestrel/crypto/sha-2/sha-384" :dir :system)
(include-book "kestrel/crypto/sha-2/sha-512" :dir :system)
(local (include-book "std/lists/take" :dir :system))
(local (include-book "std/lists/append" :dir :system))

(defun r2ps-h2c-octets-p (x)
  (declare (xargs :guard t))
  (if (atom x) (null x)
    (and (unsigned-byte-p 8 (car x)) (r2ps-h2c-octets-p (cdr x)))))

(defun r2ps-xmd-hash-p (alg)
  (declare (xargs :guard t))
  (member-eq alg '(:sha256 :sha384 :sha512)))

(defun r2ps-xmd-digest-size (alg)
  (declare (xargs :guard t))
  (case alg (:sha256 32) (:sha384 48) (otherwise 64)))

(defund r2ps-xmd-hash (alg bytes)
  (declare (xargs :guard t))
  (case alg (:sha256 (ec-call (sha2::sha-256-bytes bytes)))
            (:sha384 (ec-call (sha2::sha-384-bytes bytes)))
            (otherwise (ec-call (sha2::sha-512-bytes bytes)))))

(defthm len-of-r2ps-xmd-hash
  (equal (len (r2ps-xmd-hash alg bytes)) (r2ps-xmd-digest-size alg))
  :hints (("Goal" :in-theory (enable r2ps-xmd-hash))))

(defun r2ps-xmd-xor (left right)
  (declare (xargs :guard t))
  (if (or (atom left) (atom right)) nil
    (cons (logxor (ifix (car left)) (ifix (car right)))
          (r2ps-xmd-xor (cdr left) (cdr right)))))

(defun r2ps-xmd-dst-prime (alg dst)
  (declare (xargs :guard (true-listp dst)))
  (let ((short (if (> (len dst) 255)
                   ; ASCII "H2C-OVERSIZE-DST-"
                   (r2ps-xmd-hash alg (append '(72 50 67 45 79 86 69 82 83 73 90 69 45 68 83 84 45) dst))
                 dst)))
    (append short (list (len short)))))

(defun r2ps-xmd-blocks (alg b0 previous dst-prime index count)
  (declare (xargs :measure (nfix count)
                  :guard (and (true-listp b0) (true-listp dst-prime)
                              (natp index) (natp count))))
  (if (zp count) nil
    (let* ((input (if (= index 1) b0 (r2ps-xmd-xor b0 previous)))
           (next (r2ps-xmd-hash alg (append input (list index) dst-prime))))
      (append next (r2ps-xmd-blocks alg b0 next dst-prime (+ 1 index) (- count 1))))))

(defthm len-of-r2ps-xmd-blocks
  (equal (len (r2ps-xmd-blocks alg b0 prev dst index count))
         (* (nfix count) (r2ps-xmd-digest-size alg)))
  :hints (("Goal" :induct (r2ps-xmd-blocks alg b0 prev dst index count))))

; SHA-2 byte limits apply to the framed message and to the optional
; "H2C-OVERSIZE-DST-" hash. Later blocks are at most 385 octets.
(defun r2ps-xmd-sha-inputs-fit-p (alg msg dst)
  (declare (xargs :guard t))
  (let* ((block-size (if (eq alg :sha256) 64 128))
         (limit (if (eq alg :sha256) sha2::*sha-256-max-message-bytes*
                  sha2::*sha-512-max-message-bytes*))
         (long-dst (< 255 (len dst)))
         (dst-size (if long-dst (r2ps-xmd-digest-size alg) (len dst))))
    (and (or (not long-dst) (<= (+ 17 (len dst)) limit))
         (<= (+ block-size (len msg) 4 dst-size) limit))))

(defun r2ps-xmd-inputp (alg msg dst n)
  (declare (xargs :guard t))
  (and (r2ps-xmd-hash-p alg) (r2ps-h2c-octets-p msg)
       (r2ps-h2c-octets-p dst) (natp n)
       (r2ps-xmd-sha-inputs-fit-p alg msg dst)
       (<= n #xffff) (<= n (* 255 (r2ps-xmd-digest-size alg)))))

(defun r2ps-expand-message-xmd (alg msg dst n)
  (declare (xargs :guard t))
  (if (not (r2ps-xmd-inputp alg msg dst n)) :invalid
    (let* ((dst-prime (ec-call (r2ps-xmd-dst-prime alg dst)))
           (z-pad (repeat (if (eq alg :sha256) 64 128) 0))
           (b0 (r2ps-xmd-hash alg
                  (append z-pad msg (list (floor n 256) (mod n 256) 0) dst-prime)))
           (blocks (ec-call (r2ps-xmd-blocks alg b0 nil dst-prime 1
                              (ceiling n (r2ps-xmd-digest-size alg))))))
      (take n blocks))))

(defthm len-of-r2ps-expand-message-xmd
  (implies (r2ps-xmd-inputp alg msg dst n)
           (equal (len (r2ps-expand-message-xmd alg msg dst n)) n))
  :hints (("Goal" :in-theory (disable r2ps-xmd-blocks))))
