;; Lossless compact JOSE framing. Each segment is the original list of
;; ASCII characters. Do not decode, normalize or re-encode before joining.
(in-package "ACL2")

(include-book "kestrel/strings-light/split-chars-repeatedly" :dir :system)
(include-book "../pkg2/base64url")

(defun r2ps-join-chars (parts)
  (declare (xargs :guard (character-list-listp parts)
                  :guard-hints (("Goal" :in-theory (enable character-list-listp)))))
  (if (consp (cdr parts))
      (append (car parts) (cons #\. (r2ps-join-chars (cdr parts))))
    (car parts)))

(defthm character-listp-of-r2ps-join-chars
  (implies (character-list-listp parts)
           (character-listp (r2ps-join-chars parts)))
  :hints (("Goal" :in-theory (enable character-list-listp))))

(local
 (defthm r2ps-split-always-nonempty
   (consp (split-chars-repeatedly x #\.))
   :hints (("Goal" :expand ((split-chars-repeatedly x #\.))))))

(local
 (defthm r2ps-first-dot-reassemble
   (implies (and (character-listp x) (mv-nth 0 (split-chars x #\.)))
            (equal (append (mv-nth 1 (split-chars x #\.))
                           (cons #\. (mv-nth 2 (split-chars x #\.))))
                   x))
   :hints (("Goal" :use ((:instance split-chars-correct-1 (char #\.) (chars x))
                         (:instance split-chars-correct-2 (char #\.) (chars x)))))))

(defthm r2ps-join-chars-of-split
  (implies (character-listp x)
           (equal (r2ps-join-chars (split-chars-repeatedly x #\.)) x))
  :hints (("Goal" :induct (split-chars-repeatedly x #\.)
                  :in-theory (enable split-chars-repeatedly))))

;; A segment cannot contain an unescaped period.
(local
 (defthm r2ps-before-first-dot-aux
   (implies (and (character-listp x) (character-listp acc)
                 (not (member #\. x)))
            (equal (split-chars-aux (append x (cons #\. y)) #\. acc)
                   (mv t (append (reverse acc) x) y)))
   :hints (("Goal" :induct (split-chars-aux x #\. acc)
                   :in-theory (enable split-chars-aux)))))

(local
 (defthm r2ps-before-first-dot
   (implies (and (character-listp x) (not (member #\. x)))
            (equal (split-chars (append x (cons #\. y)) #\.)
                   (mv t x y)))
   :hints (("Goal" :in-theory (enable split-chars)))))

(local
 (defthm r2ps-split-first-segment
   (implies (and (character-listp x) (not (member #\. x)))
            (equal (split-chars-repeatedly (append x (cons #\. y)) #\.)
                   (cons x (split-chars-repeatedly y #\.))))
   :hints (("Goal" :expand ((split-chars-repeatedly (append x (cons #\. y)) #\.))))))

(local
 (defthm r2ps-split-last-segment
   (implies (and (character-listp x) (not (member #\. x)))
            (equal (split-chars-repeatedly x #\.) (list x)))
   :hints (("Goal" :use ((:instance split-chars-correct-2 (char #\.) (chars x)))
                   :expand ((split-chars-repeatedly x #\.))))))

(defun r2ps-unseparated-parts-p (parts)
  (declare (xargs :guard t))
  (if (atom parts) (null parts)
    (and (character-listp (car parts))
         (not (member #\. (car parts)))
         (r2ps-unseparated-parts-p (cdr parts)))))

(defthm r2ps-split-of-join-chars
  (implies (and (consp parts) (r2ps-unseparated-parts-p parts))
           (equal (split-chars-repeatedly (r2ps-join-chars parts) #\.) parts))
  :hints (("Goal" :induct (r2ps-join-chars parts))))

(defun r2ps-compact-split (wire)
  (declare (xargs :guard (stringp wire)))
  (split-chars-repeatedly (str::explode wire) #\.))

(defun r2ps-compact-join (parts)
  (declare (xargs :guard (character-list-listp parts)))
  (str::implode (r2ps-join-chars parts)))

(defthm r2ps-compact-join-of-split
  (implies (stringp wire)
           (equal (r2ps-compact-join (r2ps-compact-split wire)) wire)))

(defthm r2ps-compact-split-of-join
  (implies (and (consp parts) (character-list-listp parts)
                (r2ps-unseparated-parts-p parts))
           (equal (r2ps-compact-split (r2ps-compact-join parts)) parts)))

;; RFC 4648 table 2. Check alphabet directly so that ASCII and absence
;; of periods are explicit invariants, then use package 2 for canonical
;; encoding (including the final group's unused bits and length).
(defun r2ps-b64u-alphabet-p (xs)
  (declare (xargs :guard t))
  (if (atom xs) (null xs)
    (and (characterp (car xs))
         (let ((c (char-code (car xs))))
           (or (and (<= 65 c) (<= c 90))
               (and (<= 97 c) (<= c 122))
               (and (<= 48 c) (<= c 57))
               (equal c 45) (equal c 95)))
         (r2ps-b64u-alphabet-p (cdr xs)))))

(defthm r2ps-b64u-alphabet-properties
  (implies (r2ps-b64u-alphabet-p xs)
           (and (character-listp xs)
                (not (member #\. xs)))))

(in-theory (disable r2ps-base64url-decode r2ps-base64url-encode))

(defun r2ps-compact-segment-p (xs)
  (declare (xargs :guard t))
  (and (r2ps-b64u-alphabet-p xs)
       (mv-let (ok octets) (r2ps-base64url-decode (str::implode xs))
         (declare (ignore octets))
         ok)))

(defthm r2ps-compact-segment-canonical
  (implies (r2ps-compact-segment-p xs)
           (equal (r2ps-base64url-encode
                   (mv-nth 1 (r2ps-base64url-decode (str::implode xs))))
                  (str::implode xs)))
  :hints (("Goal" :use ((:instance r2ps-base64url-accepted-is-canonical
                                   (encoded (str::implode xs))))))
  :rule-classes nil)

(defun r2ps-compact-segments-p (parts)
  (declare (xargs :guard t))
  (if (atom parts) (null parts)
    (and (r2ps-compact-segment-p (car parts))
         (r2ps-compact-segments-p (cdr parts)))))

(defthm r2ps-compact-segments-properties
  (implies (r2ps-compact-segments-p parts)
           (and (character-list-listp parts)
                (r2ps-unseparated-parts-p parts)))
  :hints (("Goal" :in-theory (enable character-list-listp))))

(defthm r2ps-compact-segment-member
  (implies (and (r2ps-compact-segments-p parts)
                (member xs parts))
           (r2ps-compact-segment-p xs))
  :hints (("Goal" :in-theory (disable r2ps-compact-segment-p))))

;; Only framing is recognized here. RFC 7515 §7.1 and RFC 7516 §7.1
;; have three and five segments, respectively. Empty segments remain
;; distinguishable from missing ones. Content checks belong to W6.6.
(defund r2ps-compact-parts-p (kind parts)
  (declare (xargs :guard t))
  (and (r2ps-compact-segments-p parts)
       (case kind
         (:jws (equal (len parts) 3))
         (:jwe (equal (len parts) 5))
         (otherwise nil))))

(defund r2ps-compact-parse (kind wire)
  (declare (xargs :guard t))
  (and (stringp wire)
       (let ((parts (r2ps-compact-split wire)))
         (and (r2ps-compact-parts-p kind parts) parts))))

(defthm r2ps-compact-parse-of-join
  (implies (r2ps-compact-parts-p kind parts)
           (equal (r2ps-compact-parse kind (r2ps-compact-join parts)) parts))
  :hints (("Goal" :in-theory (e/d (r2ps-compact-parts-p r2ps-compact-parse)
                                   (r2ps-compact-join r2ps-compact-split))
                  :cases ((consp parts)))))

(defthm r2ps-compact-parse-sound
  (let ((parts (r2ps-compact-parse kind wire)))
    (implies parts
             (and (stringp wire) (equal parts (r2ps-compact-split wire))
                  (r2ps-compact-segments-p parts)
                  (or (and (eq kind :jws) (equal (len parts) 3))
                      (and (eq kind :jwe) (equal (len parts) 5)))
                  (equal (r2ps-compact-join parts) wire))))
  :hints (("Goal" :in-theory (e/d (r2ps-compact-parts-p r2ps-compact-parse)
                                  (r2ps-compact-join r2ps-compact-split))))
  :rule-classes nil)

;; Both R2PS JWE modes use direct key management (draft lines 231, 243).
;; The second segment must exist and be empty. In the R2PS envelope,
;; the protected header, IV, encrypted inner JWS and tag are nonempty.
(defun r2ps-direct-jwe-p (wire)
  (declare (xargs :guard t))
  (let ((parts (r2ps-compact-parse :jwe wire)))
    (and (consp (car parts)) (null (cadr parts)) (consp (caddr parts))
         (consp (cadddr parts)) (consp (car (cddddr parts))))))

(defthm r2ps-compact-first-segment
  (implies (stringp wire)
           (equal (car (r2ps-compact-split wire))
                  (mv-nth 1 (split-chars (str::explode wire) #\.))))
  :hints (("Goal"
           :use ((:instance split-chars-correct-1
                            (char #\.) (chars (str::explode wire)))
                 (:instance split-chars-correct-2
                            (char #\.) (chars (str::explode wire))))
           :expand ((split-chars-repeatedly (str::explode wire) #\.))))
  :rule-classes nil)

(defthm r2ps-compact-first-segment-of-prefix
  (implies (and (character-listp head) (not (member #\. head))
                (character-listp suffix))
           (equal (car (r2ps-compact-split
                        (str::implode (append head (cons #\. suffix)))))
                  head)))

(defthm r2ps-compact-first-segment-alphabet
  (implies (r2ps-compact-parse kind wire)
           (r2ps-b64u-alphabet-p (car (r2ps-compact-split wire))))
  :hints (("Goal" :in-theory (enable r2ps-compact-parse r2ps-compact-parts-p)
                  :expand ((r2ps-compact-segments-p
                            (split-chars-repeatedly (str::explode wire) #\.))))))
