(in-package "ACL2")

(include-book "nist-curves")
(include-book "kestrel/bv-lists/packbv-and-unpackbv" :dir :system)
(include-book "kestrel/bv-lists/unsigned-byte-listp" :dir :system)

(local (include-book "kestrel/bv/bvchop" :dir :system))
(local (include-book "kestrel/lists-light/append" :dir :system))
(local (include-book "kestrel/lists-light/nthcdr" :dir :system))
(local (include-book "kestrel/lists-light/take" :dir :system))
(local (include-book "kestrel/typed-lists-light/integer-listp" :dir :system))

; SEC 1 v2.0 (2009), Sections 2.3.3 and 2.3.4, uncompressed form.
; https://www.secg.org/sec1-v2.pdf
(defund sec1-encode-affine (point width)
  (declare (xargs :guard (and (posp width)
                              (consp point)
                              (unsigned-byte-p (* 8 width) (car point))
                              (unsigned-byte-p (* 8 width) (cdr point)))))
  (cons #x04 (append (unpackbv width 8 (car point))
                    (unpackbv width 8 (cdr point)))))

(defund sec1-decode-affine (bytes width)
  (declare (xargs :guard (posp width)))
  (and (consp bytes)
       (eql (car bytes) #x04)
       (unsigned-byte-listp 8 (cdr bytes))
       (equal (len (cdr bytes)) (* 2 width))
       (cons (packbv width 8 (take width (cdr bytes)))
             (packbv width 8 (nthcdr width (cdr bytes))))))

(defthm sec1-decode-affine-of-encode
  (implies (and (posp width)
                (consp point)
                (unsigned-byte-p (* 8 width) (car point))
                (unsigned-byte-p (* 8 width) (cdr point)))
           (equal (sec1-decode-affine (sec1-encode-affine point width) width)
                  point))
  :hints (("Goal" :in-theory (enable sec1-decode-affine
                                     sec1-encode-affine))))

(defund p384-sec1-encode (point)
  (declare (xargs :guard t))
  (and (p384-valid-point-p point)
       (sec1-encode-affine point *p384-coordinate-bytes*)))

(defund p384-sec1-decode (bytes)
  (declare (xargs :guard t))
  (let ((point (sec1-decode-affine bytes *p384-coordinate-bytes*)))
    (and (p384-valid-point-p point) point)))

(defthm p384-sec1-decode-of-encode
  (implies (p384-valid-point-p point)
           (equal (p384-sec1-decode (p384-sec1-encode point))
                  point))
  :hints (("Goal" :in-theory (enable p384-sec1-decode p384-sec1-encode))))

(defund p521-sec1-encode (point)
  (declare (xargs :guard t))
  (and (p521-valid-point-p point)
       (sec1-encode-affine point *p521-coordinate-bytes*)))

(defund p521-sec1-decode (bytes)
  (declare (xargs :guard t))
  (let ((point (sec1-decode-affine bytes *p521-coordinate-bytes*)))
    (and (p521-valid-point-p point) point)))

(defthm p521-sec1-decode-of-encode
  (implies (p521-valid-point-p point)
           (equal (p521-sec1-decode (p521-sec1-encode point))
                  point))
  :hints (("Goal" :in-theory (enable p521-sec1-decode p521-sec1-encode))))
