;; W7.4c managed-CSK extension observations. The caller supplies the
;; log separately from the received wires. The contract binds caller,
;; registration, requested operation and its exact bytes to the returned
;; signature. Cryptographic operations use the existing S384 bridge.
(in-package "ACL2")
(include-book "../sign-fixture")

(defund um-byte-scope (row)
  (declare (xargs :guard t))
  (let ((st (h-get :pre row)) (req (h-get :req row)))
    (list (h-get :ctx st) (h-get :version st) (h-get :client req)
          (h-registered st req))))

(defund um-byte-input (row)
  (declare (xargs :guard t))
  (r2ps-jws-signing-input (h-get :inner (h-get :req row))))

(defund um-byte-signature (row)
  (declare (xargs :guard t))
  (ci-bytes (wp-at 2 (wp-read :jws (h-get :inner (h-get :req row))))))

(defund um-byte-handle (scope)
  (declare (xargs :guard t))
  (let ((reg (wp-at 3 scope)))
    (list :authorized-handle scope :csk (h-get :csk-id reg) (h-get :csk reg))))

(defund um-byte-call (i op scope input signature)
  (declare (xargs :guard t))
  (let ((handle (um-byte-handle scope)))
    (list i :webauthn-sign-extension :r2ps-client scope op handle :csk "ES384" input
          (list :completed :csk handle input signature))))

(defund um-byte-route (op req)
  (declare (xargs :guard t))
  (case op
    ((:challenge :finalize)
     (and (eq (h-get :mode req) :1fa) (h-login req)
          (equal (h-get :mech req) "fido2")
          (equal (h-get :phase req) (if (eq op :challenge) "challenge" "finalize"))))
    (:private (and (eq (h-get :mode req) :2fa)
                   (equal (h-get :svc req) "private")))
    (otherwise nil)))

;; The FIDO2 credential in the active slot is not the CSK. Both
;; key-purpose tags and the actual public point distinction are checked.
(defund um-byte-credential (row)
  (declare (xargs :guard t))
  (let* ((client (h-get :client (h-get :req row)))
         (slot (h-row :slots (h-slot-id client "fido2") (h-get :pre row))))
    (and (eq (h-get :status slot) :active) (h-get :record slot))))

(defund um-byte-complete (i op row observation)
  (declare (xargs :guard t))
  (let* ((st (h-get :pre row)) (req (h-get :req row))
         (reg (h-registered st req)) (pk (h-get :csk reg))
         (credential (um-byte-credential row)) (other (h-get :public-key credential))
         (inner (h-get :inner req)) (cfg (h-t-profile st (h-get :obs row)))
         (input (um-byte-input row)) (sig (um-byte-signature row)))
    (and (um-byte-route op req)
         (stringp (h-get :ctx st)) (natp (h-get :version st))
         (stringp (h-get :client req)) (eq (h-get :active reg) t)
         (stringp (h-get :csk-id reg)) (equal (wp-signer cfg) (h-get :csk-id reg))
         (wp-p-text (h-get :credential-id credential))
         (not (equal pk other)) (p384-valid-point-p other)
         (stringp (h-get :wire row)) (equal (h-get :wire req) (h-get :wire row))
         (stringp inner) (consp input) (ci-j-raw-p "ES384" sig)
         (equal observation (um-byte-call i op (um-byte-scope row) input sig))
         (ci-verify-inner cfg :csk pk inner))))

;; Match the newest-first order of the three calls in the FI projection.
;; No completion is collected from a replay, close or network receipt.
(defund um-bytes (first final send observations)
  (declare (xargs :guard t))
  (and (true-listp observations) (equal (len observations) 3)
       (equal (um-byte-scope first) (um-byte-scope final))
       (equal (um-byte-scope first) (um-byte-scope send))
       (equal (um-byte-credential first) (um-byte-credential final))
       (equal (um-byte-credential first) (um-byte-credential send))
       (um-byte-complete 2 :private send (wp-at 0 observations))
       (um-byte-complete 1 :finalize final (wp-at 1 observations))
       (um-byte-complete 0 :challenge first (wp-at 2 observations))))

(defthm um-bytes-checked
  (implies (um-bytes first final send observations)
           (and (true-listp observations) (equal (len observations) 3)
                (equal (um-byte-scope first) (um-byte-scope final))
                (equal (um-byte-scope first) (um-byte-scope send))
                (equal (um-byte-credential first) (um-byte-credential final))
                (equal (um-byte-credential first) (um-byte-credential send))
                (um-byte-complete 2 :private send (car observations))
                (um-byte-complete 1 :finalize final (cadr observations))
                (um-byte-complete 0 :challenge first (caddr observations))))
  :hints (("Goal" :in-theory (enable um-bytes wp-at)
           :expand ((nth 1 observations) (nth 2 observations) (nth 1 (cdr observations)))))
  :rule-classes nil)

(defthm um-byte-checked
  (let* ((req (h-get :req row)) (st (h-get :pre row))
         (reg (h-registered st req)) (inner (h-get :inner req))
         (pk (h-get :csk reg)) (input (r2ps-jws-signing-input inner))
         (sig (ci-bytes (wp-at 2 (wp-read :jws inner))))
         (scope (um-byte-scope row)) (handle (um-byte-handle scope)))
    (implies (um-byte-complete i op row observation)
             (and (um-byte-route op req) (consp input) (ci-j-raw-p "ES384" sig)
                  (not (equal pk (h-get :public-key (um-byte-credential row))))
                  (equal observation
                         (list i :webauthn-sign-extension :r2ps-client scope op handle
                               :csk "ES384" input (list :completed :csk handle input sig)))
                  (ci-j-verify-exec :csk "ES384" input pk sig))))
  :hints (("Goal" :in-theory
           (e/d (um-byte-complete um-byte-call um-byte-input um-byte-signature
                  ci-verify-inner h-t-profile wp-config wp-at)
                 (p384-valid-point-p h-registered h-login ci-j-verify-exec))))
  :rule-classes nil)

;; Public sender-side vector. Construct extension outputs independently
;; of *rs-signed*, h-read and the observed rows. Use the same deterministic
;; S384 provider and W7.3 public draws. No device API is implemented.
(defund um-fixture-payload (n)
  (declare (xargs :guard t))
  (case n
    (33 (hc-payload 33 (hc-header :1fa 133 nil)
          (concatenate 'string
            "{\"protocol\":\"fido2\",\"state\":\"challenge\",\"p_data\":null,"
            "\"task\":\"sign\",\"session_duration\":120}")))
    (34 (let ((prior (list (cons :token *hfd-token*)
                           (cons :challenge (h-b64 *hfd-login*)))))
          (hc-payload 34 (hc-header :1fa 134 nil) (hfc-data 34 prior))))
    (39 (let* ((header (hc-header :2fa nil *rs-sid*))
               (hash (ci-bind-exec (wp-print (list header "" "" "" "")))))
          (concatenate 'string
             "{\"ver\":\"1.0\",\"iat\":80,\"nonce\":" (h-quote (hc-nonce 39))
             ",\"jwe_hash\":" (h-quote hash)
             ",\"type\":\"private\",\"data\":" (hc-data 3 nil) "}")))
    (otherwise nil)))

(defund um-fixture-event (i op n)
  (declare (xargs :guard t))
  (let* ((reg (h-registration "csk" *ci-csk* "cak" (ci-a-public :s384 #x1d)))
         (scope (list *ci-context* 1 *ci-client* reg))
         (handle (list :authorized-handle scope :csk "csk" *ci-csk*))
         (body (wp-print (list *ci-jreq* (um-fixture-payload n) "")))
         (input (r2ps-jws-signing-input body))
         (sig (ci-j-sign-exec :csk "ES384" input 37)))
    (list i :webauthn-sign-extension :r2ps-client scope op handle :csk "ES384" input
          (list :completed :csk handle input sig))))

(defconst *um-byte-log*
  (list (um-fixture-event 2 :private 39)
        (um-fixture-event 1 :finalize 34)
        (um-fixture-event 0 :challenge 33)))

(defund um-fixture ()
  (declare (xargs :guard t))
  *um-byte-log*)
