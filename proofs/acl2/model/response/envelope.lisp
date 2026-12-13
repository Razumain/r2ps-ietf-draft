;; G4 positive response envelope, GOALS bb150a6 lines 745-753.
;; Draft fc13cd4 lines 218-262 and 292-304. FIX selects the response
;; jwe_hash proposal at 4ef7081. Service schemas and pending records
;; are external. Neither a request type nor an origin event is encoded.
;;
;; A = (peer nonce mode sid data iat header), peer = (server ctx client reg).
;; Key references name abstract, scoped roles. Their labels do not give
;; public access to the keys. Ideal signatures and AEAD are constructors,
;; not proofs of origin. C2/C3 and the authenticated configuration supply
;; those premises at the trace layer.

(in-package "ACL2")
(include-book "../../spike/channel")

;; Total field lookup even on untrusted terms.
(defun ra-field (n xs)
  (declare (xargs :guard (natp n)))
  (if (true-listp xs) (nth n xs) nil))

(defun ra-scope-p (p)
  (declare (xargs :guard t))
  (and (true-listp p) (equal (len p) 4)
       (not (equal (nth 0 p) nil)) (not (equal (nth 1 p) nil))
       (not (equal (nth 2 p) nil)) (not (equal (nth 3 p) nil))))

(defun ra-ssk (peer)
  (declare (xargs :guard t))
  (list :ssk (ra-field 0 peer) (ra-field 1 peer)))

(defun ra-cak (peer)
  (declare (xargs :guard t))
  (list :cak (ra-field 1 peer) (ra-field 2 peer) (ra-field 3 peer)))

;; Order for 1FA: typ, alg, enc, epk, kid, apu, apv, cty.
;; In a response the producer is the context and the recipient is
;; the client. The direction is fixed by the response role.
(defun ra-header (peer mode sid ephemeral)
  (declare (xargs :guard t))
  (case mode
    (:1fa (list :r2ps-1fa :ecdh-es :a256gcm ephemeral (ra-cak peer)
                (ra-field 1 peer) (ra-field 2 peer) :jose))
    (:2fa (list :r2ps-2fa :dir :a256gcm sid :jose))
    (otherwise nil)))

(defun ra-header-p (peer mode sid header)
  (declare (xargs :guard t))
  (case mode
    (:1fa (and (equal sid nil)
               (not (equal (ra-field 3 header) nil))
               (equal header (ra-header peer :1fa nil (ra-field 3 header)))))
    (:2fa (and (stringp sid)
               (equal header (ra-header peer :2fa sid nil))))
    (otherwise nil)))

(defun ra-profile (a)
  (declare (xargs :guard t))
  (and (true-listp a) (equal (len a) 7)
       (ra-scope-p (nth 0 a))
       (not (equal (nth 1 a) nil))
       (natp (nth 5 a))
       (ra-header-p (nth 0 a) (nth 2 a) (nth 3 a) (nth 6 a))))

;; The hash argument denotes the original encoded protected segment.
;; Injectivity below is in the symbolic term algebra. The computational
;; transfer has its own hash collision term. IVs are outside the digest.
(defun ra-digest (header)
  (declare (xargs :guard t))
  (list :sha-256 (list :ascii-protected-segment header)))

;; JWS protected header followed by ver, nonce, iat, data, and, under
;; the proposal, jwe_hash. The response class travels inside data.
(defund ra-input (fix a)
  (declare (xargs :guard t))
  (list* (list :r2ps-response+jws :es256 (ra-ssk (ra-field 0 a)))
         "1.0" (ra-field 1 a) (ra-field 5 a) (ra-field 4 a)
         (if fix (list (ra-digest (ra-field 6 a))) nil)))

(defun ra-jws (fix a)
  (declare (xargs :guard t))
  (list :sig (ra-ssk (ra-field 0 a)) (ra-input fix a)))

;; Scope is implicit in a key reference, not a received identity claim.
;; In 1FA the recipient uses the CAK and the received ephemeral public
;; key. In 2FA select the session CEK directly.
(defun ra-wrap-key (peer mode sid header)
  (declare (xargs :guard t))
  (if (equal mode :1fa)
      (list :ecdh-es (ra-cak peer) (ra-field 3 header))
    (mi-cek (list :opaque (ra-field 1 peer) (ra-field 2 peer)
                  (ra-field 3 peer) sid))))

(defun ra-seal (peer mode sid jws iv header)
  (declare (xargs :guard t))
  (list :aead (ra-wrap-key peer mode sid header) jws iv header))

(defund ra-wire (fix a iv)
  (declare (xargs :guard t))
  (ra-seal (ra-field 0 a) (ra-field 2 a) (ra-field 3 a)
           (ra-jws fix a) iv (ra-field 6 a)))

(defun ra-iv (wire)
  (declare (xargs :guard t))
  (ra-field 3 wire))

(defun ra-wire-header (wire)
  (declare (xargs :guard t))
  (ra-field 4 wire))

(defun ra-wire-jws (wire)
  (declare (xargs :guard t))
  (ra-field 2 wire))

(defun ra-wire-input (wire)
  (declare (xargs :guard t))
  (ra-field 2 (ra-wire-jws wire)))

;; C2 projections of the ideal wire, before consulting any pending
;; entry. Server and context follow from the SSK, client and registration
;; from the receiving key. Opening checks that the two scopes agree.
(defun ra-wire-peer (wire)
  (declare (xargs :guard t))
  (let ((signer (ra-field 1 (ra-wire-jws wire)))
        (recipient (ra-field 1 (ra-field 1 wire))))
    (list (ra-field 1 signer) (ra-field 2 signer)
          (ra-field 2 recipient) (ra-field 3 recipient))))

(defun ra-decode (peer mode sid wire)
  (declare (xargs :guard t))
  (let ((input (ra-wire-input wire)))
    (list peer (ra-field 2 input) mode sid (ra-field 4 input)
          (ra-field 3 input) (ra-wire-header wire))))

;; No pending state or expected service in this predicate. Only the
;; signed fields of the decoded value are used. Mode and session do
;; not occur in the JWS body as separate fields.
(defund ra-signed-p (fix wire)
  (declare (xargs :guard t))
  (let* ((peer (ra-wire-peer wire))
         (a (ra-decode peer nil nil wire)))
    (and (ra-scope-p peer)
         (equal (ra-wire-jws wire) (ra-jws fix a)))))

;; Compare the actual protected envelope with the locally selected role
;; and session. The parsed header is checked against that same selection.
;; Reconstruct the verified signature input from the received fields.
(defund ra-open (fix peer mode sid wire)
  (declare (xargs :guard t))
  (let ((a (ra-decode peer mode sid wire)))
    (and (ra-iv wire)
         (equal wire (ra-seal peer mode sid (ra-wire-jws wire)
                              (ra-iv wire) (ra-wire-header wire)))
         (equal (ra-wire-peer wire) peer)
         (ra-profile a)
         (ra-signed-p fix wire)
         a)))

(local
 (defthm ra-peer-rebuild
   (implies (ra-scope-p p)
            (equal (list (nth 0 p) (nth 1 p) (nth 2 p) (nth 3 p)) p))
   :hints (("Goal" :expand ((len p) (len (cdr p)) (len (cddr p))
                             (len (cdddr p)) (len (cddddr p)))))))

(local
 (defthm ra-rebuild
   (implies (and (true-listp a) (equal (len a) 7))
            (equal (list (nth 0 a) (nth 1 a) (nth 2 a) (nth 3 a)
                         (nth 4 a) (nth 5 a) (nth 6 a)) a))
   :hints (("Goal" :expand ((len a) (len (cdr a)) (len (cddr a)) (len (cdddr a))
                             (len (cddddr a)) (len (cdr (cddddr a)))
                             (len (cddr (cddddr a))) (len (cdddr (cddddr a))))))))

(defthm ra-open-roundtrip
  (implies (and (ra-profile a) iv)
           (equal (ra-open fix (nth 0 a) (nth 2 a) (nth 3 a) (ra-wire fix a iv))
                  a))
  :rule-classes nil
  :hints (("Goal" :use (ra-rebuild (:instance ra-peer-rebuild (p (nth 0 a))))
           :in-theory (e/d (ra-wire ra-open ra-signed-p ra-input)
                           (ra-header-p ra-rebuild ra-peer-rebuild)))))

(defthm ra-open-evidence
  (implies (ra-open fix peer mode sid wire)
           (let ((a (ra-open fix peer mode sid wire)))
             (and (ra-profile a)
                  (equal (nth 0 a) peer)
                  (equal (nth 2 a) mode)
                  (equal (nth 3 a) sid)
                  (ra-iv wire)
                  (equal (nth 6 a) (ra-wire-header wire))
                  (equal (ra-wire-peer wire) peer)
                  (equal (ra-wire-input wire) (ra-input fix a))
                  (ra-signed-p fix wire)
                  (equal wire (ra-wire fix a (ra-iv wire))))))
  :rule-classes nil
  :hints (("Goal" :in-theory (e/d (ra-wire ra-open ra-signed-p ra-input)
                                   (ra-profile ra-seal ra-wire-peer ra-wire-header
                                    ra-wire-jws ra-iv)))))

(local
 (defthm ra-header-determines-mode-and-session
   (implies (and (ra-header-p p m s h) (ra-header-p p n u h))
            (and (equal m n) (equal s u)))
   :rule-classes nil))

(defthm ra-signed-binding
  (implies (and (ra-profile a) (ra-profile b)
                (equal (nth 0 a) (nth 0 b))
                (equal (ra-input t a) (ra-input t b)))
           (equal a b))
  :rule-classes nil
  :hints (("Goal"
           :use ((:instance ra-header-determines-mode-and-session
                  (p (nth 0 a)) (m (nth 2 a)) (s (nth 3 a))
                  (n (nth 2 b)) (u (nth 3 b)) (h (nth 6 a)))
                 (:instance ra-rebuild (a a))
                 (:instance ra-rebuild (a b)))
           :in-theory (e/d (ra-input) (ra-rebuild ra-header-p)))))


;; With the digest, 1FA also binds the scoped CAK. For 2FA the
;; authenticated session registry must resolve the signed session id.
(defthm ra-signed-routing
  (implies (and (ra-profile a) (ra-profile b)
                (equal (ra-input t a) (ra-input t b)))
           (and (equal (ra-ssk (car a)) (ra-ssk (car b)))
                (equal (nth 2 a) (nth 2 b))
                (equal (nth 3 a) (nth 3 b))
                (implies (not (equal (nth 2 a) :2fa))
                         (equal (car a) (car b)))))
  :rule-classes nil
  :hints (("Goal"
           :use ((:instance ra-peer-rebuild (p (car a)))
                 (:instance ra-peer-rebuild (p (car b))))
           :in-theory (e/d (ra-input) (ra-peer-rebuild)))))
