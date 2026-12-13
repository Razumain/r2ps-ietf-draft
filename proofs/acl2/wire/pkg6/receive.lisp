;; RFC 8259 §§4, 8 and JOSE RFCs 7515/7516 §4.
;; NIL signals rejection. JSON null is :NULL. Preserve raw input elsewhere.
(in-package "ACL2")
(include-book "domain")

(defund r2ps-read-json (text)
  (declare (xargs :guard t :guard-hints (("Goal" :in-theory (enable r2ps-utf8-stringp)))))
  (and (r2ps-utf8-stringp text)
       (mv-let (err x) (parse-string-as-json text)
         (and (not err) (r2ps-json-valuep x) x))))

(defthm r2ps-read-json-success
  (implies (r2ps-read-json text)
           (and (r2ps-utf8-stringp text)
                (not (mv-nth 0 (parse-string-as-json text)))
                (parsed-json-valuep (r2ps-read-json text))
                (r2ps-json-valuep (r2ps-read-json text))))
  :hints (("Goal" :in-theory (enable r2ps-read-json r2ps-utf8-stringp)))
  :rule-classes nil)

(defthm r2ps-read-json-nested-names-unique
  (implies (equal (car (r2ps-json-at path (r2ps-read-json text))) :object)
           (no-duplicatesp-equal
            (strip-cars (cadr (r2ps-json-at path (r2ps-read-json text))))))
  :hints (("Goal"
           :cases ((r2ps-read-json text)
                   (not (r2ps-json-at path (r2ps-read-json text))))
           :use (r2ps-read-json-success
                 (:instance r2ps-json-at-valid (x (r2ps-read-json text)))
                 (:instance r2ps-json-object-unique-names
                            (x (r2ps-json-at path (r2ps-read-json text)))))))
  :rule-classes nil)

(defund r2ps-read-jose-header (text)
  (declare (xargs :guard t))
  (let ((x (r2ps-read-json text)))
    (and (consp x) (eq (car x) :object) x)))

;; Generic p_data shape from draft lines 341/348. State-specific
;; requirements, presence/absence and required header fields are W6.6.
(defund r2ps-p-data-p (x)
  (declare (xargs :guard t))
  (and (r2ps-json-valuep x)
       (or (stringp x) (eq x :null) (and (consp x) (eq (car x) :object)))))

(defthm r2ps-jose-header-unique
  (implies (r2ps-read-jose-header text)
           (and (equal (car (r2ps-read-jose-header text)) :object)
                (no-duplicatesp-equal (strip-cars (cadr (r2ps-read-jose-header text))))))
  :hints (("Goal" :in-theory (enable r2ps-read-jose-header)
           :use (r2ps-read-json-success)))
  :rule-classes nil)

(defthm r2ps-p-data-object-unique
  (implies (and (r2ps-p-data-p x) (equal (car x) :object))
           (no-duplicatesp-equal (strip-cars (cadr x))))
  :hints (("Goal" :in-theory (enable r2ps-p-data-p))))
