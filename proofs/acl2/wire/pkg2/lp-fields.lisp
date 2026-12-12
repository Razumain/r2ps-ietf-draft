;; Concatenation and complete parsing of R2PS LP fields.

(in-package "ACL2")

(include-book "lp")

(defun r2ps-lp-field-listp (fields)
  (declare (xargs :guard t))
  (if (consp fields)
      (and (r2ps-lp-fieldp (car fields))
           (r2ps-lp-field-listp (cdr fields)))
    (null fields)))

(defund r2ps-lp-concat (fields)
  (declare (xargs :guard (r2ps-lp-field-listp fields)))
  (if (consp fields)
      (append (r2ps-lp-encode (car fields))
              (r2ps-lp-concat (cdr fields)))
    nil))

(defthm byte-listp-of-r2ps-lp-concat
  (byte-listp (r2ps-lp-concat fields))
  :hints (("Goal" :in-theory (enable r2ps-lp-concat))))

;; The success flag distinguishes an empty sequence from rejection.
(defund r2ps-lp-encode-fields (fields)
  (declare (xargs :guard t))
  (if (r2ps-lp-field-listp fields)
      (mv t (r2ps-lp-concat fields))
    (mv nil nil)))

(defund r2ps-lp-parse-fields-aux (bytes available)
  (declare (xargs :guard (and (byte-listp bytes)
                              (natp available)
                              (equal available (len bytes)))
                  :measure (nfix available)))
  (if (zp available)
      (mv t nil)
    (mv-let (field-okp field tail)
      (r2ps-lp-parse-field-aux bytes available)
      (if field-okp
          (mv-let (tail-okp fields)
            (r2ps-lp-parse-fields-aux tail (+ -4 available (- (len field))))
            (if tail-okp (mv t (cons field fields)) (mv nil nil)))
        (mv nil nil)))))

(defund r2ps-lp-parse-fields (bytes)
  (declare (xargs :guard t))
  (if (byte-listp bytes)
      (r2ps-lp-parse-fields-aux bytes (len bytes))
    (mv nil nil)))

(local
 (defthm r2ps-lp-cancel-length
   (equal (+ (len field) (- (len field)) (len tail))
          (len tail))))

(local
 (defthm r2ps-lp-parse-fields-aux-of-prefix
   (implies (r2ps-lp-fieldp field)
            (equal (r2ps-lp-parse-fields-aux
                    (append (r2ps-lp-encode field) tail)
                    (+ 4 (len field) (len tail)))
                   (mv-let (okp fields)
                     (r2ps-lp-parse-fields-aux tail (len tail))
                     (if okp
                         (mv t (cons field fields))
                       (mv nil nil)))))
   :hints (("Goal"
            :expand ((r2ps-lp-parse-fields-aux
                      (append (r2ps-lp-encode field) tail)
                      (+ 4 (len field) (len tail))))
            :in-theory (disable r2ps-lp-fieldp)))))

(local
 (defthm r2ps-lp-parse-fields-aux-of-concat
   (implies (r2ps-lp-field-listp fields)
            (equal (r2ps-lp-parse-fields-aux (r2ps-lp-concat fields)
                                             (len (r2ps-lp-concat fields)))
                   (mv t fields)))
   :hints (("Goal" :induct (r2ps-lp-concat fields)
                   :in-theory (e/d (r2ps-lp-concat)
                                    (r2ps-lp-fieldp))))))

(defthm r2ps-lp-parse-fields-of-concat
  (implies (r2ps-lp-field-listp fields)
           (equal (r2ps-lp-parse-fields (r2ps-lp-concat fields))
                  (mv t fields)))
  :hints (("Goal" :in-theory (enable r2ps-lp-parse-fields))))

(defthm r2ps-lp-parse-fields-of-encode-fields
  (implies (r2ps-lp-field-listp fields)
           (equal (r2ps-lp-parse-fields
                   (mv-nth 1 (r2ps-lp-encode-fields fields)))
                  (mv t fields)))
  :hints (("Goal" :in-theory (enable r2ps-lp-encode-fields))))

(defthm r2ps-lp-concat-injective
  (implies (and (r2ps-lp-field-listp x)
                (r2ps-lp-field-listp y))
           (equal (equal (r2ps-lp-concat x) (r2ps-lp-concat y))
                  (equal x y)))
  :rule-classes nil
  :hints (("Goal"
           :use ((:instance r2ps-lp-parse-fields-of-concat (fields x))
                 (:instance r2ps-lp-parse-fields-of-concat (fields y)))
           :in-theory (disable r2ps-lp-parse-fields-of-concat))))
