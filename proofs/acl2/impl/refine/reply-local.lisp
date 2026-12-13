; W7.4 G4a. The two W7.3 clients are deterministic single-flight
; fixtures. Generate the send and pending state before checking the
; delivered reply. No server receipt or success is required here.
(in-package "ACL2")
(include-book "reply-model")
(include-book "../handlers/fido-client")

(defund r4-send (f n prior)
  (declare (xargs :guard t))
  (if f (hfc-send n prior) (hc-send n prior)))

(defund r4-receive (f pending reply now)
  (declare (xargs :guard t))
  (if f (hfc-receive pending reply now) (hc-receive pending reply now)))

(defund r4-key (f pending reply)
  (declare (xargs :guard t))
  (let* ((cfg (h-get :cfg pending))
         (material (cond (f (hfc-material pending))
                         ((eq (wp-mode cfg) :2fa) (h-get :key (h-get :prior pending)))
                         (t #x1d))))
    (ci-resolve cfg material reply)))

(defund r4-inner (f pending reply)
  (declare (xargs :guard t))
  (ci-decrypt-exec (r4-key f pending reply) reply))

(defthm r4-client-checked
  (let* ((next (r4-receive f pending reply now))
         (cfg (h-get :cfg pending))
         (inner (r4-inner f pending reply)))
    (implies next
             (and (natp now) (< now (h-get :deadline pending))
                  (not (h-get :pending next))
                  (r4-key f pending reply) inner
                  (ci-verify-inner cfg :ssk *ci-ssk* inner)
                  (equal (wp-get "jwe_hash" (wp-payload inner)) (ci-bind-exec reply)))))
  :hints (("Goal" :use (hc-accepted-reply hfc-accepted-reply
                         hc-accept-consumes hfc-accept-consumes)
           :in-theory (enable r4-key r4-inner r4-receive)))
  :rule-classes nil)

; A proof observation, never supplied as a verifier result. Preserve the
; exact request/response wires and verified inner JWS alongside all
; information that is erased in the single-scope symbolic labels.
(defund r4-delivery (f n prior reply now)
  (declare (xargs :guard t))
  (let* ((send (r4-send f n prior)) (pending (wp-at 0 send))
         (next (r4-receive f pending reply now)))
    (and next
         (list (cons :fido f) (cons :send (wp-at 1 send))
               (cons :pending pending) (cons :next next)
               (cons :now now) (cons :reply reply)
               (cons :inner (r4-inner f pending reply))))))

(defund r4-cfg (x)
  (declare (xargs :guard t))
  (h-get :cfg (h-get :pending x)))

(defund r4-protected (wire)
  (declare (xargs :guard t))
  (wp-at 0 (r2ps-compact-parse :jwe wire)))

(defund r4-iv (wire)
  (declare (xargs :guard t))
  (wp-at 2 (wp-read :jwe wire)))

(defund r4-sid (x)
  (declare (xargs :guard t))
  (and (equal (wp-mode (r4-cfg x)) :2fa) (wp-recipient (r4-cfg x))))

(defund r4-data (inner)
  (declare (xargs :guard t))
  (wp-get "data" (wp-payload inner)))

(defund r4-value (sid d)
  (declare (xargs :guard t))
  (and (not (equal d *wp-failure*))
       (wp-get (if sid "value" "session_id") d)))

(defund r4-expiry (sid d)
  (declare (xargs :guard t))
  (if (or sid (equal d *wp-failure*)) 0
    (wp-get "session_expiration_time" d)))

(defund r4-issued (x)
  (declare (xargs :guard t))
  (hc-time (h-get :pending (h-get :pending x))))

; L1's payload grammar has only final create_session with task sign
; and null p_data, private sign, and exact failures. A final FIDO2 login
; refusal maps to the 1FA error case. Successful FIDO2 agreement and
; registration/update results have no syntactically faithful L1 image.
(defund r4-fragment (x)
  (declare (xargs :guard t))
  (let* ((cfg (r4-cfg x)) (wire (h-get :reply x))
         (msg (wp-payload (h-get :inner x))) (d (wp-get "data" msg)))
    (and (stringp (h-get :send x))
         (eq (wp-dir cfg) :response)
         (equal (wp-client cfg) *ci-client*) (equal (wp-ctx cfg) *ci-context*)
         (equal (wp-signer cfg) "ssk") (equal (wp-alg cfg) "ES384")
         (equal (wp-echo cfg) (hc-nonce (h-get :pending (h-get :pending x))))
         (natp (wp-get "iat" msg)) (r4-protected wire) (r4-iv wire)
         (cond
          ((eq (wp-mode cfg) :1fa)
           (and (equal (wp-recipient cfg) "cak")
                (equal (wp-svc cfg) "create_session")
                (equal (wp-phase cfg) "finalize")
                (or (equal d *wp-failure*)
                    (and (equal (wp-mech cfg) "opaque")
                         (equal (wp-get "success" d) :true)
                         (equal (wp-get "p_data" d) :null)
                         (equal (wp-get "task" d) "sign")
                         (stringp (wp-get "session_id" d))
                         (natp (wp-get "session_expiration_time" d))))))
          ((eq (wp-mode cfg) :2fa)
           (and (stringp (wp-recipient cfg))
                (equal (wp-svc cfg) "private")
                (or (equal d *wp-failure*)
                    (and (equal (wp-get "success" d) :true)
                         (stringp (wp-get "value" d))))))
          (t nil)))))

(defund r4-answer (sid wire inner)
  (declare (xargs :guard t))
  (let ((d (r4-data inner)))
    (r4-a sid (r4-value sid d) (r4-expiry sid d)
          (wp-get "iat" (wp-payload inner)) (r4-protected wire))))

(defund r4-delivered (x)
  (declare (xargs :guard t))
  (r4-answer (r4-sid x) (h-get :reply x) (h-get :inner x)))

(defund r4-end (x)
  (declare (xargs :guard t))
  (h-get :deadline (h-get :pending x)))

; The local send and server receipt are always distinct occurrences.
; The request payload symbols agree only on identical request bytes.
(defund r4-history (x received distant sent-iv)
  (declare (xargs :guard t))
  (let ((sid (r4-sid x)))
    (r4-prefix (r4-q sid (r4-issued x) nil) (r4-q sid received distant)
               (r4-delivered x) (r4-end x) (h-get :now x)
               (r4-iv (h-get :reply x)) sent-iv)))

(defund r4-accept (x sent-iv)
  (declare (xargs :guard t))
  (r4-event (r4-delivered x) (h-get :now x) sent-iv))

(defthm r4-delivery-evidence
  (let* ((x (r4-delivery f n prior reply now))
         (send (r4-send f n prior)) (p (wp-at 0 send)))
    (implies x
             (and (equal (h-get :pending x) p)
                  (equal (h-get :send x) (wp-at 1 send))
                  (equal (h-get :reply x) reply)
                  (equal (h-get :now x) now)
                  (equal (h-get :inner x) (r4-inner f p reply))
                  (equal (h-get :next x) (r4-receive f p reply now))
                  (h-get :next x)
                  (not (h-get :pending (h-get :next x)))
                  (natp now) (< now (r4-end x))
                  (ci-verify-inner (r4-cfg x) :ssk *ci-ssk* (h-get :inner x))
                  (equal (wp-get "jwe_hash" (wp-payload (h-get :inner x)))
                         (ci-bind-exec reply)))))
  :hints (("Goal" :use (:instance r4-client-checked (pending (wp-at 0 (r4-send f n prior))))
           :in-theory (enable r4-delivery r4-cfg r4-end h-map h-get)))
  :rule-classes nil)

(local
 (defthm r4-parsed-tag
   (implies (eq (wp-at 0 out) :parsed) (eq (car out) :parsed))
   :hints (("Goal" :in-theory (enable wp-at)))))

(local
 (defthm r4-delivery-open
   (let ((cfg (h-get :cfg p)))
     (implies (r4-receive f p reply now)
              (and (natp (h-get :deadline p))
                   (wp-alpha cfg reply (r4-inner f p reply)))))
   :hints (("Goal" :cases (f)
            :in-theory (enable r4-receive r4-inner r4-key))
           ("Subgoal 2" :use (:instance hc-accepted-reply (pending p))
            :in-theory (enable hc-receive r4-receive r4-inner r4-key))
           ("Subgoal 1"
            :use ((:instance ci-process-checked
                             (prior p) (ticket (h-get :pending p)) (cfg (h-get :cfg p))
                             (role :ssk) (pk *ci-ssk*) (material (hfc-material p))
                             (wire reply) (verifier nil))
                  (:instance r4-parsed-tag
                             (out (ci-process p (h-get :pending p) (h-get :cfg p)
                                              :ssk *ci-ssk* (hfc-material p) reply nil))))
            :in-theory (enable r4-receive hfc-receive r4-inner r4-key
                               wp-message-p wp-gamma wp-alpha wp-error)))
   :rule-classes nil))

(defthm r4-client-schema
  (let* ((x (r4-delivery f n prior reply now)) (cfg (r4-cfg x)))
    (implies x
             (and (natp (r4-end x))
                  (wp-alpha cfg reply (h-get :inner x)))))
  :hints (("Goal" :use (:instance r4-delivery-open (p (wp-at 0 (r4-send f n prior))))
           :in-theory (enable r4-delivery r4-cfg r4-end h-map h-get)))
  :rule-classes nil)

(defthm r4-scope-echo
  (let* ((x (r4-delivery f n prior reply now)) (cfg (r4-cfg x))
         (msg (wp-payload (h-get :inner x))))
    (implies (and x (r4-fragment x))
             (and (equal (wp-get "nonce" msg) (wp-echo cfg))
                  (equal (wp-get "nonce" msg) (hc-nonce (h-get :pending (h-get :pending x))))
                  (not (wp-get "type" msg)))))
  :hints (("Goal" :use (r4-client-schema
                         (:instance wp-alpha-payload (outer reply)
                                    (cfg (r4-cfg (r4-delivery f n prior reply now)))
                                    (inner (h-get :inner (r4-delivery f n prior reply now)))))
           :in-theory (enable r4-fragment)))
  :rule-classes nil)

; Make the trace obligations explicit at the concrete boundary.
(defthm r4-projection
  (let* ((sid (r4-sid x)) (a (r4-delivered x)) (cfg (r4-config sid))
         (e (r4-accept x sent-iv)) (tr (r4-history x received distant sent-iv)))
    (implies (and (r4-fragment x) (natp (r4-end x))
                  (natp (h-get :now x)) (< (h-get :now x) (r4-end x))
                  (natp received))
             (and (ra-valid t cfg tr)
                  (ra-step t cfg e tr)
                  (ra-local-result t cfg e tr)
                  (implies (ra-eligible other a (h-get :now x) tr) (equal other 0))
                  (ra-closed 0 (cons e tr))
                  (implies sent-iv (ra-peer-result cfg e tr)))))
  :hints (("Goal"
           :use ((:instance r4-transfer
                            (sid (r4-sid x))
                            (value (r4-value (r4-sid x) (r4-data (h-get :inner x))))
                            (expiry (r4-expiry (r4-sid x) (r4-data (h-get :inner x))))
                            (issued (r4-issued x))
                            (stamp (wp-get "iat" (wp-payload (h-get :inner x))))
                            (prot (r4-protected (h-get :reply x))) (deadline (r4-end x))
                            (now (h-get :now x)) (iv (r4-iv (h-get :reply x)))))
           :in-theory (enable r4-history r4-accept r4-delivered r4-answer r4-shape
                              r4-fragment r4-value r4-expiry r4-data r4-sid
                              r4-issued hc-time)))
  :rule-classes nil)

(defthm r4-g4a
  (let* ((x (r4-delivery f n prior reply now))
         (tr (r4-history x 0 nil nil)) (e (r4-accept x nil))
         (cfg (r4-config (r4-sid x))))
    (implies (and x (r4-fragment x))
             (and (ra-valid t cfg tr) (ra-step t cfg e tr)
                  (ra-local-result t cfg e tr)
                  (implies (ra-eligible other (r4-delivered x) now tr) (equal other 0))
                  (ra-closed 0 (cons e tr))
                  (not (h-get :pending (h-get :next x))))))
  :hints (("Goal" :use (r4-delivery-evidence r4-client-schema
                        (:instance r4-projection (x (r4-delivery f n prior reply now))
                                   (sent-iv nil) (received 0) (distant nil)))))
  :rule-classes nil)
