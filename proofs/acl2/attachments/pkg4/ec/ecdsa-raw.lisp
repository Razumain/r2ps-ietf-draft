(in-package "ACL2")

(include-book "ec-key")
(include-book "kestrel/bv-lists/packbv-and-unpackbv" :dir :system)
(include-book "kestrel/bv-lists/unsigned-byte-listp" :dir :system)

(local (include-book "kestrel/bv/bvchop" :dir :system))
(local (include-book "kestrel/lists-light/append" :dir :system))
(local (include-book "kestrel/lists-light/nthcdr" :dir :system))
(local (include-book "kestrel/lists-light/take" :dir :system))
(local (include-book "kestrel/typed-lists-light/integer-listp" :dir :system))

; RFC 7518, Section 3.4. The signature pair uses the same fixed-width,
; big-endian R || S representation as IEEE P1363 (48 or 66 bytes each).
(defun r2ps-ecdsa-signature-p (signature curve)
  (declare (xargs :guard (r2ps-ec-curve-p curve)))
  (and (consp signature)
       (r2ps-ec-private-scalar-p (car signature) curve)
       (r2ps-ec-private-scalar-p (cdr signature) curve)))

(defund r2ps-ecdsa-raw-encode (signature curve)
  (declare (xargs :guard t))
  (and (r2ps-ec-curve-p curve)
       (r2ps-ecdsa-signature-p signature curve)
       (let ((width (r2ps-ec-coordinate-bytes curve)))
         (append (unpackbv width 8 (car signature))
                 (unpackbv width 8 (cdr signature))))))

(defund r2ps-ecdsa-raw-decode (bytes curve)
  (declare (xargs :guard t))
  (and (r2ps-ec-curve-p curve)
       (unsigned-byte-listp 8 bytes)
       (let ((width (r2ps-ec-coordinate-bytes curve)))
         (and (equal (len bytes) (* 2 width))
              (let ((signature (cons (packbv width 8 (take width bytes))
                                     (packbv width 8 (nthcdr width bytes)))))
                (and (r2ps-ecdsa-signature-p signature curve) signature))))))

(defthm r2ps-ecdsa-raw-decode-of-encode
  (implies (and (r2ps-ec-curve-p curve)
                (r2ps-ecdsa-signature-p signature curve))
           (equal (r2ps-ecdsa-raw-decode
                   (r2ps-ecdsa-raw-encode signature curve)
                   curve)
                  signature))
  :hints (("Goal" :in-theory (enable r2ps-ecdsa-raw-encode
                                     r2ps-ecdsa-raw-decode
                                     unsigned-byte-p))))

(defthm r2ps-ecdsa-raw-signature-length
  (implies (r2ps-ecdsa-raw-encode signature curve)
           (equal (len (r2ps-ecdsa-raw-encode signature curve))
                  (* 2 (r2ps-ec-coordinate-bytes curve))))
  :hints (("Goal" :in-theory (enable r2ps-ecdsa-raw-encode))))
