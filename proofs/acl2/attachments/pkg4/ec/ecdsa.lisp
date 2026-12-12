(in-package "ACL2")

(include-book "ecdsa-verify")
(include-book "rfc6979")

; Construct the RFC 6979 signature and then check it with the independent
; FIPS 186-5 verifier before releasing it. Both failures return NIL.
(defund r2ps-ecdsa-sign (message private-key curve)
  (declare (xargs :guard t))
  (and (r2ps-ec-curve-p curve)
       (r2ps-ecdsa-message-p message)
       (r2ps-ec-private-scalar-p private-key curve)
       (let* ((digest (r2ps-ecdsa-message-digest message curve))
              (fuel (expt 2 (r2ps-ec-order-bits curve)))
              (signature (r2ps-rfc6979-sign digest private-key curve fuel))
              (encoded (r2ps-ecdsa-raw-encode signature curve)))
         (and encoded
              (r2ps-ecdsa-verify
               message (r2ps-ec-public-key private-key curve) encoded curve)
              encoded))))

(defthm r2ps-ecdsa-sign-success-implies-verifies
  (implies (r2ps-ecdsa-sign message private-key curve)
           (r2ps-ecdsa-verify message
                             (r2ps-ec-public-key private-key curve)
                             (r2ps-ecdsa-sign message private-key curve)
                             curve))
  :hints (("Goal" :in-theory (enable r2ps-ecdsa-sign))))

(defun es384-sign (message private-key)
  (declare (xargs :guard t))
  (r2ps-ecdsa-sign message private-key :p384))

(defun es512-sign (message private-key)
  (declare (xargs :guard t))
  (r2ps-ecdsa-sign message private-key :p521))

(defthm es384-sign-success-implies-verifies
  (implies (es384-sign message private-key)
           (es384-verify message
                         (r2ps-ec-public-key private-key :p384)
                         (es384-sign message private-key))))

(defthm es512-sign-success-implies-verifies
  (implies (es512-sign message private-key)
           (es512-verify message
                         (r2ps-ec-public-key private-key :p521)
                         (es512-sign message private-key))))
