; W4.3 provisional G8, PLAN 2, GOALS b7ae03c. Draft lines 215-229.
; Identifiers are configured octet strings. Character normalization
; belongs at provisioning, before this interface.
(in-package "ACL2")
(include-book "../wire/pkg2/base64url")
(include-book "../wire/pkg8/transcripts")
(include-book "kestrel/utilities/strings/chars-codes" :dir :system)

(defund cx-octets (s) (chars=>nats (str::explode s)))
(defund cx-idp (s)
  (and (stringp s) (not (equal s ""))
       (r2ps-lp-fieldp (cx-octets s))))
(defthm cx-id-string
  (implies (cx-idp s) (stringp s))
  :hints (("Goal" :in-theory (enable cx-idp)))
  :rule-classes (:rewrite :forward-chaining))
(defthm cx-byte-roundtrip
  (implies (stringp s)
           (equal (str::implode (nats=>chars (cx-octets s))) s))
  :hints (("Goal" :in-theory (enable cx-octets))))
(defthm cx-byte-injective
  (implies (and (stringp x) (stringp y))
           (equal (equal (cx-octets x) (cx-octets y)) (equal x y)))
  :hints (("Goal" :use ((:instance cx-byte-roundtrip (s x))
                        (:instance cx-byte-roundtrip (s y)))
           :in-theory (disable cx-byte-roundtrip))))
(in-theory (disable r2ps-base64url-encode r2ps-base64url-decode))

; apu then apv. A response reverses the order. The direction is
; authenticated separately, even when both identifiers are equal.
(defund cx-party (requestp c x)
  (list (r2ps-base64url-encode (if requestp x c))
        (r2ps-base64url-encode (if requestp c x))))
(defthm cx-party-decoded
  (implies (and (cx-idp c) (cx-idp x))
           (let ((pair (cx-party req c x)))
             (and (equal (r2ps-base64url-decode (car pair)) (mv t (if req x c)))
                  (equal (r2ps-base64url-decode (cadr pair)) (mv t (if req c x))))))
  :hints (("Goal" :in-theory (enable cx-party))))
(defthm cx-party-binding
  (implies (and (cx-idp c) (cx-idp d) (cx-idp x) (cx-idp y)
                (equal (cx-party req c x) (cx-party req d y)))
           (and (equal c d) (equal x y)))
  :hints (("Goal" :in-theory (enable cx-party)))
  :rule-classes nil)

; AlgorithmID is the octets of A256GCM. KeyDataLen is 256 bits.
(defconst *cx-alg* '(65 50 53 54 71 67 77))
(defund cx-info (req c x)
  (r2ps-jose-concat-other-info *cx-alg* (cx-octets (if req x c))
                               (cx-octets (if req c x)) 32))
(defthm cx-info-recover
  (implies (and (cx-idp c) (cx-idp x))
           (equal (r2ps-parse-jose-info (cx-info req c x) 32)
                  (mv t (list *cx-alg* (cx-octets (if req x c))
                              (cx-octets (if req c x))))))
  :hints (("Goal" :in-theory (enable cx-idp cx-info))))
(defthm cx-info-binding
  (implies (and (cx-idp c) (cx-idp d) (cx-idp x) (cx-idp y)
                (equal (cx-info req c x) (cx-info req d y)))
           (and (equal c d) (equal x y)))
  :hints (("Goal" :use (cx-info-recover (:instance cx-info-recover (c d) (x y)))
           :in-theory (disable cx-info-recover)))
  :rule-classes nil)
