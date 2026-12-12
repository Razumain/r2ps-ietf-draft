;; RFC 4648, October 2006, Section 10, https://www.rfc-editor.org/rfc/rfc4648#section-10.
;; The URL fixtures adapt those same inputs to the unpadded Section 5 profile.
;; The rejection and LP fixtures are local boundary cases.

(in-package "ACL2")

(include-book "base64url")
(include-book "lp-fields")

(defun r2ps-base64-test-vector (octets standard url)
  (declare (xargs :guard (stringp octets)))
  (mv-let (standard-okp standard-octets)
    (r2ps-base64-decode standard)
    (mv-let (url-okp url-octets)
      (r2ps-base64url-decode url)
      (and (equal (r2ps-base64-encode octets) standard)
           standard-okp
           (equal standard-octets octets)
           (equal (r2ps-base64url-encode octets) url)
           url-okp
           (equal url-octets octets)))))

(defthm r2ps-base64-rfc4648-section-10-vectors
  (and (r2ps-base64-test-vector "" "" "")
       (r2ps-base64-test-vector "f" "Zg==" "Zg")
       (r2ps-base64-test-vector "fo" "Zm8=" "Zm8")
       (r2ps-base64-test-vector "foo" "Zm9v" "Zm9v")
       (r2ps-base64-test-vector "foob" "Zm9vYg==" "Zm9vYg")
       (r2ps-base64-test-vector "fooba" "Zm9vYmE=" "Zm9vYmE")
       (r2ps-base64-test-vector "foobar" "Zm9vYmFy" "Zm9vYmFy"))
  :rule-classes nil)

(defthm r2ps-base64-url-alphabet-vector
  (r2ps-base64-test-vector (coerce (list (code-char #xfb) (code-char #xff))
                                   'string)
                           "+/8=" "-_8")
  :rule-classes nil)

(defthm r2ps-base64-rejection-vectors
  (and (equal (r2ps-base64-decode "Zg") (mv nil ""))
       (equal (r2ps-base64-decode "Zg===") (mv nil ""))
       (equal (r2ps-base64-decode "Z=g=") (mv nil ""))
       (equal (r2ps-base64-decode "Zh==") (mv nil ""))
       (equal (r2ps-base64-decode "Zm9=") (mv nil ""))
       (equal (r2ps-base64-decode "Zg?=") (mv nil ""))
       (equal (r2ps-base64-decode "-_8=") (mv nil ""))
       (equal (r2ps-base64-decode nil) (mv nil "")))
  :rule-classes nil)

(defthm r2ps-base64url-rejection-vectors
  (and (equal (r2ps-base64url-decode "Zg==") (mv nil ""))
       (equal (r2ps-base64url-decode "Zm8=") (mv nil ""))
       (equal (r2ps-base64url-decode "Zh") (mv nil ""))
       (equal (r2ps-base64url-decode "Zm9") (mv nil ""))
       (equal (r2ps-base64url-decode "Z") (mv nil ""))
       (equal (r2ps-base64url-decode "Zg?") (mv nil ""))
       (equal (r2ps-base64url-decode "+/8") (mv nil ""))
       (equal (r2ps-base64url-decode nil) (mv nil "")))
  :rule-classes nil)

(defthm r2ps-lp-valid-vectors
  (and (equal (r2ps-lp-encode nil) '(0 0 0 0))
       (equal (r2ps-lp-parse-field '(0 0 0 2 65 255 1 0))
              (mv t '(65 255) '(1 0)))
       (equal (r2ps-lp-encode-fields nil) (mv t nil))
       (equal (r2ps-lp-parse-fields nil) (mv t nil))
       (equal (r2ps-lp-encode-fields '((65 255) nil (0)))
              (mv t '(0 0 0 2 65 255 0 0 0 0 0 0 0 1 0)))
       (equal (r2ps-lp-parse-fields '(0 0 0 2 65 255 0 0 0 0 0 0 0 1 0))
              (mv t '((65 255) nil (0))))
       (equal (take 4 (r2ps-lp-encode (make-list 256 :initial-element 7)))
              '(0 0 1 0)))
  :rule-classes nil)

(defthm r2ps-lp-rejection-vectors
  (and (equal (r2ps-lp-encode '(256)) nil)
       (equal (r2ps-lp-encode-fields '((65) . 0)) (mv nil nil))
       (equal (r2ps-lp-parse-fields '(0 0 0)) (mv nil nil))
       (equal (r2ps-lp-parse-fields '(0 0 0 2 65)) (mv nil nil))
       (equal (r2ps-lp-parse-fields '(255 255 255 255)) (mv nil nil))
       (equal (r2ps-lp-parse-fields '(0 0 0 0 0)) (mv nil nil))
       (equal (r2ps-lp-parse-fields '(0 0 0 1 256)) (mv nil nil)))
  :rule-classes nil)
