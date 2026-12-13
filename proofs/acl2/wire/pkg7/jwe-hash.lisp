;; Request binding, draft fc13cd4 lines 270-278. Hash the transmitted
;; encoded header (also JWE AAD), then use standard padded base64.
(in-package "ACL2")

(include-book "compact")
(include-book "kestrel/crypto/sha-2/sha-256" :dir :system)
(include-book "kestrel/utilities/strings/chars-codes" :dir :system)
(local (include-book "kestrel/bv-lists/unsigned-byte-listp" :dir :system))

(defthm r2ps-b64u-alphabet-is-ascii
  (implies (r2ps-b64u-alphabet-p xs)
           (unsigned-byte-listp 7 (chars=>nats xs)))
  :hints (("Goal" :induct (r2ps-b64u-alphabet-p xs)
                  :in-theory (enable chars=>nats unsigned-byte-p))))

(in-theory (disable r2ps-compact-split))

(defthm character-listp-of-r2ps-first-segment
  (implies (stringp wire)
           (character-listp (car (r2ps-compact-split wire))))
  :hints (("Goal" :use r2ps-compact-first-segment)))

(defun r2ps-jwe-aad (wire)
  (declare (xargs :guard (stringp wire)))
  (chars=>nats (car (r2ps-compact-split wire))))

(defthm r2ps-accepted-jwe-aad-is-ascii
  (implies (r2ps-compact-parse :jwe wire)
           (unsigned-byte-listp 7 (r2ps-jwe-aad wire)))
  :hints (("Goal" :use ((:instance r2ps-compact-first-segment-alphabet
                                   (kind :jwe))))))

(defthm r2ps-jwe-aad-before-first-dot
  (implies (stringp wire)
           (equal (r2ps-jwe-aad wire)
                  (chars=>nats (mv-nth 1 (split-chars (str::explode wire) #\.)))))
  :hints (("Goal" :use r2ps-compact-first-segment))
  :rule-classes nil)

(local
 (defthm r2ps-byte-listp-of-sha256
   (unsigned-byte-listp 8 (sha2::sha-256-bytes bytes))
   :hints (("Goal" :in-theory (enable unsigned-byte-listp-rewrite)))))

(local
 (defthm r2ps-octets-of-chars
   (all-unsigned-byte-p 8 (chars=>nats xs))
   :hints (("Goal" :in-theory (enable chars=>nats all-unsigned-byte-p
                                      unsigned-byte-p)))))

;; These two projections are intentionally independent of envelope validity.
;; The verifier below additionally rejects malformed framing and out-of-range
;; inputs. A digest is always 32 bytes on success. NIL denotes failure.
(defund r2ps-jwe-digest (wire)
  (declare (xargs :guard (stringp wire)))
  (let ((aad (r2ps-jwe-aad wire)))
    (and (<= (len aad) sha2::*sha-256-max-message-bytes*)
         (sha2::sha-256-bytes aad))))

(defthm r2ps-jwe-digest-size
  (implies (<= (len (r2ps-jwe-aad wire)) sha2::*sha-256-max-message-bytes*)
           (and (equal (len (r2ps-jwe-digest wire)) 32)
                (unsigned-byte-listp 8 (r2ps-jwe-digest wire))))
  :hints (("Goal" :in-theory (enable r2ps-jwe-digest))))

(defund r2ps-jwe-hash (wire)
  (declare (xargs :guard (stringp wire)
                  :guard-hints (("Goal" :in-theory (enable r2ps-jwe-digest)))))
  (let ((digest (r2ps-jwe-digest wire)))
    (and digest (r2ps-base64-encode (str::implode (nats=>chars digest))))))

(defthm r2ps-jwe-hash-only-first-segment
  (implies (equal (car (r2ps-compact-split x)) (car (r2ps-compact-split y)))
           (equal (r2ps-jwe-hash x) (r2ps-jwe-hash y)))
  :hints (("Goal" :in-theory (enable r2ps-jwe-hash r2ps-jwe-digest)))
  :rule-classes nil)

(local
 (defthm r2ps-sha256-nonempty
   (consp (sha2::sha-256-bytes bytes))
   :hints (("Goal" :use ((:instance sha2::len-of-sha-256-bytes (sha2::bytes bytes)))
                   :expand ((len (sha2::sha-256-bytes bytes)))
                   :in-theory (disable sha2::len-of-sha-256-bytes)))))

(defthm r2ps-jwe-hash-of-prefix
  (implies (and (r2ps-b64u-alphabet-p head)
                (<= (len head) sha2::*sha-256-max-message-bytes*)
                (character-listp suffix))
           (equal (r2ps-jwe-hash
                   (str::implode (append head (cons #\. suffix))))
                  (r2ps-base64-encode
                   (str::implode (nats=>chars (sha2::sha-256-bytes
                                               (chars=>nats head)))))))
  :hints (("Goal" :in-theory (enable r2ps-jwe-hash r2ps-jwe-digest)))
  :rule-classes nil)

(defun r2ps-check-jwe-hash (wire claimed)
  (declare (xargs :guard t))
  (and (stringp wire)
       (r2ps-direct-jwe-p wire)
       (stringp claimed)
       (equal claimed (r2ps-jwe-hash wire))))

(defthm r2ps-jwe-hash-rejects-mismatch
  (implies (not (equal claimed (r2ps-jwe-hash wire)))
           (not (r2ps-check-jwe-hash wire claimed))))

(defthm r2ps-jwe-hash-standard-base64
  (implies (<= (len (r2ps-jwe-aad wire)) sha2::*sha-256-max-message-bytes*)
           (equal (r2ps-base64-decode (r2ps-jwe-hash wire))
                  (mv t (str::implode (nats=>chars (r2ps-jwe-digest wire))))))
  :hints (("Goal" :in-theory (e/d (r2ps-jwe-hash r2ps-jwe-digest)
                                  (r2ps-base64-decode r2ps-base64-encode)))))

;; RFC 7515 §5.1. On a well-framed JWS the signing input is the original
;; transmitted header and payload joined by a single ASCII period.
(local
 (defthm r2ps-first-two-segments-typed
   (implies (character-list-listp parts)
            (and (character-listp (car parts)) (character-listp (cadr parts))))
   :hints (("Goal" :in-theory (enable character-list-listp)
                   :cases ((consp parts))))))

(defund r2ps-jws-signing-input (wire)
  (declare (xargs :guard t
                  :guard-hints (("Goal" :in-theory
                                 (enable r2ps-compact-parse r2ps-compact-split)))))
  (let ((parts (r2ps-compact-parse :jws wire)))
    (and parts (append (chars=>nats (car parts))
                       (cons 46 (chars=>nats (cadr parts)))))))

(defthm r2ps-jws-signing-input-of-join
  (implies (r2ps-compact-parts-p :jws parts)
           (equal (r2ps-jws-signing-input (r2ps-compact-join parts))
                  (append (chars=>nats (car parts))
                          (cons 46 (chars=>nats (cadr parts))))))
  :hints (("Goal" :in-theory (e/d (r2ps-jws-signing-input)
                                  (r2ps-compact-join))
                  :cases ((consp parts)))
          ("Subgoal 2" :in-theory (enable r2ps-compact-parts-p))))

(defthm r2ps-direct-jwe-framing
  (implies (r2ps-direct-jwe-p wire)
           (let ((parts (r2ps-compact-split wire)))
             (and (stringp wire)
                  (equal (len parts) 5)
                  (r2ps-compact-segments-p parts)
                  (consp (car parts)) (null (cadr parts))
                  (consp (caddr parts)) (consp (cadddr parts))
                  (consp (car (cddddr parts))))))
  :hints (("Goal" :in-theory (enable r2ps-compact-parse r2ps-compact-parts-p)))
  :rule-classes nil)

;; End-to-end statement for this framing layer. It does not claim
;; collision resistance, nor does the predicate validate header contents.
(defthm r2ps-direct-jwe-hash-check-iff
  (implies (and (r2ps-direct-jwe-p wire)
                (<= (len (r2ps-jwe-aad wire)) sha2::*sha-256-max-message-bytes*))
           (let* ((prefix (mv-nth 1 (split-chars (str::explode wire) #\.)))
                  (expected (sha2::sha-256-bytes (chars=>nats prefix))))
             (iff (r2ps-check-jwe-hash wire claimed)
                  (equal claimed (r2ps-base64-encode
                                  (str::implode (nats=>chars expected)))))))
  :hints (("Goal"
           :use (r2ps-direct-jwe-framing r2ps-jwe-aad-before-first-dot)
           :in-theory (e/d (r2ps-jwe-hash r2ps-jwe-digest)
                           (r2ps-direct-jwe-p r2ps-jwe-aad))))
  :rule-classes nil)
