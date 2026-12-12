;; R2PS DE-PWD LP(x), draft-santesson-r2ps.md, "Device enhanced
;; passwords using P-256", baseline revision b1310f7.

(in-package "ACL2")

(include-book "kestrel/bv-lists/packbv-and-unpackbv" :dir :system)
(include-book "kestrel/bv/bvchop" :dir :system)
(include-book "kestrel/lists-light/append" :dir :system)
(include-book "kestrel/lists-light/nthcdr" :dir :system)
(include-book "std/lists/take" :dir :system)

(defun r2ps-lp-fieldp (octets)
  (declare (xargs :guard t))
  (and (byte-listp octets)
       (unsigned-byte-p 32 (len octets))))

;; NIL is an unambiguous rejection result for a single LP field.
(defund r2ps-lp-encode (octets)
  (declare (xargs :guard t))
  (and (r2ps-lp-fieldp octets)
       (append (unpackbv 4 8 (len octets)) octets)))

(defthm r2ps-lp-encode-rejects-overlong
  (implies (<= (expt 2 32) (len octets))
           (not (r2ps-lp-encode octets)))
  :hints (("Goal" :in-theory (enable r2ps-lp-encode unsigned-byte-p))))

(defthm true-listp-of-r2ps-lp-encode
  (true-listp (r2ps-lp-encode octets))
  :rule-classes :type-prescription
  :hints (("Goal" :in-theory (enable r2ps-lp-encode))))

(defthm byte-listp-of-r2ps-lp-encode
  (byte-listp (r2ps-lp-encode octets))
  :hints (("Goal" :in-theory (enable r2ps-lp-encode))))

(defthm len-of-r2ps-lp-encode
  (implies (r2ps-lp-fieldp octets)
           (equal (len (r2ps-lp-encode octets))
                  (+ 4 (len octets))))
  :hints (("Goal" :in-theory (enable r2ps-lp-encode))))

(local
 (defthm integer-listp-when-byte-listp-for-lp
   (implies (byte-listp x)
            (integer-listp x))
   :hints (("Goal" :in-theory (enable byte-listp bytep)))))

;; The available octet count is maintained by the sequence parser.
;; Check the prefix and payload bounds before allocating the payload.
(defund r2ps-lp-parse-field-aux (bytes available)
  (declare (xargs :guard (and (byte-listp bytes)
                              (natp available)
                              (equal available (len bytes)))))
  (if (< available 4)
      (mv nil nil nil)
    (let* ((size (packbv 4 8 (take 4 bytes)))
           (body (nthcdr 4 bytes)))
      (if (< (- available 4) size)
          (mv nil nil nil)
        (mv t (take size body) (nthcdr size body))))))

(defthm byte-listp-of-r2ps-lp-parse-field-tail
  (implies (byte-listp bytes)
           (byte-listp
            (mv-nth 2 (r2ps-lp-parse-field-aux bytes available))))
  :hints (("Goal" :in-theory (enable r2ps-lp-parse-field-aux))))

(defthm len-of-r2ps-lp-parse-field-tail
  (implies (and (equal available (len bytes))
                (mv-nth 0 (r2ps-lp-parse-field-aux bytes available)))
           (equal (len (mv-nth 2 (r2ps-lp-parse-field-aux bytes available)))
                  (+ -4 available
                     (- (len (mv-nth 1
                                  (r2ps-lp-parse-field-aux bytes available)))))))
  :hints (("Goal" :in-theory (enable r2ps-lp-parse-field-aux))))

(defthm r2ps-lp-parse-field-decreases-available
  (implies (and (natp available)
                (mv-nth 0 (r2ps-lp-parse-field-aux bytes available)))
           (and (natp (+ -4 available
                         (- (len (mv-nth 1
                                      (r2ps-lp-parse-field-aux bytes available))))))
                (< (+ -4 available
                      (- (len (mv-nth 1
                                   (r2ps-lp-parse-field-aux bytes available)))))
                   available)))
  :rule-classes :rewrite
  :hints (("Goal" :in-theory (enable r2ps-lp-parse-field-aux))))

(defthm r2ps-lp-parse-field-aux-of-prefix
  (implies (r2ps-lp-fieldp field)
           (equal
            (r2ps-lp-parse-field-aux
             (append (r2ps-lp-encode field) tail)
             (+ 4 (len field) (len tail)))
            (mv t field tail)))
  :hints (("Goal" :in-theory (enable r2ps-lp-encode r2ps-lp-parse-field-aux))))

;; Return success, the first field, and the unconsumed octets.
(defund r2ps-lp-parse-field (bytes)
  (declare (xargs :guard t))
  (if (byte-listp bytes)
      (r2ps-lp-parse-field-aux bytes (len bytes))
    (mv nil nil nil)))

(defthm r2ps-lp-parse-field-of-prefix
  (implies (and (r2ps-lp-fieldp field)
                (byte-listp tail))
           (equal (r2ps-lp-parse-field (append (r2ps-lp-encode field) tail))
                  (mv t field tail)))
  :hints (("Goal" :in-theory (enable r2ps-lp-parse-field))))

(defthm r2ps-lp-prefix-unique
  (implies (and (r2ps-lp-fieldp x)
                (r2ps-lp-fieldp y)
                (byte-listp x-tail)
                (byte-listp y-tail))
           (equal (equal (append (r2ps-lp-encode x) x-tail)
                         (append (r2ps-lp-encode y) y-tail))
                  (and (equal x y) (equal x-tail y-tail))))
  :rule-classes nil
  :hints (("Goal"
           :use ((:instance r2ps-lp-parse-field-of-prefix
                            (field x) (tail x-tail))
                 (:instance r2ps-lp-parse-field-of-prefix
                            (field y) (tail y-tail)))
           :in-theory (disable r2ps-lp-parse-field-of-prefix))))

(defthm r2ps-lp-encode-injective
  (implies (and (r2ps-lp-fieldp x)
                (r2ps-lp-fieldp y))
           (equal (equal (r2ps-lp-encode x) (r2ps-lp-encode y))
                  (equal x y)))
  :rule-classes nil
  :hints (("Goal"
           :use (:instance r2ps-lp-prefix-unique
                           (x-tail nil) (y-tail nil)))))
