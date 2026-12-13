;; Local wire fixtures. Dummy ciphertext, tag, public coordinates and
;; signatures carry no cryptographic evidence. The direction-specific
;; UTF-8 strings and party encodings follow draft 0d6f046 gap 16.
(in-package "ACL2")
(include-book "headers")

(defun wp-h-test-zeros (n)
  (coerce (make-list n :initial-element (code-char 0)) 'string))

(defun wp-h-test-jwe (json key iv ciphertext tag)
  (concatenate 'string (r2ps-base64url-encode json) "." key "."
               (r2ps-base64url-encode iv) "."
               (r2ps-base64url-encode ciphertext) "."
               (r2ps-base64url-encode tag)))

(defun wp-h-test-wrap (json)
  (wp-h-test-jwe json "" (wp-h-test-zeros 12) "c" (wp-h-test-zeros 16)))

(defun wp-h-test-jws (json payload size)
  (concatenate 'string (r2ps-base64url-encode json) "."
               (r2ps-base64url-encode payload) "."
               (r2ps-base64url-encode (wp-h-test-zeros size))))

(defun wp-h-test-point (curve size)
  (let ((coord (r2ps-base64url-encode (wp-h-test-zeros size))))
    (concatenate 'string
      "{\"kty\":\"EC\",\"crv\":\"" curve "\",\"x\":\"" coord
      "\",\"y\":\"" coord "\"}")))

(defun wp-h-test-agreement (kid epk apu apv)
  (wp-h-test-wrap
   (concatenate 'string
     "{\"typ\":\"r2ps-1fa\",\"cty\":\"jose\",\"alg\":\"ECDH-ES\","
     "\"enc\":\"A256GCM\",\"kid\":\"" kid "\",\"epk\":" epk
     ",\"apu\":\"" apu "\",\"apv\":\"" apv "\"}")))

(defconst *wp-h-context* (ascii '(99 97 102 195 169)))
(defconst *wp-h-point* (wp-h-test-point "P-256" 32))
(defconst *wp-h-outer-1* (wp-h-test-agreement "sek" *wp-h-point* "YzE" "Y2Fmw6k"))
(defconst *wp-h-direct*
  "{\"kid\":\"sid\",\"typ\":\"r2ps-2fa\",\"alg\":\"dir\",\"enc\":\"A256GCM\",\"cty\":\"jose\"}")
(defconst *wp-h-outer-2* (wp-h-test-wrap *wp-h-direct*))
(defconst *wp-h-request*
  "{\"alg\":\"ES256\",\"kid\":\"csk\",\"typ\":\"r2ps-request+jws\"}")
(defconst *wp-h-inner-request* (wp-h-test-jws *wp-h-request* "{}" 64))
(defconst *wp-h-inner-response*
  (wp-h-test-jws
   "{\"alg\":\"ES384\",\"typ\":\"r2ps-response+jws\",\"kid\":\"ssk\"}" "{}" 96))

(assert-event
 (and (not (wp-outer-error *wp-h-outer-1* :request :1fa "P-256" "sek"
                           "c1" *wp-h-context*))
      (not (wp-outer-error
            (wp-h-test-agreement "cak" (wp-h-test-point "P-384" 48) "Y2Fmw6k" "YzE")
            :response :1fa "P-384" "cak" "c1" *wp-h-context*))
      (not (wp-outer-error
            (wp-h-test-agreement "sek" (wp-h-test-point "P-521" 66) "YzE" "Y2Fmw6k")
            :request :1fa "P-521" "sek" "c1" *wp-h-context*))
      (not (wp-outer-error *wp-h-outer-2* :request :2fa nil "sid" nil nil))
      (not (wp-outer-error *wp-h-outer-2* :response :2fa nil "sid" nil nil))
      (not (wp-inner-error *wp-h-inner-request* :request "ES256" "csk"))
      (not (wp-inner-error *wp-h-inner-response* :response "ES384" "ssk"))
      (not (wp-inner-error
            (wp-h-test-jws
             "{\"kid\":\"ssk\",\"alg\":\"ES512\",\"typ\":\"r2ps-response+jws\"}"
             "{}" 132)
            :response "ES512" "ssk"))))

(defun wp-h-test-direct-error (wire)
  (wp-outer-error wire :request :2fa nil "sid" nil nil))

(assert-event
 (let ((iv (wp-h-test-zeros 12)) (tag (wp-h-test-zeros 16)))
   (and (equal (wp-h-test-direct-error "a.b.c") :jwe-framing)
        (equal (wp-h-test-direct-error (wp-h-test-wrap "[]")) :jwe-header)
        (equal (wp-h-test-direct-error
                (wp-h-test-jwe *wp-h-direct* "YQ" iv "c" tag)) :jwe-encrypted-key)
        (equal (wp-h-test-direct-error
                (wp-h-test-jwe *wp-h-direct* "" "short" "c" tag)) :jwe-iv)
        (equal (wp-h-test-direct-error
                (wp-h-test-jwe *wp-h-direct* "" iv "" tag)) :jwe-ciphertext)
        (equal (wp-h-test-direct-error
                (wp-h-test-jwe *wp-h-direct* "" iv "c" "short")) :jwe-tag)
        (equal (wp-h-test-direct-error *wp-h-outer-1*) :jwe-kid)
        (equal (wp-h-test-direct-error
                (wp-h-test-wrap
                 "{\"kid\":\"sid\",\"typ\":\"r2ps-2fa\",\"alg\":\"dir\",\"enc\":\"A256GCM\",\"cty\":\"jose\",\"apu\":\"YzE\"}"))
               :jwe-fields))))

(defun wp-h-test-one-error (wire)
  (wp-outer-error wire :request :1fa "P-256" "sek" "c1" *wp-h-context*))

(assert-event
 (and (equal (wp-outer-error *wp-h-outer-1* :response :1fa "P-256" "sek"
                             "c1" *wp-h-context*) :jwe-apu)
      (equal (wp-h-test-one-error
              (wp-h-test-agreement "sek" *wp-h-point* "YzE=" "Y2Fmw6k")) :jwe-apu)
      (equal (wp-h-test-one-error
              (wp-h-test-agreement "sek" *wp-h-point* "YzE" "Y2FmZcyB")) :jwe-apv)
      (equal (wp-h-test-one-error
              (wp-h-test-agreement "sek" (wp-h-test-point "P-384" 48)
                                   "YzE" "Y2Fmw6k")) :epk-crv)
      (equal (wp-h-test-one-error
              (wp-h-test-agreement "sek" (wp-h-test-point "P-256" 31)
                                   "YzE" "Y2Fmw6k")) :epk-x)
      (equal (wp-h-test-one-error
              (wp-h-test-agreement "sek" "{\"kty\":\"EC\",\"crv\":\"P-256\"}"
                                   "YzE" "Y2Fmw6k")) :epk-fields)
      (equal (wp-h-test-one-error
              (wp-h-test-agreement "sek" "{\"x\":\"YQ\",\"\\u0078\":\"YQ\"}"
                                   "YzE" "Y2Fmw6k")) :jwe-header)))

(defun wp-h-test-inner-error (wire)
  (wp-inner-error wire :request "ES256" "csk"))

(assert-event
 (and (equal (wp-h-test-inner-error "e30.e30=.YQ") :jws-framing)
      (equal (wp-h-test-inner-error (wp-h-test-jws "[]" "{}" 64)) :jws-header)
      (equal (wp-h-test-inner-error
              (wp-h-test-jws *wp-h-request* "" 64)) :jws-payload)
      (equal (wp-h-test-inner-error
              (wp-h-test-jws *wp-h-request* "{}" 63)) :jws-signature)
      (equal (wp-h-test-inner-error *wp-h-inner-response*) :jws-typ)
      (equal (wp-inner-error *wp-h-inner-request* :request "ES384" "csk") :jws-alg)
      (equal (wp-inner-error *wp-h-inner-request* :request "ES256" "ssk") :jws-kid)
      (equal (wp-h-test-inner-error
              (wp-h-test-jws
               "{\"alg\":\"ES256\",\"kid\":\"csk\",\"typ\":\"r2ps-request+jws\",\"crit\":[]}"
               "{}" 64)) :jws-fields)))

;; Width must come from a supported configured suite. Matching text alone
;; is insufficient. Verify the separate common and direct-mode fields.
(assert-event
 (and (equal (wp-inner-error
              (wp-h-test-jws
               "{\"alg\":\"other\",\"kid\":\"csk\",\"typ\":\"r2ps-request+jws\"}"
               "{}" 64)
              :request "other" "csk") :jws-alg)
      (equal (wp-outer-error *wp-h-outer-1* :request :1fa "other"
                             "sek" "c1" *wp-h-context*) :jwe-curve)
      (equal (wp-h-test-direct-error
              (wp-h-test-wrap
               "{\"kid\":\"sid\",\"typ\":\"r2ps-1fa\",\"alg\":\"dir\",\"enc\":\"A256GCM\",\"cty\":\"jose\"}"))
             :jwe-typ)
      (equal (wp-h-test-direct-error
              (wp-h-test-wrap
               "{\"kid\":\"sid\",\"typ\":\"r2ps-2fa\",\"alg\":\"ECDH-ES\",\"enc\":\"A256GCM\",\"cty\":\"jose\"}"))
             :jwe-alg)
      (equal (wp-h-test-direct-error
              (wp-h-test-wrap
               "{\"kid\":\"sid\",\"typ\":\"r2ps-2fa\",\"alg\":\"dir\",\"enc\":\"A128GCM\",\"cty\":\"jose\"}"))
             :jwe-enc)
      (equal (wp-h-test-direct-error
              (wp-h-test-wrap
               "{\"kid\":\"sid\",\"typ\":\"r2ps-2fa\",\"alg\":\"dir\",\"enc\":\"A256GCM\",\"cty\":\"json\"}"))
             :jwe-cty)))
