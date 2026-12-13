;; W7.1. Bind B3/B4 to actual octets in W6.6. A trusted route supplies
;; the resolved signer pk and CEK. No registration lookup or service effects.
(in-package "ACL2")
(include-book "aead")
(include-book "digest")
(include-book "jws")
(include-book "../../wire/pkg12/receive")
(include-book "../../wire/pkg12/facts")

(defund ci-text (xs)
  (declare (xargs :guard t))
  (and (unsigned-byte-listp 8 xs) (str::implode (nats=>chars xs))))

(defund ci-bytes (text)
  (declare (xargs :guard t))
  (and (stringp text) (chars=>nats (str::explode text))))

(defthm ci-octets-back
  (implies (unsigned-byte-listp 8 xs)
           (equal (ci-bytes (ci-text xs)) xs))
  :hints (("Goal" :in-theory (enable ci-text ci-bytes))))

(defund ci-jws-exec (role alg sk header payload)
  (declare (xargs :guard t))
  (and (stringp header) (stringp payload)
       (let* ((body (wp-print (list header payload "")))
              (sig (ci-j-sign-exec role alg (r2ps-jws-signing-input body) sk)))
         (and sig (wp-print (list header payload (ci-text sig)))))))

(defund ci-wrap-exec (key iv header inner)
  (declare (xargs :guard t))
  (and (stringp header) (stringp inner)
       (let ((box (ci-seal-exec key iv (ci-bytes (r2ps-base64url-encode header))
                                (ci-bytes inner))))
         (and (consp box)
              (wp-print (list header "" (ci-text iv) (ci-text (car box))
                              (ci-text (cdr box))))))))

;; wp-envelope-error is evaluated before release to this adapter.
(defund ci-decrypt-exec (key wire)
  (declare (xargs :guard t))
  (and (stringp wire)
       (let* ((xs (wp-read :jwe wire))
              (out (ci-open-exec key (ci-bytes (wp-at 2 xs)) (r2ps-jwe-aad wire)
                                 (ci-bytes (wp-at 3 xs)) (ci-bytes (wp-at 4 xs)))))
         (and (consp out) (eq (car out) :opened) (ci-text (cdr out))))))

(defund ci-verify-inner (cfg role pk inner)
  (declare (xargs :guard t))
  (and (if (eq (wp-dir cfg) :request)
           (or (eq role :csk) (eq role :device))
         (eq role :ssk))
       (not (wp-signature-error cfg inner))
       (ci-j-verify-exec role (wp-alg cfg) (r2ps-jws-signing-input inner)
                         pk (ci-bytes (wp-at 2 (wp-read :jws inner))))))

;; W6.7 still supplies verifier evidence on the two external ceremony types.
(defund ci-receive (prior ticket cfg role pk key wire verifier)
  (declare (xargs :guard t))
  (let* ((err (wp-envelope-error cfg wire))
         (inner (and (not err) (ci-decrypt-exec key wire))))
    (cond (err (list :reject err prior))
          ((not inner) (list :reject :opening prior))
          ((not (ci-verify-inner cfg role pk inner)) (list :reject :signature prior))
          ((not (equal (wp-get "jwe_hash" (wp-payload inner)) (ci-bind-exec wire)))
           (list :reject :header-digest prior))
          (t (wp-receive prior ticket cfg wire (wp-opened ticket cfg wire inner)
                         (wp-signed ticket cfg wire inner) verifier)))))

(defthm ci-receive-evidence
  (let* ((out (ci-receive prior ticket cfg role pk key wire verifier))
         (i (ci-decrypt-exec key wire)))
    (implies (equal (car out) :parsed)
             (and i (not (wp-envelope-error cfg wire))
                  (ci-verify-inner cfg role pk i)
                  (equal (wp-get "jwe_hash" (wp-payload i)) (ci-bind-exec wire))
                  (equal out (wp-receive prior ticket cfg wire (wp-opened ticket cfg wire i)
                                         (wp-signed ticket cfg wire i) verifier)))))
  :hints (("Goal" :in-theory (enable ci-receive)))
  :rule-classes nil)

(local
 (defthm ci-opening-inner
   (equal (wp-at 4 (wp-opened ticket cfg wire i)) i)
   :hints (("Goal" :in-theory (enable wp-at wp-opened)))))

(defthm ci-receive-typed
  (let ((out (ci-receive prior ticket cfg role pk key wire verifier)))
    (and (equal (caddr out) prior)
         (implies (equal (car out) :parsed)
                  (and (wp-message-p cfg (cadr out))
                       (equal (wp-gamma (cadr out))
                              (list wire (ci-decrypt-exec key wire)))))))
  :hints (("Goal" :in-theory (enable ci-receive)
           :use ((:instance wp-total-post-state (outer wire)
                            (opening (wp-opened ticket cfg wire (ci-decrypt-exec key wire)))
                            (signature (wp-signed ticket cfg wire (ci-decrypt-exec key wire)))))))
  :rule-classes nil)
