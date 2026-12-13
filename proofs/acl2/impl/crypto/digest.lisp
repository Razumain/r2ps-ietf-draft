;; C2 / the hash constructor used for jwe_hash. Both directions.
;; B1 supplies the exact ASCII octets before the first period as AAD.
(in-package "ACL2")
(include-book "../../wire/pkg7/jwe-hash")

(defund ci-hash-exec (wire)
  (declare (xargs :guard t))
  (and (stringp wire) (r2ps-jwe-digest wire)))

(defthm ci-hash-exact-exec
  (equal (ci-hash-exec w)
         (and (stringp w)
              (<= (len (r2ps-jwe-aad w)) sha2::*sha-256-max-message-bytes*)
              (sha2::sha-256-bytes (r2ps-jwe-aad w))))
  :hints (("Goal" :in-theory (enable ci-hash-exec r2ps-jwe-digest)))
  :rule-classes nil)

(encapsulate
 (((ci-hash *) => *))
 (local (defun ci-hash (w) (ci-hash-exec w)))
 (defthm ci-hash-exact
   (equal (ci-hash w)
          (and (stringp w)
               (<= (len (r2ps-jwe-aad w)) sha2::*sha-256-max-message-bytes*)
               (sha2::sha-256-bytes (r2ps-jwe-aad w))))
   :hints (("Goal" :use ci-hash-exact-exec))
   :rule-classes nil))

(defthm ci-hash-wire
  (implies (and (stringp w)
                (<= (len (r2ps-jwe-aad w)) sha2::*sha-256-max-message-bytes*))
           (and (equal (len (ci-hash w)) 32)
                (unsigned-byte-listp 8 (ci-hash w))
                (equal (r2ps-base64-encode (str::implode (nats=>chars (ci-hash w))))
                       (r2ps-jwe-hash w))))
  :hints (("Goal" :use (ci-hash-exact (:instance r2ps-jwe-digest-size (wire w)))
           :in-theory (e/d (r2ps-jwe-digest r2ps-jwe-hash)
                           (r2ps-base64-encode r2ps-jwe-digest-size))))
  :rule-classes nil)

(defthm ci-hash-attached
  (implies (and (stringp w)
                (<= (len (r2ps-jwe-aad w)) sha2::*sha-256-max-message-bytes*))
           (and (equal (len (ci-hash-exec w)) 32)
                (unsigned-byte-listp 8 (ci-hash-exec w))
                (equal (r2ps-base64-encode (str::implode (nats=>chars (ci-hash-exec w))))
                       (r2ps-jwe-hash w))))
  :hints (("Goal" :in-theory (enable ci-hash-exec r2ps-jwe-digest)
           :use ((:functional-instance ci-hash-wire (ci-hash ci-hash-exec))
                         ci-hash-exact-exec)))
  :rule-classes nil)

(defund ci-bind-exec (w)
  (declare (xargs :guard t))
  (let ((bytes (ci-hash-exec w)))
    (and (unsigned-byte-listp 8 bytes) (equal (len bytes) 32)
         (r2ps-base64-encode (str::implode (nats=>chars bytes))))))

(defthm ci-bind-received
  (implies (and (r2ps-direct-jwe-p w) (stringp w)
                (<= (len (r2ps-jwe-aad w)) sha2::*sha-256-max-message-bytes*))
           (iff (r2ps-check-jwe-hash w claimed)
                (equal claimed (ci-bind-exec w))))
  :hints (("Goal" :use (ci-hash-attached (:instance r2ps-jwe-hash-standard-base64 (wire w)))
           :in-theory (e/d (ci-bind-exec r2ps-check-jwe-hash)
                           (r2ps-base64-encode r2ps-direct-jwe-p r2ps-jwe-hash-standard-base64 r2ps-base64-decode))))
  :rule-classes nil)
