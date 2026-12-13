; W4.6b suite variant of response/envelope.lisp at 71c830d. Reuses RA pending and history.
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
(include-book "authority")
(in-theory (disable rb-authority))

;; Total field lookup even on untrusted terms.
(defun rb-field (n xs)
  (declare (xargs :guard (natp n)))
  (if (true-listp xs) (nth n xs) nil))

(defun rb-scope-p (p)
  (declare (xargs :guard t))
  (and (true-listp p) (equal (len p) 4)
       (rb-authority (nth 0 p)) (not (equal (nth 1 p) nil))
       (not (equal (nth 2 p) nil)) (not (equal (nth 3 p) nil))))

(defun rb-ssk (peer)
  (declare (xargs :guard t))
  (list :ssk (rb-field 0 peer) (rb-field 1 peer)))

(defun rb-cak (peer)
  (declare (xargs :guard t))
  (list :cak (rb-field 1 peer) (rb-field 2 peer) (rb-field 3 peer)))

;; Order for 1FA: typ, alg, enc, epk, kid, apu, apv, cty.
;; In a response the producer is the context and the recipient is
;; the client. The direction is fixed by the response role.
(defun rb-header (peer mode sid ephemeral)
  (declare (xargs :guard t))
  (case mode
    (:1fa (list :r2ps-1fa :ecdh-es :a256gcm ephemeral (rb-cak peer)
                (rb-field 1 peer) (rb-field 2 peer) :jose))
    (:2fa (list :r2ps-2fa :dir :a256gcm sid :jose))
    (otherwise nil)))

(defun rb-header-p (peer mode sid header)
  (declare (xargs :guard t))
  (case mode
    (:1fa (and (equal sid nil)
               (not (equal (rb-field 3 header) nil))
               (equal header (rb-header peer :1fa nil (rb-field 3 header)))))
    (:2fa (and (stringp sid)
               (equal header (rb-header peer :2fa sid nil))))
    (otherwise nil)))

(defun rb-profile (a)
  (declare (xargs :guard t))
  (and (true-listp a) (equal (len a) 7)
       (rb-scope-p (nth 0 a))
       (not (equal (nth 1 a) nil))
       (natp (nth 5 a))
       (rb-header-p (nth 0 a) (nth 2 a) (nth 3 a) (nth 6 a))))

;; The hash argument denotes the original encoded protected segment.
;; Injectivity below is in the symbolic term algebra. The computational
;; transfer has its own hash collision term. IVs are outside the digest.
(defun rb-digest (header)
  (declare (xargs :guard t))
  (list :sha-256 (list :ascii-protected-segment header)))

;; JWS protected header followed by ver, nonce, iat, data, and, under
;; the proposal, jwe_hash. The response class travels inside data.
(defund rb-input (fix a)
  (declare (xargs :guard t))
  (list* (list :r2ps-response+jws (rb-server-alg (rb-field 0 a)) (rb-ssk (rb-field 0 a)))
         "1.0" (rb-field 1 a) (rb-field 5 a) (rb-field 4 a)
         (if fix (list (rb-digest (rb-field 6 a))) nil)))

(defun rb-jws (fix a)
  (declare (xargs :guard t))
  (list :sig (rb-ssk (rb-field 0 a)) (rb-input fix a)))

;; Scope is implicit in a key reference, not a received identity claim.
;; In 1FA the recipient uses the CAK and the received ephemeral public
;; key. In 2FA select the session CEK directly.
(defun rb-wrap-key (peer mode sid header)
  (declare (xargs :guard t))
  (if (equal mode :1fa)
      (list :ecdh-es (rb-cak peer) (rb-field 3 header))
    (mi-cek (list :service (rb-field 1 peer) (rb-field 2 peer)
                  (rb-field 3 peer) sid))))

(defun rb-seal (peer mode sid jws iv header)
  (declare (xargs :guard t))
  (list :aead (rb-wrap-key peer mode sid header) jws iv header))

(defund rb-wire (fix a iv)
  (declare (xargs :guard t))
  (rb-seal (rb-field 0 a) (rb-field 2 a) (rb-field 3 a)
           (rb-jws fix a) iv (rb-field 6 a)))

(defun rb-iv (wire)
  (declare (xargs :guard t))
  (rb-field 3 wire))

(defun rb-wire-header (wire)
  (declare (xargs :guard t))
  (rb-field 4 wire))

(defun rb-wire-jws (wire)
  (declare (xargs :guard t))
  (rb-field 2 wire))

(defun rb-wire-input (wire)
  (declare (xargs :guard t))
  (rb-field 2 (rb-wire-jws wire)))

;; C2 projections of the ideal wire, before consulting any pending
;; entry. Server and context follow from the SSK, client and registration
;; from the receiving key. Opening checks that the two scopes agree.
(defun rb-wire-peer (wire)
  (declare (xargs :guard t))
  (let ((signer (rb-field 1 (rb-wire-jws wire)))
        (recipient (rb-field 1 (rb-field 1 wire))))
    (list (rb-field 1 signer) (rb-field 2 signer)
          (rb-field 2 recipient) (rb-field 3 recipient))))

(defun rb-decode (peer mode sid wire)
  (declare (xargs :guard t))
  (let ((input (rb-wire-input wire)))
    (list peer (rb-field 2 input) mode sid (rb-field 4 input)
          (rb-field 3 input) (rb-wire-header wire))))

;; No pending state or expected service in this predicate. Only the
;; signed fields of the decoded value are used. Mode and session do
;; not occur in the JWS body as separate fields.
(defund rb-signed-p (fix wire)
  (declare (xargs :guard t))
  (let* ((peer (rb-wire-peer wire))
         (a (rb-decode peer nil nil wire)))
    (and (rb-scope-p peer)
         (equal (rb-wire-jws wire) (rb-jws fix a)))))

;; Compare the actual protected envelope with the locally selected role
;; and session. The parsed header is checked against that same selection.
;; Reconstruct the verified signature input from the received fields.
(defund rb-open (fix peer mode sid wire)
  (declare (xargs :guard t))
  (let ((a (rb-decode peer mode sid wire)))
    (and (rb-iv wire)
         (equal wire (rb-seal peer mode sid (rb-wire-jws wire)
                              (rb-iv wire) (rb-wire-header wire)))
         (equal (rb-wire-peer wire) peer)
         (rb-profile a)
         (rb-signed-p fix wire)
         a)))

(local
 (defthm rb-peer-rebuild
   (implies (rb-scope-p p)
            (equal (list (nth 0 p) (nth 1 p) (nth 2 p) (nth 3 p)) p))
   :hints (("Goal" :expand ((len p) (len (cdr p)) (len (cddr p))
                             (len (cdddr p)) (len (cddddr p)))))))

(local
 (defthm rb-rebuild
   (implies (and (true-listp a) (equal (len a) 7))
            (equal (list (nth 0 a) (nth 1 a) (nth 2 a) (nth 3 a)
                         (nth 4 a) (nth 5 a) (nth 6 a)) a))
   :hints (("Goal" :expand ((len a) (len (cdr a)) (len (cddr a)) (len (cdddr a))
                             (len (cddddr a)) (len (cdr (cddddr a)))
                             (len (cddr (cddddr a))) (len (cdddr (cddddr a))))))))

(defthm rb-open-roundtrip
  (implies (and (rb-profile a) iv)
           (equal (rb-open fix (nth 0 a) (nth 2 a) (nth 3 a) (rb-wire fix a iv))
                  a))
  :rule-classes nil
  :hints (("Goal" :use (rb-rebuild (:instance rb-peer-rebuild (p (nth 0 a))))
           :in-theory (e/d (rb-wire rb-open rb-signed-p rb-input)
                           (rb-header-p rb-rebuild rb-peer-rebuild)))))

(defthm rb-open-evidence
  (implies (rb-open fix peer mode sid wire)
           (let ((a (rb-open fix peer mode sid wire)))
             (and (rb-profile a)
                  (equal (nth 0 a) peer)
                  (equal (nth 2 a) mode)
                  (equal (nth 3 a) sid)
                  (rb-iv wire)
                  (equal (nth 6 a) (rb-wire-header wire))
                  (equal (rb-wire-peer wire) peer)
                  (equal (rb-wire-input wire) (rb-input fix a))
                  (rb-signed-p fix wire)
                  (equal wire (rb-wire fix a (rb-iv wire))))))
  :rule-classes nil
  :hints (("Goal" :in-theory (e/d (rb-wire rb-open rb-signed-p rb-input)
                                   (rb-profile rb-seal rb-wire-peer rb-wire-header
                                    rb-wire-jws rb-iv)))))

(local
 (defthm rb-header-determines-mode-and-session
   (implies (and (rb-header-p p m s h) (rb-header-p p n u h))
            (and (equal m n) (equal s u)))
   :rule-classes nil))

(defthm rb-signed-binding
  (implies (and (rb-profile a) (rb-profile b)
                (equal (nth 0 a) (nth 0 b))
                (equal (rb-input t a) (rb-input t b)))
           (equal a b))
  :rule-classes nil
  :hints (("Goal"
           :use ((:instance rb-header-determines-mode-and-session
                  (p (nth 0 a)) (m (nth 2 a)) (s (nth 3 a))
                  (n (nth 2 b)) (u (nth 3 b)) (h (nth 6 a)))
                 (:instance rb-rebuild (a a))
                 (:instance rb-rebuild (a b)))
           :in-theory (e/d (rb-input) (rb-rebuild rb-header-p)))))


;; With the digest, 1FA also binds the scoped CAK. For 2FA the
;; authenticated session registry must resolve the signed session id.
(defthm rb-signed-routing
  (implies (and (rb-profile a) (rb-profile b)
                (equal (rb-input t a) (rb-input t b)))
           (and (equal (rb-ssk (car a)) (rb-ssk (car b)))
                (equal (nth 2 a) (nth 2 b))
                (equal (nth 3 a) (nth 3 b))
                (implies (not (equal (nth 2 a) :2fa))
                         (equal (car a) (car b)))))
  :rule-classes nil
  :hints (("Goal"
           :use ((:instance rb-peer-rebuild (p (car a)))
                 (:instance rb-peer-rebuild (p (car b))))
           :in-theory (e/d (rb-input) (rb-peer-rebuild)))))
