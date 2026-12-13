;; W6.6 B1, B2, B2a/b and B4. Closed header profile of ded0c8c,
;; draft 0d6f046. Caller supplies trusted configuration for this receipt.
;; Only syntax and binding to those inputs are checked here. Validating
;; the point, resolving keys, opening the AEAD, verifying the signature
;; and checking the payload are separate obligations.
(in-package "ACL2")
(include-book "../pkg7/header")

(defund wp-h-get (key obj)
  (declare (xargs :guard t))
  (and (consp obj) (eq (car obj) :object)
       (consp (cdr obj)) (alistp (cadr obj))
       (cdr (assoc-equal key (cadr obj)))))

;; Compare decoded names as sets. No ordering requirement. pkg6 checks
;; uniqueness recursively before returning any object from the wire.
(defund wp-h-exact (keys obj)
  (declare (xargs :guard t))
  (and (true-listp keys) (consp obj) (eq (car obj) :object)
       (consp (cdr obj)) (alistp (cadr obj))
       (let ((got (strip-cars (cadr obj))))
         (and (no-duplicatesp-equal got)
              (subsetp-equal keys got) (subsetp-equal got keys)))))

(defund wp-h-sized (encoded width)
  (declare (xargs :guard t))
  (mv-let (ok bytes) (r2ps-base64url-decode encoded)
    (and ok (stringp bytes) (equal (length bytes) width))))

(defund wp-h-segment-sized (part width)
  (declare (xargs :guard t))
  (and (character-listp part) (wp-h-sized (str::implode part) width)))

(defund wp-h-coordinate-width (curve)
  (declare (xargs :guard t))
  (cond ((equal curve "P-256") 32)
        ((equal curve "P-384") 48)
        ((equal curve "P-521") 66)
        (t nil)))

(defund wp-h-signature-width (alg)
  (declare (xargs :guard t))
  (cond ((equal alg "ES256") 64)
        ((equal alg "ES384") 96)
        ((equal alg "ES512") 132)
        (t nil)))

;; pkg6 strings contain octets. Compare decoded octets with the exact
;; configured UTF-8 bytes, without normalization or a second encoding.
(defund wp-h-party (encoded text)
  (declare (xargs :guard t))
  (mv-let (ok bytes) (r2ps-base64url-decode encoded)
    (and ok (r2ps-utf8-stringp text) (equal bytes text))))

(defund wp-h-epk-error (epk curve)
  (declare (xargs :guard t))
  (let ((width (wp-h-coordinate-width curve)))
    (cond ((not width) :jwe-curve)
          ((not (wp-h-exact '("kty" "crv" "x" "y") epk)) :epk-fields)
          ((not (equal (wp-h-get "kty" epk) "EC")) :epk-kty)
          ((not (equal (wp-h-get "crv" epk) curve)) :epk-crv)
          ((not (wp-h-sized (wp-h-get "x" epk) width)) :epk-x)
          ((not (wp-h-sized (wp-h-get "y" epk) width)) :epk-y)
          (t nil))))

(defund wp-h-agreement-error (obj dir curve client ctx)
  (declare (xargs :guard t))
  (let ((request (equal dir :request)))
    (cond ((not (wp-h-exact '("typ" "cty" "enc" "alg" "kid"
                             "epk" "apu" "apv") obj)) :jwe-fields)
          ((not (equal (wp-h-get "typ" obj) "r2ps-1fa")) :jwe-typ)
          ((not (equal (wp-h-get "alg" obj) "ECDH-ES")) :jwe-alg)
          ((not (wp-h-party (wp-h-get "apu" obj) (if request client ctx)))
           :jwe-apu)
          ((not (wp-h-party (wp-h-get "apv" obj) (if request ctx client)))
           :jwe-apv)
          (t (wp-h-epk-error (wp-h-get "epk" obj) curve)))))

(defund wp-h-direct-error (obj)
  (declare (xargs :guard t))
  (cond ((not (wp-h-exact '("typ" "cty" "enc" "alg" "kid") obj)) :jwe-fields)
        ((not (equal (wp-h-get "typ" obj) "r2ps-2fa")) :jwe-typ)
        ((not (equal (wp-h-get "alg" obj) "dir")) :jwe-alg)
        (t nil)))

(defund wp-outer-error (outer dir mode curve kid client ctx)
  (declare (xargs :guard t))
  (let ((opened (r2ps-open-compact :jwe outer)))
    (cond ((not (consp opened))
           (if (r2ps-compact-parse :jwe outer) :jwe-header :jwe-framing))
          ((not (true-listp (cdr opened))) :jwe-framing)
          (t (let ((obj (car opened)) (parts (cdr opened)))
               (cond ((not (or (equal dir :request) (equal dir :response)))
                      :jwe-direction)
                     ((nth 1 parts) :jwe-encrypted-key)
                     ((not (wp-h-segment-sized (nth 2 parts) 12)) :jwe-iv)
                     ((not (consp (nth 3 parts))) :jwe-ciphertext)
                     ((not (wp-h-segment-sized (nth 4 parts) 16)) :jwe-tag)
                     ((not (equal (wp-h-get "cty" obj) "jose")) :jwe-cty)
                     ((not (equal (wp-h-get "enc" obj) "A256GCM")) :jwe-enc)
                     ((not (and (stringp kid) (equal (wp-h-get "kid" obj) kid)))
                      :jwe-kid)
                     ((equal mode :1fa)
                      (wp-h-agreement-error obj dir curve client ctx))
                     ((equal mode :2fa) (wp-h-direct-error obj))
                     (t :jwe-mode)))))))

(defund wp-inner-error (inner dir alg kid)
  (declare (xargs :guard t))
  (let ((opened (r2ps-open-compact :jws inner)))
    (cond ((not (consp opened))
           (if (r2ps-compact-parse :jws inner) :jws-header :jws-framing))
          ((not (true-listp (cdr opened))) :jws-framing)
          (t (let ((obj (car opened)) (parts (cdr opened))
                   (width (wp-h-signature-width alg)))
               (cond ((not (or (equal dir :request) (equal dir :response)))
                      :jws-direction)
                     ((not (consp (nth 1 parts))) :jws-payload)
                     ((not (wp-h-exact '("typ" "alg" "kid") obj)) :jws-fields)
                     ((not (equal (wp-h-get "typ" obj)
                                  (if (equal dir :request)
                                      "r2ps-request+jws" "r2ps-response+jws")))
                      :jws-typ)
                     ((not (and width (equal (wp-h-get "alg" obj) alg)))
                      :jws-alg)
                     ((not (and (stringp kid) (equal (wp-h-get "kid" obj) kid)))
                      :jws-kid)
                     ((not (wp-h-segment-sized (nth 2 parts) width))
                      :jws-signature)
                     (t nil)))))))

;; The header lookup and all width checks refer to the original compact
;; segments. Their use does not reserialize any header or signed payload.
(defthm wp-h-open-parts
  (let ((opened (r2ps-open-compact kind wire)))
    (implies opened
             (and (r2ps-compact-parse kind wire)
                  (equal (cdr opened) (r2ps-compact-parse kind wire))
                  (equal (r2ps-compact-join (cdr opened)) wire))))
  :hints (("Goal" :use (r2ps-open-compact-original)
           :in-theory (e/d (r2ps-open-compact)
                           (r2ps-base64url-decode r2ps-compact-join))))
  :rule-classes nil)

(defthm wp-outer-success
  (let* ((opened (r2ps-open-compact :jwe outer))
         (obj (car opened)) (parts (cdr opened)))
    (implies (not (wp-outer-error outer dir mode curve kid client ctx))
             (and opened (equal parts (r2ps-compact-parse :jwe outer))
                  (equal (r2ps-compact-join parts) outer)
                  (or (equal dir :request) (equal dir :response))
                  (not (nth 1 parts))
                  (wp-h-segment-sized (nth 2 parts) 12)
                  (consp (nth 3 parts))
                  (wp-h-segment-sized (nth 4 parts) 16)
                  (equal (wp-h-get "cty" obj) "jose")
                  (equal (wp-h-get "enc" obj) "A256GCM")
                  (stringp kid) (equal (wp-h-get "kid" obj) kid)
                  (or (and (equal mode :1fa)
                           (not (wp-h-agreement-error obj dir curve client ctx)))
                      (and (equal mode :2fa) (not (wp-h-direct-error obj)))))))
  :hints (("Goal" :use (:instance wp-h-open-parts (kind :jwe) (wire outer))
           :in-theory (e/d (wp-outer-error) (r2ps-compact-join))))
  :rule-classes nil)

(defthm wp-outer-agreement-fields
  (let* ((obj (car (r2ps-open-compact :jwe outer)))
         (epk (wp-h-get "epk" obj))
         (width (wp-h-coordinate-width curve)))
    (implies (not (wp-outer-error outer dir :1fa curve kid client ctx))
             (and (wp-h-exact '("typ" "cty" "enc" "alg" "kid"
                                "epk" "apu" "apv") obj)
                  (equal (wp-h-get "typ" obj) "r2ps-1fa")
                  (equal (wp-h-get "alg" obj) "ECDH-ES")
                  (wp-h-party (wp-h-get "apu" obj)
                              (if (equal dir :request) client ctx))
                  (wp-h-party (wp-h-get "apv" obj)
                              (if (equal dir :request) ctx client))
                  width
                  (wp-h-exact '("kty" "crv" "x" "y") epk)
                  (equal (wp-h-get "kty" epk) "EC")
                  (equal (wp-h-get "crv" epk) curve)
                  (wp-h-sized (wp-h-get "x" epk) width)
                  (wp-h-sized (wp-h-get "y" epk) width))))
  :hints (("Goal" :in-theory (enable wp-outer-error wp-h-agreement-error
                                     wp-h-epk-error)))
  :rule-classes nil)

(defthm wp-outer-direct-fields
  (let ((obj (car (r2ps-open-compact :jwe outer))))
    (implies (not (wp-outer-error outer dir :2fa curve kid client ctx))
             (and (wp-h-exact '("typ" "cty" "enc" "alg" "kid") obj)
                  (equal (wp-h-get "typ" obj) "r2ps-2fa")
                  (equal (wp-h-get "alg" obj) "dir"))))
  :hints (("Goal" :in-theory (enable wp-outer-error wp-h-direct-error)))
  :rule-classes nil)

(defthm wp-inner-success
  (let* ((opened (r2ps-open-compact :jws inner))
         (obj (car opened)) (parts (cdr opened)))
    (implies (not (wp-inner-error inner dir alg kid))
             (and opened (equal parts (r2ps-compact-parse :jws inner))
                  (equal (r2ps-compact-join parts) inner)
                  (or (equal dir :request) (equal dir :response))
                  (consp (nth 1 parts))
                  (wp-h-exact '("typ" "alg" "kid") obj)
                  (equal (wp-h-get "typ" obj)
                         (if (equal dir :request)
                             "r2ps-request+jws" "r2ps-response+jws"))
                  (wp-h-signature-width alg)
                  (equal (wp-h-get "alg" obj) alg)
                  (stringp kid) (equal (wp-h-get "kid" obj) kid)
                  (wp-h-segment-sized (nth 2 parts) (wp-h-signature-width alg)))))
  :hints (("Goal" :use (:instance wp-h-open-parts (kind :jws) (wire inner))
           :in-theory (e/d (wp-inner-error) (r2ps-compact-join))))
  :rule-classes nil)

(defthm wp-h-party-canonical
  (implies (wp-h-party encoded text)
           (and (r2ps-utf8-stringp text)
                (equal (r2ps-base64url-encode text) encoded)))
  :hints (("Goal" :use r2ps-base64url-accepted-is-canonical
           :in-theory (e/d (wp-h-party)
                           (r2ps-base64url-decode r2ps-base64url-encode))))
  :rule-classes nil)

;; Connect the schema checks to the exact framing predicates used by
;; the AAD/hash and JWS signing-input results in pkg7.
(local
 (defthm wp-h-empty-characters
   (implies (and (character-listp xs) (not (consp xs)))
            (equal xs nil))
   :rule-classes :forward-chaining))

(local
 (defthm wp-h-sized-nonempty
   (implies (and (wp-h-segment-sized part width) (posp width))
            (consp part))
   :hints (("Goal" :in-theory (enable wp-h-segment-sized wp-h-sized)))
   :rule-classes nil))

(local
 (defthm wp-h-nonempty-header
   (implies (r2ps-open-compact kind wire)
            (consp (car (r2ps-compact-parse kind wire))))
   :hints (("Goal" :in-theory (enable r2ps-open-compact)))
   :rule-classes nil))

(local
 (defthm wp-h-first-five
   (and (equal (nth 0 xs) (car xs))
        (equal (nth 1 xs) (cadr xs))
        (equal (nth 2 xs) (caddr xs))
        (equal (nth 3 xs) (cadddr xs))
        (equal (nth 4 xs) (car (cddddr xs))))
   :hints (("Goal" :expand ((:free (ys) (nth 0 ys))
                            (:free (ys) (nth 1 ys))
                            (:free (ys) (nth 2 ys))
                            (:free (ys) (nth 3 ys))
                            (:free (ys) (nth 4 ys)))))))

(defthm wp-outer-direct-framing
  (implies (not (wp-outer-error outer dir mode curve kid client ctx))
           (r2ps-direct-jwe-p outer))
  :hints (("Goal"
           :use (wp-outer-success
                 (:instance wp-h-nonempty-header (kind :jwe) (wire outer))
                 (:instance wp-h-sized-nonempty
                            (part (nth 2 (r2ps-compact-parse :jwe outer))) (width 12))
                 (:instance wp-h-sized-nonempty
                            (part (nth 4 (r2ps-compact-parse :jwe outer))) (width 16)))
           :in-theory (e/d (nth) (r2ps-compact-join))))
  :rule-classes nil)

(defthm wp-inner-signing-input
  (implies (not (wp-inner-error inner dir alg kid))
           (let ((parts (cdr (r2ps-open-compact :jws inner))))
             (equal (r2ps-jws-signing-input inner)
                    (append (chars=>nats (car parts))
                            (cons 46 (chars=>nats (cadr parts)))))))
  :hints (("Goal"
           :use (wp-inner-success
                 (:instance wp-h-open-parts (kind :jws) (wire inner)))
           :in-theory (e/d (r2ps-jws-signing-input) (r2ps-compact-join))))
  :rule-classes nil)
