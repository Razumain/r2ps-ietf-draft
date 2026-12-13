; W7.1. R2PS DE-PWD hash-to-curve at 0d6f046 D752-769. The caller
; supplies the registered CAK suite and the original UTF-8 bytes.
; The output is the finite point P, never d*P or an x coordinate.
(in-package "ACL2")
(include-book "../../attachments/pkg5/hash-to-curve")
(include-book "../../attachments/pkg5/rfc9380-test-support")
(merge-io-pairs dm::primep
  (include-book "kestrel/crypto/primes/nist-p-256-base-prime" :dir :system))

; The legacy P-256 adapter specializes the same generic operations as
; pkg14/appendix-s256. RFC 9380 section 8.2 uses Z=-10 and L=48.
(defconst *ci-d-p* #xffffffff00000001000000000000000000000000ffffffffffffffffffffffff)
(defconst *ci-d-a* (- *ci-d-p* 3))
(defconst *ci-d-b* #x5ac635d8aa3a93e7b3ebbd55769886bc651d06b0cc53b0f63bce3c3e27d2604b)
(defconst *ci-d-z* (- *ci-d-p* 10))
(defconst *ci-d-root* (swu-root-candidate 10 *ci-d-p*))

(defun ci-d-dst (suite)
  (declare (xargs :guard t))
  (case suite
    (:s256 (r2ps-kat-ascii "R2PS-1.0-DE-PWD-P256_XMD:SHA-256_SSWU_RO_"))
    (:s384 (r2ps-kat-ascii "R2PS-1.0-DE-PWD-P384_XMD:SHA-384_SSWU_RO_"))
    (:s521 (r2ps-kat-ascii "R2PS-1.0-DE-PWD-P521_XMD:SHA-512_SSWU_RO_"))
    (otherwise nil)))

(local (include-book "kestrel/arithmetic-light/mod" :dir :system))

(defund ci-d-map256 (block)
  (declare (xargs :guard t
                  :guard-hints (("Goal" :in-theory (e/d (pfield::fep)
                                                       (mod r2ps-h2c-os2ip-acc))))))
  (let ((u (mod (r2ps-h2c-os2ip-acc block 0) *ci-d-p*)))
    (swu-map u *ci-d-p* *ci-d-a* *ci-d-b* *ci-d-z* *ci-d-root*)))

(local (include-book "kestrel/prime-fields/prime-fields-rules" :dir :system))

; Specialize pkg5/swu-curves' local affine bridge to the legacy curve.
(local
 (defthmd ci-d-affine256
   (implies (and (pfield::fep x *ci-d-p*) (pfield::fep y *ci-d-p*))
            (equal (nist-curve-member-p (cons x y) *ci-d-p* *ci-d-a* *ci-d-b*)
                   (equal (swu-square y *ci-d-p*)
                          (swu-curve-rhs x *ci-d-p* *ci-d-a* *ci-d-b*))))
   :hints (("Goal" :in-theory (enable nist-curve-member-p ecurve::pointp
                                      ecurve::point-in-pxp-p
                                      ecurve::point-on-weierstrass-elliptic-curve-p
                                      swu-square swu-curve-rhs)))))

(local
 (defthm ci-d-legacy-map
   (let ((q (swu-map u *ci-d-p* *ci-d-a* *ci-d-b* *ci-d-z* *ci-d-root*)))
     (nist-curve-member-p q *ci-d-p* *ci-d-a* *ci-d-b*))
   :hints (("Goal"
            :use (:instance ci-d-affine256
                   (x (car (swu-map u *ci-d-p* *ci-d-a* *ci-d-b* *ci-d-z* *ci-d-root*)))
                   (y (cdr (swu-map u *ci-d-p* *ci-d-a* *ci-d-b* *ci-d-z* *ci-d-root*))))
            :in-theory (enable swu-map-satisfies-curve-equation)))))

(defthm ci-d-map256-member
  (nist-curve-member-p (ci-d-map256 block) *ci-d-p* *ci-d-a* *ci-d-b*)
  :hints (("Goal" :in-theory (enable ci-d-map256))))

(defund ci-d-raw256 (msg dst)
  (declare (xargs :guard t
                  :guard-hints
                  (("Goal" :use ((:instance ci-d-map256-member
                                  (block (take 48 (r2ps-expand-message-xmd :sha256 msg dst 96))))
                                 (:instance ci-d-map256-member
                                  (block (nthcdr 48 (r2ps-expand-message-xmd :sha256 msg dst 96)))))
                    :in-theory (e/d (nist-curve-member-p)
                                    (ci-d-map256-member r2ps-xmd-inputp
                                     r2ps-expand-message-xmd))))))
  (if (r2ps-xmd-inputp :sha256 msg dst 96)
      (let ((bytes (r2ps-expand-message-xmd :sha256 msg dst 96)))
        (ecurve::curve-group-+ (ci-d-map256 (ec-call (take 48 bytes)))
                               (ci-d-map256 (ec-call (nthcdr 48 bytes)))
                               *ci-d-p* *ci-d-a* *ci-d-b*))
    :invalid))

(defthm ci-d-raw256-member
  (implies (r2ps-xmd-inputp :sha256 msg dst 96)
           (nist-curve-member-p (ci-d-raw256 msg dst) *ci-d-p* *ci-d-a* *ci-d-b*))
  :hints (("Goal" :use ((:instance ci-d-map256-member
                         (block (take 48 (r2ps-expand-message-xmd :sha256 msg dst 96))))
                        (:instance ci-d-map256-member
                         (block (nthcdr 48 (r2ps-expand-message-xmd :sha256 msg dst 96)))))
           :in-theory (e/d (nist-curve-member-p ci-d-raw256)
                           (ci-d-map256-member r2ps-xmd-inputp r2ps-expand-message-xmd)))))

; D769 fixes the DST. P-256's effective cofactor is one. The other
; specializations include the cofactor step in the attachment book.
(defund ci-d-raw (suite msg)
  (declare (xargs :guard t))
  (let ((dst (ci-d-dst suite)))
    (case suite
      (:s256 (ci-d-raw256 msg dst))
      (:s384 (p384-hash-to-curve msg dst))
      (:s521 (p521-hash-to-curve msg dst))
      (otherwise :invalid))))

(defund ci-d-domain (suite msg)
  (declare (xargs :guard t))
  (let ((dst (ci-d-dst suite)))
    (case suite
      (:s256 (r2ps-xmd-inputp :sha256 msg dst 96))
      (:s384 (r2ps-h2c-inputp :p384 msg dst))
      (:s521 (r2ps-h2c-inputp :p521 msg dst))
      (otherwise nil))))

(defund ci-d-member (suite point)
  (declare (xargs :guard t))
  (case suite
    (:s256 (nist-curve-member-p point *ci-d-p* *ci-d-a* *ci-d-b*))
    (:s384 (p384-curve-member-p point))
    (:s521 (p521-curve-member-p point))
    (otherwise nil)))

(defthm ci-d-raw-member
  (implies (ci-d-domain suite msg)
           (ci-d-member suite (ci-d-raw suite msg)))
  :hints (("Goal" :in-theory (e/d (ci-d-domain ci-d-member ci-d-raw)
                                 (r2ps-xmd-inputp r2ps-h2c-inputp)))))

(defund ci-d-h2c-exec (suite msg)
  (declare (xargs :guard t))
  (if (ci-d-domain suite msg)
      (let ((p (ci-d-raw suite msg))) (if (consp p) p :invalid))
    :invalid))

(encapsulate
 (((ci-d-h2c * *) => * :formals (suite msg) :guard t))
 (local (defun ci-d-h2c (suite msg)
          (declare (xargs :guard t))
          (ci-d-h2c-exec suite msg)))
 (defthmd ci-d-h2c-contract
   (equal (ci-d-h2c suite msg)
          (if (and (ci-d-domain suite msg) (consp (ci-d-raw suite msg)))
              (ci-d-raw suite msg)
            :invalid))
   :hints (("Goal" :in-theory (enable ci-d-h2c-exec)))))

(defthm ci-d-h2c-result
  (let ((p (ci-d-h2c suite msg)))
    (if (and (ci-d-domain suite msg) (consp (ci-d-raw suite msg)))
        (and (consp p) (ci-d-member suite p) (equal p (ci-d-raw suite msg)))
      (equal p :invalid)))
  :hints (("Goal" :in-theory (enable ci-d-h2c-contract)))
  :rule-classes nil)

(defthm ci-d-h2c-instance
  (let ((p (ci-d-h2c-exec suite msg)))
    (if (and (ci-d-domain suite msg) (consp (ci-d-raw suite msg)))
        (and (consp p) (ci-d-member suite p) (equal p (ci-d-raw suite msg)))
      (equal p :invalid)))
  :hints (("Goal" :use (:functional-instance ci-d-h2c-result
                        (ci-d-h2c ci-d-h2c-exec))
           :in-theory (enable ci-d-h2c-exec)))
  :rule-classes nil)
