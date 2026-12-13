;; Lossless compact syntax. The printer takes decoded octet strings.
;; The JSON lexical forms are retained, including order and escapes.
(in-package "ACL2")
(include-book "../pkg7/header")
(local (in-theory (disable r2ps-base64url-encode r2ps-base64url-decode
                           r2ps-compact-segment-p r2ps-compact-join)))

(defun wp-encode (xs)
  (declare (xargs :guard t))
  (if (atom xs) nil
    (cons (if (stringp (car xs))
              (str::explode (r2ps-base64url-encode (car xs))) nil)
          (wp-encode (cdr xs)))))

(defun wp-decode (parts)
  (declare (xargs :guard t))
  (if (atom parts) nil
    (cons (and (character-listp (car parts))
               (mv-let (ok bytes) (r2ps-base64url-decode (str::implode (car parts)))
                 (and ok (stringp bytes) bytes)))
          (wp-decode (cdr parts)))))

(defthm wp-encode-characters
  (character-list-listp (wp-encode xs))
  :hints (("Goal" :in-theory (enable character-list-listp))))

(defthm wp-decode-of-encode
  (implies (string-listp xs)
           (equal (wp-decode (wp-encode xs)) xs)))

(local
 (defthm wp-decoded-string
   (stringp (mv-nth 1 (r2ps-base64url-decode x)))
   :hints (("Goal" :in-theory (enable r2ps-base64url-decode r2ps-base64-decode)))))

(local
 (defthm wp-alphabet-not-string
   (implies (r2ps-b64u-alphabet-p x) (not (stringp x)))
   :hints (("Goal" :expand (r2ps-b64u-alphabet-p x)))))

(local
 (defthm wp-canonical
   (implies (r2ps-compact-segment-p x)
            (equal (r2ps-base64url-encode (mv-nth 1 (r2ps-base64url-decode
                                                      (str::implode x))))
                   (str::implode x)))
   :hints (("Goal" :use ((:instance r2ps-compact-segment-canonical (xs x)))))))

(local
 (defthm wp-segment-facts
   (implies (r2ps-compact-segment-p x)
            (and (not (stringp x)) (character-listp x)
                 (mv-nth 0 (r2ps-base64url-decode (str::implode x)))
                 (stringp (mv-nth 1 (r2ps-base64url-decode (str::implode x))))
                 (equal (str::explode (r2ps-base64url-encode
                                       (mv-nth 1 (r2ps-base64url-decode
                                                  (str::implode x))))) x)))
   :hints (("Goal" :use ((:instance wp-canonical (x x))
                  (:instance r2ps-b64u-alphabet-properties (xs x)))
            :in-theory (e/d (r2ps-compact-segment-p) (r2ps-b64u-alphabet-p wp-canonical))
            :do-not-induct t))))

(defthm wp-encode-of-decode
  (implies (r2ps-compact-segments-p parts)
           (and (string-listp (wp-decode parts))
                (equal (wp-encode (wp-decode parts)) parts))))

(defund wp-print (xs)
  (declare (xargs :guard t))
  (r2ps-compact-join (wp-encode xs)))

(defund wp-read (kind wire)
  (declare (xargs :guard t))
  (wp-decode (r2ps-compact-parse kind wire)))

(defund wp-octets-p (kind xs)
  (declare (xargs :guard t))
  (and (string-listp xs)
       (r2ps-compact-parts-p kind (wp-encode xs))))

(defthm wp-read-print
  (implies (wp-octets-p kind xs)
           (equal (wp-read kind (wp-print xs)) xs))
  :hints (("Goal" :in-theory (enable wp-read wp-print wp-octets-p))))

(defthm wp-print-read
  (implies (r2ps-compact-parse kind wire)
           (and (wp-octets-p kind (wp-read kind wire))
                (equal (wp-print (wp-read kind wire)) wire)))
  :hints (("Goal" :use r2ps-compact-parse-sound
           :in-theory (e/d (wp-read wp-print wp-octets-p r2ps-compact-parts-p)
                           (r2ps-compact-split r2ps-compact-segments-p)))))
