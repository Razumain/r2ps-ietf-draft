;; R2PS receiver boundary. Resolve a CEK only after the W6.6 header
;; checks. B0 owns trusted role bindings, freshness and key provenance.
(in-package "ACL2")
(include-book "bridge")
(include-book "agreement")
(include-book "derive-hkdf")

(defund ci-suite (curve)
  (declare (xargs :guard t))
  (cond ((equal curve "P-384") :s384)
        ((equal curve "P-521") :s521)
        ((equal curve "P-256") :s256)
        (t nil)))

(defund ci-coordinate (size text)
  (declare (xargs :guard t))
  (mv-let (ok value) (r2ps-base64url-decode text)
    (let ((xs (ci-bytes value)))
      (and ok (posp size) (equal (len xs) size) (integer-listp xs)
           (packbv size 8 xs)))))

(defund ci-ephemeral (cfg wire)
  (declare (xargs :guard t))
  (let* ((outer (wp-at 0 (r2ps-open-compact :jwe wire)))
         (epk (wp-get "epk" outer))
         (width (wp-h-coordinate-width (wp-curve cfg)))
         (x (ci-coordinate width (wp-get "x" epk)))
         (y (ci-coordinate width (wp-get "y" epk))))
    (and x y (cons x y))))

;; In 1FA material is the resolved recipient scalar. In 2FA material is
;; the already established CEK. Never interpret a scalar as a direct key.
(defund ci-resolve (cfg material wire)
  (declare (xargs :guard t))
  (and (not (wp-envelope-error cfg wire))
       (case (wp-mode cfg)
         (:1fa (ci-a-cek (ci-suite (wp-curve cfg)) (wp-dir cfg) material
                         (ci-ephemeral cfg wire)
                         (ci-bytes (wp-client cfg)) (ci-bytes (wp-ctx cfg))))
         (:2fa (and (unsigned-byte-listp 8 material) (equal (len material) 32)
                    material))
         (otherwise nil))))

(defund ci-process (prior ticket cfg role pk material wire verifier)
  (declare (xargs :guard t))
  (let ((key (ci-resolve cfg material wire)))
    (if key (ci-receive prior ticket cfg role pk key wire verifier)
      (list :reject (or (wp-envelope-error cfg wire) :key) prior))))

(defthm ci-direct-resolution
  (implies (and (equal (wp-mode cfg) :2fa) (ci-resolve cfg material wire))
           (and (equal (ci-resolve cfg material wire) material)
                (equal (len material) 32) (unsigned-byte-listp 8 material)))
  :hints (("Goal" :in-theory (enable ci-resolve)))
  :rule-classes nil)

(defthm ci-agreement-resolution
  (implies (and (equal (wp-mode cfg) :1fa) (ci-resolve cfg material wire))
           (and (not (wp-envelope-error cfg wire))
                (equal (ci-resolve cfg material wire)
                       (ci-a-cek (ci-suite (wp-curve cfg)) (wp-dir cfg) material
                                 (ci-ephemeral cfg wire) (ci-bytes (wp-client cfg))
                                 (ci-bytes (wp-ctx cfg))))))
  :hints (("Goal" :in-theory (enable ci-resolve)))
  :rule-classes nil)

(defthm ci-process-checked
  (let* ((out (ci-process prior ticket cfg role pk material wire verifier))
         (key (ci-resolve cfg material wire))
         (inner (ci-decrypt-exec key wire)))
    (and (equal (caddr out) prior)
         (implies (equal (car out) :parsed)
                  (and key inner (ci-verify-inner cfg role pk inner)
                       (equal (wp-get "jwe_hash" (wp-payload inner)) (ci-bind-exec wire))
                       (wp-message-p cfg (cadr out))
                       (equal (wp-gamma (cadr out)) (list wire inner))))))
  :hints (("Goal" :in-theory (enable ci-process)
           :use ((:instance ci-receive-evidence (key (ci-resolve cfg material wire)))
                 (:instance ci-receive-typed (key (ci-resolve cfg material wire))))))
  :rule-classes nil)
