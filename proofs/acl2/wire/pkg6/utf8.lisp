;; RFC 3629 / RFC 8259 §8. ACL2 strings here are octets, not scalar lists.
(in-package "ACL2")
(include-book "unicode/utf8-decode" :dir :system)

(defund r2ps-utf8p (bytes)
  (declare (xargs :guard t))
  (and (unsigned-byte-listp 8 bytes)
       (mv-let (ok sizes) (utf8-partition bytes)
         (declare (ignore sizes)) ok)))

(defthm r2ps-utf8-scalar-decode
  (implies (r2ps-utf8p bytes)
           (ustring? (utf8=>ustring bytes)))
  :hints (("Goal" :in-theory (enable r2ps-utf8p utf8=>ustring
                                      ustring?-of-utf8-string=>ustring))))

(defthm r2ps-utf8-round-trip
  (implies (r2ps-utf8p bytes)
           (equal (ustring=>utf8 (utf8=>ustring bytes)) bytes))
  :hints (("Goal" :in-theory (enable r2ps-utf8p))))

(defthm r2ps-utf8-unique
  (implies (and (r2ps-utf8p a) (r2ps-utf8p b))
           (equal (equal (utf8=>ustring a) (utf8=>ustring b))
                  (equal a b)))
  :hints (("Goal" :use ((:instance r2ps-utf8-round-trip (bytes a))
                        (:instance r2ps-utf8-round-trip (bytes b)))
           :in-theory (disable r2ps-utf8-round-trip))))

(defund r2ps-utf8-stringp (x)
  (declare (xargs :guard t))
  (and (stringp x) (r2ps-utf8p (ustring x))))
