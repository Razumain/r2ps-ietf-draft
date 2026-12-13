; W7.1. Raw JWS signing input and the success-only provider contract.
; Role and algorithm are trusted inputs, not inferred from wire fields.
; :device denotes a device-managed CSK. Only that role admits ES256.
(in-package "ACL2")
(include-book "jws-device")

(defund ci-j-allowed-p (role alg)
  (declare (xargs :guard t))
  (and (or (equal role :csk) (equal role :ssk) (equal role :device))
       (or (equal alg "ES384") (equal alg "ES512")
           (and (equal role :device) (equal alg "ES256")))))

(defund ci-j-curve (alg)
  (declare (xargs :guard t))
  (cond ((equal alg "ES384") :p384)
        ((equal alg "ES512") :p521)
        (t nil)))

; Supply the two original encoded segments joined by byte 46. Append an
; empty third segment only to reuse pkg7's canonical base64url parser.
; The protected header, schema and registered key lookup belong upstream.
(defund ci-j-input-p (alg msg)
  (declare (xargs :guard t))
  (and (unsigned-byte-listp 8 msg)
       (if (equal alg "ES256")
           (<= (len msg) sha2::*sha-256-max-message-bytes*)
         (r2ps-ecdsa-message-p msg))
       (let* ((wire (concatenate 'string (str::implode (nats=>chars msg)) "."))
              (parts (r2ps-compact-parse :jws wire)))
         (and (consp parts) (consp (cdr parts))
              (consp (car parts)) (consp (cadr parts))
              (equal msg (r2ps-jws-signing-input wire))))))

; Raw r || s only. Require byte count and two positive in-range scalars.
(defund ci-j-raw-p (alg sig)
  (declare (xargs :guard t))
  (and (unsigned-byte-listp 8 sig)
       (equal (len sig) (wp-h-signature-width alg))
       (if (equal alg "ES256")
           (consp (ci-j-device-pair sig))
         (consp (r2ps-ecdsa-raw-decode sig (ci-j-curve alg))))))

; P-256 has no private-key signer here. Its handle is an explicit
; (:device-supplied public-point raw-signature) response from the device.
(defund ci-j-device-reply-p (sk)
  (declare (xargs :guard t))
  (and (consp sk) (equal (car sk) :device-supplied)
       (consp (cdr sk)) (consp (cddr sk)) (not (cdddr sk))
       (ci-j-device-point-p (cadr sk))
       (ci-j-raw-p "ES256" (caddr sk))))

(defund ci-j-regular-p (role alg msg sk)
  (declare (xargs :guard t))
  (and (ci-j-allowed-p role alg) (ci-j-input-p alg msg)
       (if (equal alg "ES256")
           (ci-j-device-reply-p sk)
         (and (r2ps-ec-curve-p (ci-j-curve alg))
              (r2ps-ec-private-scalar-p sk (ci-j-curve alg))))))

(defund ci-j-public-exec (role alg sk)
  (declare (xargs :guard t
                  :guard-hints (("Goal" :in-theory (enable ci-j-device-reply-p)))))
  (and (ci-j-allowed-p role alg)
       (if (equal alg "ES256")
           (and (ci-j-device-reply-p sk) (cadr sk))
         (r2ps-ec-public-key sk (ci-j-curve alg)))))

(defund ci-j-verify-exec (role alg msg pk sig)
  (declare (xargs :guard t))
  (and (ci-j-allowed-p role alg)
       (ci-j-input-p alg msg)
       (ci-j-raw-p alg sig)
       (if (equal alg "ES256")
           (ci-j-device-verify msg pk sig)
         (r2ps-ecdsa-verify msg pk sig (ci-j-curve alg)))))

; pkg4 direct signing is deterministic, with bounded nonce search. On
; P-256 return the supplied bytes only after a successful local check.
(defund ci-j-sign-exec (role alg msg sk)
  (declare (xargs :guard t
                  :guard-hints (("Goal" :in-theory (enable ci-j-regular-p
                                                          ci-j-device-reply-p)))))
  (and (ci-j-regular-p role alg msg sk)
       (if (equal alg "ES256")
           (let ((sig (caddr sk)))
             (and (ci-j-verify-exec role alg msg (ci-j-public-exec role alg sk) sig)
                  sig))
         (let ((sig (r2ps-ecdsa-sign-direct msg sk (ci-j-curve alg))))
           (and (ci-j-raw-p alg sig) sig)))))

(defthm ci-j-exec-sign-domain
  (let ((sig (ci-j-sign-exec role alg msg sk)))
    (implies sig (and (ci-j-regular-p role alg msg sk)
                      (ci-j-raw-p alg sig))))
  :hints (("Goal" :in-theory (enable ci-j-sign-exec ci-j-verify-exec)))
  :rule-classes nil)

(defthm ci-j-exec-verify-domain
  (implies (ci-j-verify-exec role alg msg pk sig)
           (and (ci-j-allowed-p role alg)
                (ci-j-input-p alg msg)
                (ci-j-raw-p alg sig)))
  :hints (("Goal" :in-theory (enable ci-j-verify-exec)))
  :rule-classes nil)

; The P-384/P-521 branch uses pkg4's direct theorem, not a signer that
; tests verification. On P-256 the result follows from the reply check.
(defthm ci-j-exec-sign-verifies
  (let ((sig (ci-j-sign-exec role alg msg sk)))
    (implies (and (ci-j-regular-p role alg msg sk) sig)
             (ci-j-verify-exec role alg msg (ci-j-public-exec role alg sk) sig)))
  :hints (("Goal" :cases ((equal alg "ES256"))
           :in-theory (enable ci-j-sign-exec ci-j-regular-p
                              ci-j-public-exec ci-j-verify-exec))
          ("Subgoal 2"
           :use (:instance r2ps-ecdsa-sign-direct-verifies
                           (message msg) (private-key sk) (curve (ci-j-curve alg)))))
  :rule-classes nil)

; A successful direct signature already passes the format filter. This
; direction uses verification -> decoding -> raw width, independently
; of any precondition about the provider wrapper's return value.
(local
 (defthm ci-j-decoded-format
   (implies (r2ps-ecdsa-raw-decode sig curve)
            (and (consp (r2ps-ecdsa-raw-decode sig curve))
                 (unsigned-byte-listp 8 sig)
                 (equal (len sig) (* 2 (r2ps-ec-coordinate-bytes curve)))))
   :hints (("Goal" :in-theory (enable r2ps-ecdsa-raw-decode)))
   :rule-classes nil))

(local
 (defthm ci-j-direct-format
   (let ((sig (r2ps-ecdsa-sign-direct msg sk curve)))
     (implies sig
              (and (consp (r2ps-ecdsa-raw-decode sig curve))
                   (unsigned-byte-listp 8 sig)
                   (equal (len sig) (* 2 (r2ps-ec-coordinate-bytes curve))))))
   :hints (("Goal" :use ((:instance r2ps-ecdsa-sign-direct-verifies
                                    (message msg) (private-key sk))
                          (:instance ci-j-decoded-format
                                     (sig (r2ps-ecdsa-sign-direct msg sk curve))))
            :in-theory (e/d (r2ps-ecdsa-verify) (r2ps-ecdsa-sign-direct-verifies))))
   :rule-classes nil))

(defthm ci-j-standard-direct
  (implies (and (ci-j-regular-p role alg msg sk) (not (equal alg "ES256")))
           (equal (ci-j-sign-exec role alg msg sk)
                  (r2ps-ecdsa-sign-direct msg sk (ci-j-curve alg))))
  :hints (("Goal" :use (:instance ci-j-direct-format (curve (ci-j-curve alg)))
           :in-theory (enable ci-j-sign-exec ci-j-regular-p ci-j-allowed-p
                              ci-j-raw-p ci-j-curve wp-h-signature-width)))
  :rule-classes nil)

; Success-only interface. The local witnesses are the executable books
; above. No premise asserts availability or any computational property.
(encapsulate
 (((ci-j-sign * * * *) => *)
  ((ci-j-verify * * * * *) => *))
 (local (defun ci-j-sign (role alg msg sk)
          (ci-j-sign-exec role alg msg sk)))
 (local (defun ci-j-verify (role alg msg pk sig)
          (ci-j-verify-exec role alg msg pk sig)))

 (defthm ci-j-sign-domain
   (let ((sig (ci-j-sign role alg msg sk)))
     (implies sig (and (ci-j-regular-p role alg msg sk)
                       (ci-j-raw-p alg sig))))
   :hints (("Goal" :use ci-j-exec-sign-domain))
   :rule-classes nil)

 (defthm ci-j-verify-domain
   (implies (ci-j-verify role alg msg pk sig)
            (and (ci-j-allowed-p role alg)
                 (ci-j-input-p alg msg)
                 (ci-j-raw-p alg sig)))
   :hints (("Goal" :use ci-j-exec-verify-domain))
   :rule-classes nil)

 (defthm ci-j-sign-verifies
   (let ((sig (ci-j-sign role alg msg sk)))
     (implies (and (ci-j-regular-p role alg msg sk) sig)
              (ci-j-verify role alg msg (ci-j-public-exec role alg sk) sig)))
   :hints (("Goal" :use ci-j-exec-sign-verifies))
   :rule-classes nil))

(defthm ci-j-honest-success
  (let ((sig (ci-j-sign role alg msg sk)))
    (implies sig
             (and (ci-j-regular-p role alg msg sk)
                  (ci-j-raw-p alg sig)
                  (unsigned-byte-listp 8 sig)
                  (equal (len sig) (wp-h-signature-width alg))
                  (ci-j-verify role alg msg (ci-j-public-exec role alg sk) sig))))
  :hints (("Goal" :use (ci-j-sign-domain ci-j-sign-verifies)
           :in-theory (enable ci-j-raw-p)))
  :rule-classes nil)

(defthm ci-j-invalid-profile
  (implies (not (ci-j-allowed-p role alg))
           (and (not (ci-j-sign role alg msg sk))
                (not (ci-j-verify role alg msg pk sig))))
  :hints (("Goal" :use (ci-j-sign-domain ci-j-verify-domain)
           :in-theory (enable ci-j-regular-p)))
  :rule-classes nil)

(defthm ci-j-exec-honest-success
  (let ((sig (ci-j-sign-exec role alg msg sk)))
    (implies sig
             (and (ci-j-regular-p role alg msg sk)
                  (ci-j-raw-p alg sig)
                  (unsigned-byte-listp 8 sig)
                  (equal (len sig) (wp-h-signature-width alg))
                  (ci-j-verify-exec role alg msg (ci-j-public-exec role alg sk) sig))))
  :hints (("Goal" :use (:functional-instance ci-j-honest-success
                         (ci-j-sign ci-j-sign-exec) (ci-j-verify ci-j-verify-exec))
           :in-theory (enable ci-j-sign-exec ci-j-verify-exec
                              ci-j-public-exec ci-j-regular-p)))
  :rule-classes nil)

(defthm ci-j-no-server-es256
  (and (not (ci-j-sign-exec :ssk "ES256" msg sk))
       (not (ci-j-verify-exec :ssk "ES256" msg pk sig)))
  :hints (("Goal" :use (:instance (:functional-instance ci-j-invalid-profile
                                    (ci-j-sign ci-j-sign-exec)
                                    (ci-j-verify ci-j-verify-exec))
                         (role :ssk) (alg "ES256"))))
  :rule-classes nil)
