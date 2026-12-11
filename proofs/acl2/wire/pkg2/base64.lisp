;; Strict standard base64 for RFC 4648 Sections 3 and 4.

(in-package "ACL2")

(include-book "std/strings/base64" :dir :system)

(defun r2ps-base64-encode (octets)
  (declare (xargs :guard (stringp octets)))
  (str::base64-encode octets))

;; ACL2 strings represent octet sequences. On rejection the second
;; return value is empty. The success flag distinguishes an empty value.
(defun r2ps-base64-decode (encoded)
  (declare (xargs :guard t))
  (if (stringp encoded)
      (mv-let (okp octets)
        (str::base64-decode encoded)
        (if (and okp (equal (r2ps-base64-encode octets) encoded))
            (mv t octets)
          (mv nil "")))
    (mv nil "")))

(defthm r2ps-base64-decode-of-encode
  (implies (stringp octets)
           (equal (r2ps-base64-decode (r2ps-base64-encode octets))
                  (mv t octets))))

(defthm r2ps-base64-encode-injective
  (implies (and (stringp x) (stringp y))
           (equal (equal (r2ps-base64-encode x) (r2ps-base64-encode y))
                  (equal x y)))
  :hints (("Goal"
           :use ((:instance r2ps-base64-decode-of-encode (octets x))
                 (:instance r2ps-base64-decode-of-encode (octets y)))
           :in-theory (disable r2ps-base64-encode
                               r2ps-base64-decode
                               r2ps-base64-decode-of-encode))))

(defthm r2ps-base64-accepted-is-canonical
  (implies (mv-nth 0 (r2ps-base64-decode encoded))
           (equal (r2ps-base64-encode
                   (mv-nth 1 (r2ps-base64-decode encoded)))
                  encoded))
  :rule-classes nil)
