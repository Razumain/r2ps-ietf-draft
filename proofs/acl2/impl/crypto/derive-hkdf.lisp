; W7.1. R2PS derivations at draft 0d6f046, D190-196, D505-509,
; D650-659 and D769-773. All inputs are octet lists after decoding.
; The caller supplies the authenticated suite, exact UTF-8 bytes, verified
; OPAQUE session key or padded affine x from successful agreement, and
; the decoded finalize nonce. No key provenance follows from the lengths.
(in-package "ACL2")
(include-book "../../attachments/pkg1/kdf/hkdf")
(include-book "../../attachments/pkg5/expand-message-xmd")
(include-book "../../attachments/pkg5/rfc9380-test-support")
(include-book "../../wire/pkg2/lp-fields")

(defun ci-d-hash (suite)
  (declare (xargs :guard t))
  (case suite (:s256 :sha256) (:s384 :sha384) (:s521 :sha512) (otherwise nil)))

(defun ci-d-width (suite)
  (declare (xargs :guard t))
  (case suite (:s256 32) (:s384 48) (:s521 66) (otherwise 0)))

; Every list of fields below is nonempty. The LP codec checks the
; four-byte lengths before encoding, including the nested Context.
(defund ci-d-lp (fields)
  (declare (xargs :guard t))
  (and (r2ps-lp-field-listp fields) (r2ps-lp-concat fields)))

(defthm ci-d-lp-layout
  (implies (ci-d-lp fields)
           (equal (r2ps-lp-parse-fields (ci-d-lp fields)) (mv t fields)))
  :hints (("Goal" :in-theory (enable ci-d-lp)))
  :rule-classes nil)

(defund ci-d-context (suite ctx)
  (declare (xargs :guard t))
  (and (member-eq suite '(:s384 :s521))
       (ci-d-lp (list (r2ps-kat-ascii "R2PS-1.0-opaque")
                      (r2ps-kat-ascii (if (eq suite :s384) "S384" "S521"))
                      ctx))))

(defund ci-d-opaque-info (suite ctx cid sid)
  (declare (xargs :guard t))
  (let ((context (ci-d-context suite ctx)))
    (and context
         (ci-d-lp (list (r2ps-kat-ascii "R2PS-1.0-opaque-cek")
                        context cid ctx sid)))))

(defun ci-d-epub (suite bytes)
  (declare (xargs :guard t))
  (and (ci-d-hash suite) (consp bytes) (equal (car bytes) 4)
       (equal (len bytes) (+ 1 (* 2 (ci-d-width suite))))))

; D653-659. A present empty task differs from :absent. Each signature
; is the exact assertion signature, not a JOSE transcoding.
(defund ci-d-fido-transcript (suite ctx cid sid cp sp task sig)
  (declare (xargs :guard t))
  (and (ci-d-epub suite cp) (ci-d-epub suite sp) (consp sig)
       (ci-d-lp (list (r2ps-kat-ascii "fido2") ctx cid sid cp sp
                      (if (eq task :absent) '(0) (cons 1 task)) sig))))

(defund ci-d-fido-info (suite ctx cid sid cp sp task sig)
  (declare (xargs :guard t))
  (let ((bytes (ci-d-fido-transcript suite ctx cid sid cp sp task sig)))
    (and bytes
         (append (r2ps-kat-ascii "r2ps-2fa_authentication-fido2")
                 (r2ps-xmd-hash (ci-d-hash suite) bytes)))))

; Bound variable HMAC key lengths and check both byte domains. The
; largest info value uses finitely many individually LP-bounded fields.
(defund ci-d-input-p (hash salt ikm info size)
  (declare (xargs :guard t))
  (and (r2ps-hkdf-hash-p hash)
       (r2ps-hkdf-bytes-p salt) (<= 16 (len salt)) (< (len salt) (expt 2 61))
       (r2ps-hkdf-bytes-p ikm) (equal (len ikm) size)
       (consp info) (r2ps-hkdf-bytes-p info)))

(defund ci-d-run (hash salt ikm info size)
  (declare (xargs :guard t :guard-hints (("Goal" :in-theory (enable ci-d-input-p)))))
  (if (ci-d-input-p hash salt ikm info size)
      (r2ps-hkdf-expand hash (r2ps-hkdf-extract hash salt ikm) info 32)
    :invalid))

(local
 (defthm ci-d-byte-bridge
   (implies (and (true-listp xs) (all-unsigned-byte-p 8 xs))
            (r2ps-hkdf-bytes-p xs))
   :hints (("Goal" :induct (len xs) :in-theory (enable all-unsigned-byte-p)))))

(local
 (defthm ci-d-mac-bytes
   (r2ps-hkdf-bytes-p (r2ps-hkdf-mac hash key msg))
   :hints (("Goal" :in-theory (enable r2ps-hkdf-mac)))))

(local
 (defthm ci-d-take-bytes
   (implies (and (r2ps-hkdf-bytes-p xs) (natp n) (<= n (len xs)))
            (r2ps-hkdf-bytes-p (take n xs)))
   :hints (("Goal" :induct (take n xs)))))

(local
 (defthm ci-d-cat-bytes
   (implies (and (r2ps-hkdf-bytes-p xs) (r2ps-hkdf-bytes-p ys))
            (r2ps-hkdf-bytes-p (append xs ys)))
   :hints (("Goal" :induct (len xs) :in-theory (disable ci-d-byte-bridge)))))

(local
 (defthm ci-d-blocks-bytes
   (r2ps-hkdf-bytes-p (r2ps-hkdf-blocks hash prk info prev index count))
   :hints (("Goal" :induct (r2ps-hkdf-blocks hash prk info prev index count)
            :in-theory (disable ci-d-byte-bridge)))))

(defthm ci-d-run-32
  (implies (ci-d-input-p hash salt ikm info size)
           (and (r2ps-hkdf-bytes-p (ci-d-run hash salt ikm info size))
                (equal (len (ci-d-run hash salt ikm info size)) 32)))
  :hints (("Goal" :in-theory (e/d (ci-d-input-p ci-d-run)
                                 (r2ps-hkdf-mac ci-d-byte-bridge)))))

(defthm ci-d-run-invalid
  (implies (not (ci-d-input-p hash salt ikm info size))
           (equal (ci-d-run hash salt ikm info size) :invalid))
  :hints (("Goal" :in-theory (enable ci-d-run))))

(local (in-theory (disable ci-d-hash ci-d-width r2ps-hkdf-size ci-d-byte-bridge)))

(defund ci-d-de-exec (suite ikm ctx cid)
  (declare (xargs :guard t))
  (ci-d-run (ci-d-hash suite)
                    (repeat (r2ps-hkdf-size (ci-d-hash suite)) 0)
                    ikm (ci-d-lp (list ctx cid)) (ci-d-width suite)))

(encapsulate
 (((ci-d-de * * * *) => * :formals (suite ikm ctx cid) :guard t))
 (local (defun ci-d-de (suite ikm ctx cid)
          (declare (xargs :guard t))
          (ci-d-de-exec suite ikm ctx cid)))
 (defthmd ci-d-de-contract
   (equal (ci-d-de suite ikm ctx cid)
          (ci-d-run (ci-d-hash suite)
                    (repeat (r2ps-hkdf-size (ci-d-hash suite)) 0)
                    ikm (ci-d-lp (list ctx cid)) (ci-d-width suite)))
   :hints (("Goal" :in-theory (enable ci-d-de-exec)))))

(defthm ci-d-de-result
  (let ((out (ci-d-de suite ikm ctx cid)))
    (if (ci-d-input-p (ci-d-hash suite)
                    (repeat (r2ps-hkdf-size (ci-d-hash suite)) 0)
                    ikm (ci-d-lp (list ctx cid)) (ci-d-width suite))
        (and (r2ps-hkdf-bytes-p out) (equal (len out) 32))
      (equal out :invalid)))
  :rule-classes nil
  :hints (("Goal" :in-theory (enable ci-d-de-contract))))

(defthm ci-d-de-instance
  (let ((out (ci-d-de-exec suite ikm ctx cid)))
    (if (ci-d-input-p (ci-d-hash suite)
                    (repeat (r2ps-hkdf-size (ci-d-hash suite)) 0)
                    ikm (ci-d-lp (list ctx cid)) (ci-d-width suite))
        (and (r2ps-hkdf-bytes-p out) (equal (len out) 32))
      (equal out :invalid)))
  :rule-classes nil
  :hints (("Goal" :use (:functional-instance ci-d-de-result
                        (ci-d-de ci-d-de-exec))
           :in-theory (enable ci-d-de-exec))))

(defund ci-d-opaque-exec (suite session-key nonce ctx cid sid)
  (declare (xargs :guard t))
  (ci-d-run (ci-d-hash suite) nonce session-key
                    (ci-d-opaque-info suite ctx cid sid)
                    (r2ps-hkdf-size (ci-d-hash suite))))

(encapsulate
 (((ci-d-opaque * * * * * *) => * :formals (suite session-key nonce ctx cid sid) :guard t))
 (local (defun ci-d-opaque (suite session-key nonce ctx cid sid)
          (declare (xargs :guard t))
          (ci-d-opaque-exec suite session-key nonce ctx cid sid)))
 (defthmd ci-d-opaque-contract
   (equal (ci-d-opaque suite session-key nonce ctx cid sid)
          (ci-d-run (ci-d-hash suite) nonce session-key
                    (ci-d-opaque-info suite ctx cid sid)
                    (r2ps-hkdf-size (ci-d-hash suite))))
   :hints (("Goal" :in-theory (enable ci-d-opaque-exec)))))

(defthm ci-d-opaque-result
  (let ((out (ci-d-opaque suite session-key nonce ctx cid sid)))
    (if (ci-d-input-p (ci-d-hash suite) nonce session-key
                    (ci-d-opaque-info suite ctx cid sid)
                    (r2ps-hkdf-size (ci-d-hash suite)))
        (and (r2ps-hkdf-bytes-p out) (equal (len out) 32))
      (equal out :invalid)))
  :rule-classes nil
  :hints (("Goal" :in-theory (enable ci-d-opaque-contract))))

(defthm ci-d-opaque-instance
  (let ((out (ci-d-opaque-exec suite session-key nonce ctx cid sid)))
    (if (ci-d-input-p (ci-d-hash suite) nonce session-key
                    (ci-d-opaque-info suite ctx cid sid)
                    (r2ps-hkdf-size (ci-d-hash suite)))
        (and (r2ps-hkdf-bytes-p out) (equal (len out) 32))
      (equal out :invalid)))
  :rule-classes nil
  :hints (("Goal" :use (:functional-instance ci-d-opaque-result
                        (ci-d-opaque ci-d-opaque-exec))
           :in-theory (enable ci-d-opaque-exec))))

(defund ci-d-fido-exec (suite ikm nonce ctx cid sid cp sp task sig)
  (declare (xargs :guard t))
  (ci-d-run (ci-d-hash suite) nonce ikm
                    (ci-d-fido-info suite ctx cid sid cp sp task sig)
                    (ci-d-width suite)))

(encapsulate
 (((ci-d-fido * * * * * * * * * *) => * :formals (suite ikm nonce ctx cid sid cp sp task sig) :guard t))
 (local (defun ci-d-fido (suite ikm nonce ctx cid sid cp sp task sig)
          (declare (xargs :guard t))
          (ci-d-fido-exec suite ikm nonce ctx cid sid cp sp task sig)))
 (defthmd ci-d-fido-contract
   (equal (ci-d-fido suite ikm nonce ctx cid sid cp sp task sig)
          (ci-d-run (ci-d-hash suite) nonce ikm
                    (ci-d-fido-info suite ctx cid sid cp sp task sig)
                    (ci-d-width suite)))
   :hints (("Goal" :in-theory (enable ci-d-fido-exec)))))

(defthm ci-d-fido-result
  (let ((out (ci-d-fido suite ikm nonce ctx cid sid cp sp task sig)))
    (if (ci-d-input-p (ci-d-hash suite) nonce ikm
                    (ci-d-fido-info suite ctx cid sid cp sp task sig)
                    (ci-d-width suite))
        (and (r2ps-hkdf-bytes-p out) (equal (len out) 32))
      (equal out :invalid)))
  :rule-classes nil
  :hints (("Goal" :in-theory (enable ci-d-fido-contract))))

(defthm ci-d-fido-instance
  (let ((out (ci-d-fido-exec suite ikm nonce ctx cid sid cp sp task sig)))
    (if (ci-d-input-p (ci-d-hash suite) nonce ikm
                    (ci-d-fido-info suite ctx cid sid cp sp task sig)
                    (ci-d-width suite))
        (and (r2ps-hkdf-bytes-p out) (equal (len out) 32))
      (equal out :invalid)))
  :rule-classes nil
  :hints (("Goal" :use (:functional-instance ci-d-fido-result
                        (ci-d-fido ci-d-fido-exec))
           :in-theory (enable ci-d-fido-exec))))
