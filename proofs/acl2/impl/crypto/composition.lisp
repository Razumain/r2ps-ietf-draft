;; C4. Compose the verified operations without taking a caller-asserted
;; x coordinate. The private scalar is supplied by the approved key role.
(in-package "ACL2")
(include-book "agreement-p256")
(include-book "derive-curve")
(include-book "derive-hkdf")
(include-book "aead")

(defund ci-device (suite d msg ctx cid)
  (declare (xargs :guard t))
  (if (and (r2ps-utf8p msg) (r2ps-utf8p ctx) (r2ps-utf8p cid))
      (let* ((p (ci-d-h2c-exec suite msg))
             (x (and (consp p) (ci-a-shared suite d p))))
        (if x (ci-d-de-exec suite x ctx cid) :invalid))
    :invalid))

(defthm ci-device-checked
  (let* ((out (ci-device suite d msg ctx cid))
         (p (ci-d-h2c-exec suite msg))
         (x (ci-a-shared suite d p)))
    (implies (not (equal out :invalid))
             (and (consp p) (ci-d-member suite p)
                  (byte-listp x) (equal (len x) (ci-a-width suite))
                  (equal (len out) 32) (r2ps-hkdf-bytes-p out))))
  :hints (("Goal" :use (ci-d-h2c-instance
                         (:instance ci-d-de-instance
                                    (ikm (ci-a-shared suite d (ci-d-h2c-exec suite msg))))
                         (:instance ci-a-shared-width
                                    (sk d) (peer (ci-d-h2c-exec suite msg))))
           :in-theory (e/d (ci-device)
                           (ci-a-width ci-d-width ci-d-hash r2ps-utf8p ci-a-shared-width))))
  :rule-classes nil)

;; The same ordered LP transcript is used at both endpoints. Derive
;; role-ordered point encodings from the actual agreement inputs.
(defund ci-point-bytes (suite p)
  (declare (xargs :guard t))
  (let ((n (ci-a-width suite)))
    (and (posp n) (consp p) (natp (car p)) (natp (cdr p))
         (cons 4 (append (unpackbv n 8 (car p)) (unpackbv n 8 (cdr p)))))))

(defund ci-session (suite role sk peer nonce ctx cid sid task sig)
  (declare (xargs :guard t))
  (let* ((z (ci-a-shared suite sk peer))
         (own (ci-point-bytes suite (ci-a-public suite sk)))
         (other (ci-point-bytes suite peer)))
    (if (and z own other (r2ps-utf8p ctx) (r2ps-utf8p cid) (r2ps-utf8p sid)
             (or (eq task :absent) (r2ps-utf8p task))
             (or (eq role :client) (eq role :server)))
        (ci-d-fido-exec suite z nonce ctx cid sid
                        (if (eq role :client) own other)
                        (if (eq role :client) other own) task sig)
      :invalid)))

(defund ci-scalars (suite a b)
  (declare (xargs :guard t))
  (if (eq suite :s256)
      (and (posp a) (< a *ci-a-n*) (posp b) (< b *ci-a-n*))
    (ci-a-pkg4-scalars suite a b)))

(defthm ci-both-agree
  (implies (ci-scalars suite a b)
           (and (equal (ci-a-shared suite a (ci-a-public suite b))
                       (ci-a-shared suite b (ci-a-public suite a)))
                (equal (ci-a-cek suite direction a (ci-a-public suite b) client context)
                       (ci-a-cek suite direction b (ci-a-public suite a) client context))))
  :hints (("Goal" :use (ci-a-shared-agrees ci-a-cek-agrees
                         ci-a-s256-shared-agrees ci-a-s256-cek-agrees)
           :in-theory (enable ci-scalars)))
  :rule-classes nil)

(defthm ci-session-endpoints
  (implies (ci-scalars suite a b)
           (equal (ci-session suite :client a (ci-a-public suite b) nonce ctx cid sid task sig)
                  (ci-session suite :server b (ci-a-public suite a) nonce ctx cid sid task sig)))
  :hints (("Goal" :use ci-both-agree
           :in-theory (e/d (ci-session) (r2ps-utf8p))))
  :rule-classes nil)

;; Functional part of dy-wrap on all three suites. Point, domain and CEK checks
;; still have to succeed. Neither authenticity nor secrecy is assumed.
(defthm ci-wrap-endpoints
  (let* ((k1 (ci-a-cek suite direction a (ci-a-public suite b) client context))
         (k2 (ci-a-cek suite direction b (ci-a-public suite a) client context))
         (box (ci-seal-exec k1 iv aad m)))
    (implies (and (ci-scalars suite a b) (ci-domain k1 iv aad m))
             (equal (ci-open-exec k2 iv aad (car box) (cdr box)) (cons :opened m))))
  :hints (("Goal" :use (ci-both-agree
                         (:instance ci-aead-attached
                                    (k (ci-a-cek suite direction a (ci-a-public suite b)
                                                 client context))))))
  :rule-classes nil)
