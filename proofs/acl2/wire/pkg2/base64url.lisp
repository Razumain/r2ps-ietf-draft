;; Strict unpadded base64url for RFC 4648 Sections 3 and 5.

(in-package "ACL2")

(include-book "base64")

(defun r2ps-base64url-swap (ch)
  (declare (xargs :guard t))
  (cond ((eql ch #\+) #\-)
        ((eql ch #\-) #\+)
        ((eql ch #\/) #\_)
        ((eql ch #\_) #\/)
        (t ch)))

(local (defthm r2ps-base64url-swap-involution
         (equal (r2ps-base64url-swap (r2ps-base64url-swap ch))
                ch)))

(local (defthm r2ps-base64url-swap-is-character
         (equal (characterp (r2ps-base64url-swap ch))
                (characterp ch))))

(in-theory (disable r2ps-base64url-swap))

;; Translate a standard encoding, removing final padding.
(defun r2ps-base64url-from-padded (chars)
  (declare (xargs :guard (character-listp chars)))
  (cond ((atom (cdr chars)) nil)
        ((eql (caddr chars) #\=)
         (list (r2ps-base64url-swap (car chars))
               (r2ps-base64url-swap (cadr chars))))
        ((eql (cadddr chars) #\=)
         (list (r2ps-base64url-swap (car chars))
               (r2ps-base64url-swap (cadr chars))
               (r2ps-base64url-swap (caddr chars))))
        ((atom (cdddr chars)) nil)
        (t (list* (r2ps-base64url-swap (car chars))
                  (r2ps-base64url-swap (cadr chars))
                  (r2ps-base64url-swap (caddr chars))
                  (r2ps-base64url-swap (cadddr chars))
                  (r2ps-base64url-from-padded (cddddr chars))))))

(local (defthm character-listp-of-r2ps-base64url-from-padded
         (implies (character-listp chars)
                  (character-listp (r2ps-base64url-from-padded chars)))
         :hints (("Goal" :induct (r2ps-base64url-from-padded chars)))))

;; Translate an unpadded candidate. A final short group of one character
;; remains malformed, so the standard decoder rejects it.
(defun r2ps-base64url-to-padded (chars)
  (declare (xargs :guard (character-listp chars)))
  (cond ((atom chars) nil)
        ((atom (cdr chars))
         (list (r2ps-base64url-swap (car chars))))
        ((atom (cddr chars))
         (list (r2ps-base64url-swap (car chars))
               (r2ps-base64url-swap (cadr chars))
               #\= #\=))
        ((atom (cdddr chars))
         (list (r2ps-base64url-swap (car chars))
               (r2ps-base64url-swap (cadr chars))
               (r2ps-base64url-swap (caddr chars))
               #\=))
        (t (list* (r2ps-base64url-swap (car chars))
                  (r2ps-base64url-swap (cadr chars))
                  (r2ps-base64url-swap (caddr chars))
                  (r2ps-base64url-swap (cadddr chars))
                  (r2ps-base64url-to-padded (cddddr chars))))))

(local (defthm character-listp-of-r2ps-base64url-to-padded
         (implies (character-listp chars)
                  (character-listp (r2ps-base64url-to-padded chars)))
         :hints (("Goal" :induct (r2ps-base64url-to-padded chars)))))

(local
 (defthm r2ps-base64url-repads-encoded-chars
   (equal (r2ps-base64url-to-padded
           (r2ps-base64url-from-padded (str::base64-encode-list chars)))
          (str::base64-encode-list chars))
   :hints (("Goal"
            :induct (str::base64-encode-list chars)
            :in-theory (enable str::base64-encode-list
                               str::b64-encode-last-group
                               str::b64-enc1
                               str::b64-enc2
                               str::b64-enc3)))))

(defun r2ps-base64url-encode (octets)
  (declare (xargs :guard (stringp octets)))
  (str::implode (r2ps-base64url-from-padded
                 (str::explode (r2ps-base64-encode octets)))))

(local
 (defthm r2ps-base64url-repads-encoding
   (equal (str::implode
           (r2ps-base64url-to-padded
            (str::explode (r2ps-base64url-encode octets))))
          (r2ps-base64-encode octets))
   :hints (("Goal" :in-theory (enable str::base64-encode)))))

;; The final canonicality check rejects input with '=' or standard-only
;; alphabet characters even if translating it would yield a valid decoding.
(defun r2ps-base64url-decode (encoded)
  (declare (xargs :guard t))
  (if (stringp encoded)
      (mv-let (okp octets)
        (r2ps-base64-decode
         (str::implode
          (r2ps-base64url-to-padded (str::explode encoded))))
        (if (and okp (equal (r2ps-base64url-encode octets) encoded))
            (mv t octets)
          (mv nil "")))
    (mv nil "")))

(defthm r2ps-base64url-decode-of-encode
  (implies (stringp octets)
           (equal (r2ps-base64url-decode (r2ps-base64url-encode octets))
                  (mv t octets)))
  :hints (("Goal" :in-theory (disable r2ps-base64url-encode
                                      r2ps-base64-encode
                                      r2ps-base64-decode))))

(defthm r2ps-base64url-encode-injective
  (implies (and (stringp x) (stringp y))
           (equal (equal (r2ps-base64url-encode x)
                         (r2ps-base64url-encode y))
                  (equal x y)))
  :hints (("Goal"
           :use ((:instance r2ps-base64url-decode-of-encode (octets x))
                 (:instance r2ps-base64url-decode-of-encode (octets y)))
           :in-theory (disable r2ps-base64url-encode
                               r2ps-base64url-decode
                               r2ps-base64url-decode-of-encode))))

(defthm r2ps-base64url-accepted-is-canonical
  (implies (mv-nth 0 (r2ps-base64url-decode encoded))
           (equal (r2ps-base64url-encode
                   (mv-nth 1 (r2ps-base64url-decode encoded)))
                  encoded))
  :rule-classes nil)
