;; W7.4. Closed header transfer from the W6.6 strict codec to G9.
(in-package "ACL2")
(include-book "../handlers/dispatch")
(include-book "../../model/g9-enforce")
(local (include-book "std/lists/sets" :dir :system))

(local
 (defthm r9-members
   (implies (alistp a)
            (iff (assoc-equal k a) (member-equal k (strip-cars a))))
   :hints (("Goal" :induct (assoc-equal k a)))))

(local
 (defthm r9-names
   (implies (alistp a)
            (equal (g9-names keys a) (subsetp-equal keys (strip-cars a))))
   :hints (("Goal" :induct (g9-names keys a)))))

(local
 (defthm r9-length
   (equal (len (strip-cars a)) (len a))
   :hints (("Goal" :induct (strip-cars a)))))

(local
 (defthm r9-cardinality
   (implies (and (wp-h-exact fields obj)
                 (no-duplicatesp-equal keys) (set-equiv fields keys))
            (g9-exact keys (cadr obj)))
   :hints (("Goal" :in-theory (e/d (wp-h-exact set-equiv) (g9-names no-duplicatesp-equal))
            :use ((:instance set-equiv-implies-equal-len-1-when-no-duplicatesp
                             (x keys) (y (strip-cars (cadr obj)))))))
   :rule-classes nil))

(local
 (defthm r9-field
   (implies (wp-h-exact fields obj)
            (equal (g9-field k (cadr obj)) (wp-h-get k obj)))
   :hints (("Goal" :in-theory (enable wp-h-exact wp-h-get g9-field)))
   :rule-classes ((:rewrite :match-free :all))))

(local
 (defthm r9-canonical-party
   (implies (wp-h-party x s)
            (equal (r2ps-base64url-encode s) x))
   :hints (("Goal" :in-theory (e/d (wp-h-party)
                                    (r2ps-base64url-encode r2ps-base64url-decode))
            :use ((:instance r2ps-base64url-accepted-is-canonical (encoded x)))))
   :rule-classes nil))

(local
 (defthm r9-sized-string
   (implies (wp-h-sized x w) (stringp x))
   :hints (("Goal" :in-theory (enable wp-h-sized r2ps-base64url-decode)))
   :rule-classes ((:rewrite :match-free :all))))

(local
 (defthm r9-object
   (implies (wp-h-exact fields obj) (equal (car obj) :object))
   :hints (("Goal" :in-theory (enable wp-h-exact)))
   :rule-classes ((:rewrite :match-free :all))))

(local
 (defthm r9-jwk
   (implies (and (not (wp-h-epk-error obj "P-384"))
                 (equal (g9-key :request-epk cfg) obj)
                 (equal (g9-selected :request-epk cfg) :s384))
            (g9-jwk obj :request-epk cfg))
   :hints (("Goal" :in-theory (e/d (wp-h-epk-error g9-jwk)
                                    (g9-key g9-selected g9-exact))
            :use ((:instance r9-cardinality
                             (fields '("kty" "crv" "x" "y"))
                             (keys '("kty" "crv" "x" "y"))))))
   :rule-classes nil))

(defthm r9-inner
  (implies (and (g9-req p)
                (equal (g9-selected :csk cfg) :s384)
                (not (wp-inner-error inner :request "ES384" (g9-kid :csk cfg))))
           (g9-inner-ok inner p cfg))
  :hints (("Goal" :in-theory (e/d (wp-inner-error g9-inner-ok g9-jws-fields)
                                    (g9-selected g9-kid g9-exact
                                     r2ps-open-compact r2ps-compact-parse))
           :use ((:instance r9-cardinality
                            (obj (car (r2ps-open-compact :jws inner)))
                            (keys '("typ" "alg" "kid"))
                            (fields '("typ" "alg" "kid"))))))
  :rule-classes nil)

(defund r9-epk (wire)
  (wp-h-get "epk" (car (r2ps-open-compact :jwe wire))))

(local
 (defthm r9-index (equal (nth 1 x) (cadr x))
   :hints (("Goal" :expand ((nth 1 x) (nth 0 (cdr x)))))))

(defthm r9-direct
  (implies (and (g9-direct p)
                (not (wp-outer-error wire :request :2fa "P-384"
                                     (g9-kid :direct cfg) client ctx)))
           (g9-outer-ok wire p cfg))
  :hints (("Goal" :in-theory (e/d (wp-outer-error wp-h-direct-error
                                                  g9-outer-ok g9-jwe-fields)
                                   (g9-kid g9-exact r2ps-open-compact r2ps-compact-parse))
           :use ((:instance r9-cardinality
                            (obj (car (r2ps-open-compact :jwe wire)))
                            (keys '("typ" "alg" "enc" "cty" "kid"))
                            (fields '("typ" "cty" "enc" "alg" "kid"))))))
  :rule-classes nil)

(defthm r9-agreement
  (implies (and (g9-req p) (not (g9-direct p))
                (equal (g9-key :request-epk cfg) (r9-epk wire))
                (equal (g9-selected :request-epk cfg) :s384)
                (not (wp-outer-error wire :request :1fa "P-384"
                                     (g9-kid :sak cfg) (cadr cfg) (car cfg))))
           (g9-outer-ok wire p cfg))
  :hints (("Goal" :in-theory (e/d (wp-outer-error wp-h-agreement-error
                                                 g9-outer-ok g9-jwe-fields r9-epk)
                                   (g9-kid g9-key g9-selected g9-exact
                                    r2ps-open-compact r2ps-compact-parse
                                    r2ps-base64url-encode))
           :use ((:instance r9-cardinality
                            (obj (car (r2ps-open-compact :jwe wire)))
                            (keys '("typ" "alg" "enc" "cty" "kid" "epk" "apu" "apv"))
                            (fields '("typ" "cty" "enc" "alg" "kid" "epk" "apu" "apv")))
                 (:instance r9-jwk (obj (r9-epk wire)))
                 (:instance r9-canonical-party
                            (x (wp-h-get "apu" (car (r2ps-open-compact :jwe wire))))
                            (s (cadr cfg)))
                 (:instance r9-canonical-party
                            (x (wp-h-get "apv" (car (r2ps-open-compact :jwe wire))))
                            (s (car cfg))))))
  :rule-classes nil)
