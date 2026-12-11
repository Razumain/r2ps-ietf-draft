;; JOSE ECDH-ES Concat KDF, RFC 7518 (May 2015), Section 4.6.2.
;; https://www.rfc-editor.org/rfc/rfc7518#section-4.6.2

(in-package "ACL2")

(include-book "../../../wire/pkg2/lp")
(include-book "kestrel/crypto/sha-2/sha-256" :dir :system)

(defun r2ps-jose-kdf-key-octetsp (key-octets)
  (declare (xargs :guard t))
  (and (posp key-octets) (<= key-octets 32)))

(defun r2ps-jose-kdf-info-inputsp (algorithm-id party-u party-v key-octets)
  (declare (xargs :guard t))
  (and (r2ps-lp-fieldp algorithm-id)
       (r2ps-lp-fieldp party-u)
       (r2ps-lp-fieldp party-v)
       (r2ps-jose-kdf-key-octetsp key-octets)))

;; The party inputs are the decoded octets. NIL represents an omitted
;; header parameter for this construction. Header validation is upstream.
(defund r2ps-jose-concat-other-info (algorithm-id party-u party-v key-octets)
  (declare (xargs :guard (r2ps-jose-kdf-info-inputsp
                         algorithm-id party-u party-v key-octets)))
  (append (r2ps-lp-encode algorithm-id)
          (r2ps-lp-encode party-u)
          (r2ps-lp-encode party-v)
          (unpackbv 4 8 (* 8 key-octets))))

(defthm byte-listp-of-r2ps-jose-concat-other-info
  (byte-listp (r2ps-jose-concat-other-info algorithm-id party-u party-v key-octets))
  :hints (("Goal" :in-theory (enable r2ps-jose-concat-other-info))))

(defthm len-of-r2ps-jose-concat-other-info
  (implies (and (r2ps-lp-fieldp algorithm-id)
                (r2ps-lp-fieldp party-u)
                (r2ps-lp-fieldp party-v))
           (equal (len (r2ps-jose-concat-other-info
                        algorithm-id party-u party-v key-octets))
                  (+ 16 (len algorithm-id) (len party-u) (len party-v))))
  :hints (("Goal" :in-theory (enable r2ps-jose-concat-other-info))))

;; An output of at most 32 octets takes one SHA-256 round.
(defund r2ps-jose-concat-hash-input (z algorithm-id party-u party-v key-octets)
  (declare (xargs :guard (and (byte-listp z)
                              (r2ps-jose-kdf-info-inputsp
                               algorithm-id party-u party-v key-octets))))
  (append '(0 0 0 1)
          z
          (r2ps-jose-concat-other-info algorithm-id party-u party-v key-octets)))

(defthm byte-listp-of-r2ps-jose-concat-hash-input
  (implies (byte-listp z)
           (byte-listp (r2ps-jose-concat-hash-input
                        z algorithm-id party-u party-v key-octets)))
  :hints (("Goal" :in-theory (enable r2ps-jose-concat-hash-input))))

(defthm len-of-r2ps-jose-concat-hash-input
  (implies (and (r2ps-lp-fieldp algorithm-id)
                (r2ps-lp-fieldp party-u)
                (r2ps-lp-fieldp party-v))
           (equal (len (r2ps-jose-concat-hash-input
                        z algorithm-id party-u party-v key-octets))
                  (+ 20 (len z) (len algorithm-id) (len party-u) (len party-v))))
  :hints (("Goal" :in-theory (enable r2ps-jose-concat-hash-input))))

(defun r2ps-jose-concat-kdf-inputsp (z algorithm-id party-u party-v key-octets)
  (declare (xargs :guard t))
  (and (consp z)
       (byte-listp z)
       (r2ps-jose-kdf-info-inputsp algorithm-id party-u party-v key-octets)
       (<= (+ 20 (len z) (len algorithm-id) (len party-u) (len party-v))
           sha2::*sha-256-max-message-bytes*)))

(local
 (defthm all-unsigned-byte-p-when-byte-listp-for-jose
   (implies (byte-listp octets)
            (all-unsigned-byte-p 8 octets))
   :hints (("Goal" :in-theory (enable all-unsigned-byte-p byte-listp bytep)))))

(local
 (defthm true-listp-when-byte-listp-for-jose
   (implies (byte-listp octets)
            (true-listp octets))))

;; Derive the leftmost KEY-OCTETS from the one-round digest. NIL signals
;; rejection since every supported key has a positive length.
(defund r2ps-jose-concat-kdf (z algorithm-id party-u party-v key-octets)
  (declare (xargs :guard t))
  (if (r2ps-jose-concat-kdf-inputsp z algorithm-id party-u party-v key-octets)
      (take key-octets
            (sha2::sha-256-bytes
             (r2ps-jose-concat-hash-input z algorithm-id party-u party-v key-octets)))
    nil))

(defthm len-of-r2ps-jose-concat-kdf
  (equal (len (r2ps-jose-concat-kdf z algorithm-id party-u party-v key-octets))
         (if (r2ps-jose-concat-kdf-inputsp z algorithm-id party-u party-v key-octets)
             key-octets
           0))
  :hints (("Goal" :in-theory (enable r2ps-jose-concat-kdf))))

;; The ASCII octets of the JOSE "enc" value A256GCM.
(defconst *r2ps-jose-a256gcm-algorithm-id* '(65 50 53 54 71 67 77))

(defund r2ps-jose-a256gcm-key (z party-u party-v)
  (declare (xargs :guard t))
  (r2ps-jose-concat-kdf z *r2ps-jose-a256gcm-algorithm-id* party-u party-v 32))

(defthm len-of-r2ps-jose-a256gcm-key
  (implies (r2ps-jose-concat-kdf-inputsp
            z *r2ps-jose-a256gcm-algorithm-id* party-u party-v 32)
           (equal (len (r2ps-jose-a256gcm-key z party-u party-v))
                  32))
  :hints (("Goal" :in-theory (enable r2ps-jose-a256gcm-key))))
