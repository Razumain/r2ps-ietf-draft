(in-package "ACL2")

(include-book "ec-key")

; SEC 1 v2.0, Section 3.3.1. The P-384 and P-521 cofactors are one.
; The peer key is an affine point, for example from the SEC 1 decoder.
; A malformed input or an identity result returns NIL.
(defund r2ps-ecdh (private-key peer-public-key curve)
  (declare (xargs :guard t
                  :guard-hints (("Goal" :in-theory (disable r2ps-ec-finite-p)))))
  (and (r2ps-ec-curve-p curve)
       (r2ps-ec-private-scalar-p private-key curve)
       (r2ps-ec-finite-p peer-public-key curve)
       (let ((shared (r2ps-ec-mul private-key peer-public-key curve)))
         (and (r2ps-ec-finite-p shared curve)
              (unpackbv (r2ps-ec-coordinate-bytes curve) 8 (car shared))))))

(defun p384-ecdh (private-key peer-public-key)
  (declare (xargs :guard t))
  (r2ps-ecdh private-key peer-public-key :p384))

(defun p521-ecdh (private-key peer-public-key)
  (declare (xargs :guard t))
  (r2ps-ecdh private-key peer-public-key :p521))

(defthm r2ps-ecdh-length-when-successful
  (implies (r2ps-ecdh private-key peer-public-key curve)
           (equal (len (r2ps-ecdh private-key peer-public-key curve))
                  (r2ps-ec-coordinate-bytes curve)))
  :hints (("Goal" :in-theory (enable r2ps-ecdh))))
