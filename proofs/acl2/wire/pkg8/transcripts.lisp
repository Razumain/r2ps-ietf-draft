;; R2PS W6.5. Byte-level framing, draft-santesson-r2ps.md at fc13cd4.
;; Inputs here are octets after the caller has resolved the character
;; encoding, JOSE decoding, curve suite and direction.

(in-package "ACL2")

(include-book "../pkg2/lp-fields")
(include-book "../../attachments/pkg4/kdf/concat-kdf")

;; DE-PWD HKDF-Expand info, lines 691-708. Both identifiers must fit
;; in a 32-bit length. The success flag is separate from the bytes.
(defund r2ps-de-pwd-info (context client-id)
  (declare (xargs :guard t))
  (r2ps-lp-encode-fields (list context client-id)))

(defthm r2ps-de-pwd-info-rejects-invalid-fields
  (implies (not (and (r2ps-lp-fieldp context) (r2ps-lp-fieldp client-id)))
           (equal (r2ps-de-pwd-info context client-id) (mv nil nil)))
  :hints (("Goal" :in-theory (enable r2ps-de-pwd-info r2ps-lp-encode-fields))))

(defthm r2ps-de-pwd-info-layout
  (implies (and (r2ps-lp-fieldp context) (r2ps-lp-fieldp client-id))
           (equal (r2ps-de-pwd-info context client-id)
                  (mv t (append (r2ps-lp-encode context)
                                (r2ps-lp-encode client-id)))))
  :rule-classes nil
  :hints (("Goal" :in-theory (enable r2ps-de-pwd-info
                                     r2ps-lp-encode-fields r2ps-lp-concat))))

(defthm r2ps-de-pwd-info-round-trip
  (implies (and (r2ps-lp-fieldp context) (r2ps-lp-fieldp client-id))
           (equal (r2ps-lp-parse-fields (mv-nth 1 (r2ps-de-pwd-info context client-id)))
                  (mv t (list context client-id))))
  :hints (("Goal" :in-theory (enable r2ps-de-pwd-info))))

;; Direct ECDH-ES (lines 215-229). Z has a suite-specific width.
;; RFC 7518 section 4.6.2: 1 || Z || LP(alg) || LP(U) || LP(V) || bits.
;; Reuse the night-1 hash input exactly. Check both fixed fields (one
;; round and the agreed output length), and consume the whole input.
(defund r2ps-parse-jose-info (bytes key-octets)
  (declare (xargs :guard t))
  (mv-let (ok1 alg rest1) (r2ps-lp-parse-field bytes)
    (mv-let (ok2 u rest2) (r2ps-lp-parse-field rest1)
      (mv-let (ok3 v rest3) (r2ps-lp-parse-field rest2)
        (if (and ok1 ok2 ok3
                 (r2ps-jose-kdf-key-octetsp key-octets)
                 (equal rest3 (unpackbv 4 8 (* 8 key-octets))))
            (mv t (list alg u v))
          (mv nil nil))))))

(defthm r2ps-jose-info-round-trip
  (implies (r2ps-jose-kdf-info-inputsp alg u v key-octets)
           (equal (r2ps-parse-jose-info
                   (r2ps-jose-concat-other-info alg u v key-octets) key-octets)
                  (mv t (list alg u v))))
  :hints (("Goal"
           :in-theory (enable r2ps-jose-concat-other-info r2ps-parse-jose-info))))

(defund r2ps-parse-jose-hash-input (bytes z-width key-octets)
  (declare (xargs :guard t))
  (if (and (byte-listp bytes) (posp z-width)
           (<= (+ 4 z-width) (len bytes))
           (equal (take 4 bytes) '(0 0 0 1)))
      (let ((body (nthcdr 4 bytes)))
        (mv-let (ok fields)
          (r2ps-parse-jose-info (nthcdr z-width body) key-octets)
          (if ok (mv t (cons (take z-width body) fields)) (mv nil nil))))
    (mv nil nil)))

(local
 (defthm true-listp-when-byte-listp-for-transcripts
   (implies (byte-listp x) (true-listp x))))

(defthm r2ps-jose-hash-input-round-trip
  (implies (r2ps-jose-concat-kdf-inputsp z alg u v key-octets)
           (equal (r2ps-parse-jose-hash-input
                   (r2ps-jose-concat-hash-input z alg u v key-octets)
                   (len z) key-octets)
                  (mv t (list z alg u v))))
  :hints (("Goal" :in-theory (enable r2ps-parse-jose-hash-input
                                     r2ps-jose-concat-hash-input))))
