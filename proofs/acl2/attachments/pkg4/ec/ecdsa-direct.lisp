(in-package "ACL2")

(include-book "ecdsa-group-proof")

; This is the ordinary deterministic signer. It returns NIL for invalid
; input or exhausted nonce search and returns its JOSE signature directly.
(defund r2ps-ecdsa-sign-direct (message private-key curve)
  (declare (xargs :guard t))
  (and (r2ps-ec-curve-p curve)
       (r2ps-ecdsa-message-p message)
       (r2ps-ec-private-scalar-p private-key curve)
       (r2ps-ecdsa-raw-encode
        (r2ps-rfc6979-sign (r2ps-ecdsa-message-digest message curve)
                          private-key curve
                          (expt 2 (r2ps-ec-order-bits curve)))
        curve)))

(defun es384-sign-direct (message private-key)
  (declare (xargs :guard t))
  (r2ps-ecdsa-sign-direct message private-key :p384))

(defun es512-sign-direct (message private-key)
  (declare (xargs :guard t))
  (r2ps-ecdsa-sign-direct message private-key :p521))

(local
 (defthm r2ps-ecdsa-raw-encode-of-nil
   (not (r2ps-ecdsa-raw-encode nil curve))
   :hints (("Goal" :in-theory (enable r2ps-ecdsa-raw-encode)))))

(local
 (defthm r2ps-ecdsa-raw-decode-of-encode-when-successful
   (implies (r2ps-ecdsa-raw-encode signature curve)
            (equal (r2ps-ecdsa-raw-decode
                    (r2ps-ecdsa-raw-encode signature curve) curve)
                   signature))
   :hints (("Goal"
            :use r2ps-ecdsa-raw-decode-of-encode
            :in-theory (e/d (r2ps-ecdsa-raw-encode)
                            (r2ps-ecdsa-raw-decode-of-encode))))))

(defthmd r2ps-ecdsa-sign-direct-verifies-under-associativity
  (implies (and (r2ps-ec-associative-p curve)
                (r2ps-ecdsa-sign-direct message private-key curve))
           (r2ps-ecdsa-verify message
                             (r2ps-ec-public-key private-key curve)
                             (r2ps-ecdsa-sign-direct message private-key curve)
                             curve))
  :hints (("Goal"
           :use (:instance r2ps-rfc6979-sign-verifies-under-associativity
                           (digest (r2ps-ecdsa-message-digest message curve))
                           (fuel (expt 2 (r2ps-ec-order-bits curve))))
           :in-theory (e/d (r2ps-ecdsa-sign-direct r2ps-ecdsa-verify)
                           (r2ps-ec-curve-p r2ps-ecdsa-message-p
                            r2ps-ec-private-scalar-p r2ps-ec-order-bits)))))

(defthmd r2ps-ecdsa-sign-equals-direct-under-associativity
  (implies (r2ps-ec-associative-p curve)
           (equal (r2ps-ecdsa-sign message private-key curve)
                  (r2ps-ecdsa-sign-direct message private-key curve)))
  :hints (("Goal"
           :use r2ps-ecdsa-sign-equals-rfc6979-under-associativity
           :in-theory (e/d (r2ps-ecdsa-sign r2ps-ecdsa-sign-direct)
                           (r2ps-ec-curve-p r2ps-ecdsa-message-p
                            r2ps-ec-private-scalar-p r2ps-ec-order-bits)))))
