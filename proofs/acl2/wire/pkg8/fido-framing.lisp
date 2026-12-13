;; R2PS W6.5. Pre-hash framing at draft lines 536, 577-598.
;; No claim here selects a wire profile, validates a point or assertion,
;; or transfers injectivity through a hash.

(in-package "ACL2")

(include-book "../pkg2/lp-fields")

;; The five unframed fields from the literal concatenation. The draft
;; leaves the component encodings to be resolved.
(defund r2ps-fido-raw (mode client server task sig)
  (declare (xargs :guard (and (byte-listp mode) (byte-listp client)
                              (byte-listp server) (byte-listp task)
                              (byte-listp sig))))
  (append mode client server task sig))

(local
 (defthm true-listp-when-byte-listp-for-fido
   (implies (byte-listp x) (true-listp x))))

;; One variable-length field can be recovered between a fixed-width
;; prefix and a fixed-width suffix. Equal total length forces equal task
;; length. Widths here are side information, not contained in the bytes.
(local
 (defthm r2ps-fido-suffix-cancel
   (implies (and (byte-listp x) (byte-listp y)
                 (equal (len s) (len s2)))
            (equal (equal (append x s) (append y s2))
                   (and (equal x y) (equal s s2))))
   :hints (("Goal"
            :cases ((equal (len x) (len y)))
            :use ((:instance (:theorem (implies (equal a b) (equal (len a) (len b))))
                             (a (append x s)) (b (append y s2))))))))

(defthm r2ps-fido-raw-fixed-width-unique
  (implies (and (byte-listp m) (byte-listp m2) (equal (len m) (len m2))
                (byte-listp c) (byte-listp c2) (equal (len c) (len c2))
                (byte-listp s) (byte-listp s2) (equal (len s) (len s2))
                (byte-listp a) (byte-listp a2)
                (byte-listp b) (byte-listp b2) (equal (len b) (len b2)))
           (equal (equal (r2ps-fido-raw m c s a b)
                         (r2ps-fido-raw m2 c2 s2 a2 b2))
                  (and (equal m m2) (equal c c2) (equal s s2)
                       (equal a a2) (equal b b2))))
  :rule-classes nil
  :hints (("Goal" :in-theory (enable r2ps-fido-raw))))

;; HKDF info is DST followed by a 32-byte SHA-256 digest. The split
;; does not depend on a particular character encoding of the DST.
(defund r2ps-fido-info (dst digest)
  (declare (xargs :guard (and (byte-listp dst) (byte-listp digest)
                              (equal (len digest) 32))))
  (and (byte-listp dst) (byte-listp digest) (equal (len digest) 32)
       (append dst digest)))

(defthm r2ps-fido-info-unique
  (implies (and (byte-listp d) (byte-listp d2)
                (byte-listp h) (byte-listp h2)
                (equal (len h) 32) (equal (len h2) 32))
           (equal (equal (r2ps-fido-info d h) (r2ps-fido-info d2 h2))
                  (and (equal d d2) (equal h h2))))
  :rule-classes nil
  :hints (("Goal" :in-theory (enable r2ps-fido-info))))

;; Candidate framing only. Each side fixes the width of each public
;; key in advance. These are shape checks on uncompressed encodings
;; for P-384 and P-521, not curve membership checks.
(defun r2ps-fido-epub-shapep (key width)
  (declare (xargs :guard t))
  (and (or (equal width 97) (equal width 133))
       (byte-listp key) (equal (len key) width)
       (consp key) (equal (car key) 4)))

(defund r2ps-fido-lp-task (mode client server task sig)
  (declare (xargs :guard (and (byte-listp mode) (byte-listp client)
                              (byte-listp server) (r2ps-lp-fieldp task)
                              (byte-listp sig))))
  (append mode client server (r2ps-lp-encode task) sig))

(defthm r2ps-fido-lp-task-unique
  (implies (and (byte-listp m) (byte-listp m2) (equal (len m) (len m2))
                (r2ps-fido-epub-shapep c cw) (r2ps-fido-epub-shapep c2 cw)
                (r2ps-fido-epub-shapep s sw) (r2ps-fido-epub-shapep s2 sw)
                (r2ps-lp-fieldp a) (r2ps-lp-fieldp a2)
                (byte-listp b) (byte-listp b2))
           (equal (equal (r2ps-fido-lp-task m c s a b)
                         (r2ps-fido-lp-task m2 c2 s2 a2 b2))
                  (and (equal m m2) (equal c c2) (equal s s2)
                       (equal a a2) (equal b b2))))
  :rule-classes nil
  :hints (("Goal"
           :use ((:instance r2ps-lp-prefix-unique
                            (x a) (y a2) (x-tail b) (y-tail b2)))
           :in-theory (enable r2ps-fido-lp-task))))

;; Other candidate: LP on every field. The checked encoder also rejects
;; any component whose length cannot be represented in four octets.
(defund r2ps-fido-lp-all (mode client server task sig)
  (declare (xargs :guard t))
  (r2ps-lp-encode-fields (list mode client server task sig)))

(defthm r2ps-fido-lp-all-round-trip
  (implies (and (r2ps-lp-fieldp m) (r2ps-lp-fieldp c) (r2ps-lp-fieldp s)
                (r2ps-lp-fieldp a) (r2ps-lp-fieldp b))
           (equal (r2ps-lp-parse-fields (mv-nth 1 (r2ps-fido-lp-all m c s a b)))
                  (mv t (list m c s a b))))
  :hints (("Goal" :in-theory (enable r2ps-fido-lp-all))))
