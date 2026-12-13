;; W7.3. Single-flight FIDO2 development client. Public deterministic
;; draws, genuine JOSE transport and S384 agreement. Attestation, signature
;; and authenticator-data octets are labels for an external ceremony.
(in-package "ACL2")
(include-book "client")
(include-book "../crypto/composition")

(defconst *hfc-cred* "BQ==")
(defconst *hfc-new-cred* "CQ==")
(defconst *hfc-signature* "BA==")
(defconst *hfc-agreement-scalar* 347)

(defund hfc-direct (n)
  (declare (xargs :guard t))
  (or (equal n 37) (equal n 38)))

(defund hfc-service (n)
  (declare (xargs :guard t))
  (cond ((hfc-direct n) "2fa_update")
        ((member-equal n '(31 32)) "2fa_registration")
        (t "create_session")))

(defund hfc-phase (n)
  (declare (xargs :guard t))
  (if (member-equal n '(31 33 37)) "challenge" "finalize"))

(defund hfc-config (n prior)
  (declare (xargs :guard t))
  (wp-config :response (if (hfc-direct n) :2fa :1fa) (hfc-service n) "fido2" (hfc-phase n)
             *ci-client* *ci-context* (if (hfc-direct n) (h-get :sid prior) "cak") "P-384" "ssk" "ES384" "P-384"
             (hc-nonce n) (h-get :sid prior) (h-get :task prior)))

(defund hfc-ready (n prior)
  (declare (xargs :guard t :guard-hints (("Goal" :in-theory (enable hc-time)))))
  (and (not (h-get :pending prior))
       (case n
         (31 (not prior))
         (32 (and (eq (h-get :state prior) :creating)
                  (wp-p-challenge (h-get :challenge prior))))
         (33 (and (eq (h-get :state prior) :registered)
                  (equal (h-get :credential-id prior) *hfc-cred*)))
         ((34 35 36) (and (eq (h-get :state prior) :authenticating)
                  (wp-p-challenge (h-get :challenge prior))
                  (wp-p-text (h-get :sid prior)) (wp-p-text (h-get :token prior))
                  (equal (h-get :task prior) "2fa_update")))
         ((37 38)
          (and (eq (h-get :state prior) (if (equal n 37) :established :updating))
               (wp-p-text (h-get :sid prior))
               (equal (h-get :task prior) "2fa_update")
               (equal (len (h-get :key prior)) 32)
               (natp (h-get :expires prior)) (< (hc-time n) (h-get :expires prior))
               (or (equal n 37) (wp-p-challenge (h-get :challenge prior)))))
         (otherwise nil))))

; The interior challenge spelling is unpadded base64url. Transport is
; standard base64. This is a fixed fixture, not a WebAuthn implementation.
(defund hfc-client-data (kind prior)
  (declare (xargs :guard t))
  (let ((bytes (wp-binary (h-get :challenge prior))))
    (and (stringp bytes)
         (r2ps-base64-encode
          (concatenate 'string
           "{\"origin\":\"https://example.test\",\"type\":" (h-quote kind)
           ",\"challenge\":" (h-quote (r2ps-base64url-encode bytes)) "}")))))

(defund hfc-data (n prior)
  (declare (xargs :guard t))
  (case n
    ((31 37) "{\"protocol\":\"fido2\",\"state\":\"challenge\",\"p_data\":null}")
    ((32 38) (concatenate 'string
         "{\"protocol\":\"fido2\",\"state\":\"finalize\","
         (if (equal n 32) "\"authorization\":\"AQ==\"," "")
         "\"p_data\":{\"credential_id\":" (h-quote (if (equal n 32) *hfc-cred* *hfc-new-cred*))
         ",\"attestation_object\":\"Bg==\",\"client_data\":"
         (h-quote (hfc-client-data "webauthn.create" prior)) "}}"))
    (33 (concatenate 'string
         "{\"protocol\":\"fido2\",\"state\":\"challenge\",\"p_data\":null,"
         "\"task\":\"2fa_update\",\"session_duration\":120}"))
    ;; 35 and 36 are independent refusal fixtures, never continuations.
    ((34 35 36) (let ((epub (ci-text
                     (ci-point-bytes :s384 (ci-a-public :s384 *hfc-agreement-scalar*)))))
          (and (stringp epub)
               (concatenate 'string
                "{\"protocol\":\"fido2\",\"state\":\"finalize\",\"p_data\":{\"token\":"
                (h-quote (if (equal n 36) "unmatched" (h-get :token prior)))
                ",\"assertion\":{\"client_epub\":"
                (h-quote (r2ps-base64-encode epub)) ",\"credential_id\":"
                (h-quote *hfc-cred*) ",\"authenticator_data\":\"Ag==\",\"client_data\":"
                (h-quote (hfc-client-data "webauthn.get" prior))
                ",\"signature\":" (h-quote *hfc-signature*) "}}}"))))
    (otherwise nil)))

(defund hfc-wire (n prior)
  (declare (xargs :guard t :guard-hints (("Goal" :in-theory (enable hc-time)))))
  (let* ((scalar (+ 100 (nfix n)))
         (header (hc-header (if (hfc-direct n) :2fa :1fa) scalar (h-get :sid prior)))
         (data (hfc-data n prior))
         (hash (ci-bind-exec (wp-print (list header "" "" "" ""))))
         (body (and (stringp data) (stringp hash)
                    (concatenate 'string
                     "{\"ver\":\"1.0\",\"iat\":" (str::natstr (hc-time n))
                     ",\"nonce\":" (h-quote (hc-nonce n))
                     ",\"jwe_hash\":" (h-quote hash)
                     ",\"type\":" (h-quote (hfc-service n)) ",\"data\":" data "}")))
         (inner (ci-jws-exec :csk "ES384" 37 *ci-jreq* body))
         (key (if (hfc-direct n) (h-get :key prior)
                (ci-a-cek :s384 :request scalar (ci-a-public :s384 #x13)
                        (ci-bytes *ci-client*) (ci-bytes *ci-context*)))))
    (ci-wrap-exec key (hc-iv n) header inner)))

(defund hfc-send (n prior)
  (declare (xargs :guard t :guard-hints (("Goal" :in-theory (enable hc-time)))))
  (and (hfc-ready n prior)
       (let ((wire (hfc-wire n prior)))
         (and (stringp wire)
              (list (list (cons :pending n) (cons :prior prior)
                          (cons :deadline (+ 30 (hc-time n)))
                          (cons :cfg (hfc-config n prior)))
                    wire)))))

; Read an uncompressed P-384 point from the signed server response.
(defund hfc-peer (encoded)
  (declare (xargs :guard t))
  (let ((bytes (ci-bytes (wp-binary encoded))))
    (and (wp-p-epub "P-384" encoded) (true-listp bytes)
         (let* ((x (take 48 (cdr bytes))) (y (nthcdr 49 bytes)))
           (and (integer-listp x) (integer-listp y) (equal (len y) 48)
                (let ((pt (cons (packbv 48 8 x) (packbv 48 8 y))))
                  (and (p384-valid-point-p pt) pt)))))))

(defund hfc-establish (cfg data now)
  (declare (xargs :guard t :guard-hints (("Goal" :in-theory (enable hc-time)))))
  (let ((peer (hfc-peer (wp-get "server_epub" (wp-get "p_data" data))))
        (expires (wp-get "session_expiration_time" data)))
    (and peer (natp now) (natp expires) (< now expires)
         (<= expires (+ 120 (hc-time 34)))
         (equal (wp-get "session_id" data) (wp-sid cfg))
         (equal (wp-get "task" data) (wp-task cfg))
         (let ((key (ci-session :s384 :client *hfc-agreement-scalar* peer
                                (ci-bytes (wp-binary (wp-echo cfg)))
                                (ci-bytes (wp-ctx cfg)) (ci-bytes (wp-client cfg))
                                (ci-bytes (wp-sid cfg)) (ci-bytes (wp-task cfg))
                                (ci-bytes (wp-binary *hfc-signature*)))))
           (and (unsigned-byte-listp 8 key) (equal (len key) 32)
                (list (cons :state :established) (cons :key key)
                      (cons :sid (wp-sid cfg)) (cons :task (wp-task cfg))
                      (cons :expires expires)))))))

(defund hfc-success (n prior cfg data now)
  (declare (xargs :guard t))
  (let ((p (wp-get "p_data" data)))
    (case n
      (31 (and (wp-p-challenge (wp-get "challenge" p))
               (list (cons :state :creating) (cons :challenge (wp-get "challenge" p)))))
      (32 (and (eq p :null)
               (list (cons :state :registered) (cons :credential-id *hfc-cred*))))
      (33 (and (wp-p-challenge (wp-get "challenge" p))
               (equal (wp-get "user_verification" p) "required")
               (wp-p-text (wp-get "session_id" data)) (wp-p-text (wp-get "token" p))
               (list (cons :state :authenticating) (cons :challenge (wp-get "challenge" p))
                     (cons :token (wp-get "token" p))
                     (cons :sid (wp-get "session_id" data)) (cons :task "2fa_update"))))
      (34 (hfc-establish cfg data now))
      (37 (and (wp-p-challenge (wp-get "challenge" p))
               (list (cons :state :updating) (cons :challenge (wp-get "challenge" p))
                     (cons :key (h-get :key prior)) (cons :sid (h-get :sid prior))
                     (cons :task (h-get :task prior)) (cons :expires (h-get :expires prior)))))
      (38 (and (eq p :null)
               (list (cons :state :updated) (cons :credential-id *hfc-new-cred*))))
      (otherwise nil))))

(defund hfc-material (pending)
  (declare (xargs :guard t))
  (if (hfc-direct (h-get :pending pending)) (h-get :key (h-get :prior pending)) #x1d))

(defund hfc-receive (pending reply now)
  (declare (xargs :guard t))
  (let* ((n (h-get :pending pending)) (deadline (h-get :deadline pending))
         (prior (h-get :prior pending)) (cfg (h-get :cfg pending)))
    (and (hfc-ready n prior) (equal (hfc-config n prior) cfg)
         (natp now) (natp deadline) (< now deadline) (stringp reply)
         (let* ((out (ci-process pending n cfg :ssk *ci-ssk* (hfc-material pending) reply nil))
                (view (wp-at 3 (wp-at 1 out))))
           (and (eq (wp-at 0 out) :parsed)
                (case (wp-at 0 view)
                  (:success (hfc-success n prior cfg (wp-at 10 view) now))
                  (:refusal (list (cons :state :refused)))
                  (otherwise nil)))))))

(defthm hfc-no-late-acceptance
  (implies (or (not (h-get :pending pending)) (not (natp now))
               (not (natp (h-get :deadline pending)))
               (<= (h-get :deadline pending) now))
           (not (hfc-receive pending reply now)))
  :hints (("Goal" :in-theory (enable hfc-receive hfc-ready)))
  :rule-classes nil)

(local
 (defthm hfc-simple-results
   (and (not (h-get :pending (hfc-success n prior cfg data now)))
        (not (h-get :pending (list (cons :state :refused)))))
   :hints (("Goal" :in-theory (enable hfc-success hfc-establish h-get h-map)))))

(defthm hfc-accept-consumes
  (not (h-get :pending (hfc-receive pending reply now)))
  :hints (("Goal" :in-theory (enable hfc-receive)))
  :rule-classes nil)

; Conditional on this client's pending record, the committed key uses
; the verified server point, the provisional session, the finalize nonce
; and the very same assertion signature octets supplied in hfc-data.
(defthm hfc-admission-agrees
  (let* ((client (hfc-establish cfg data now))
         (peer (hfc-peer (wp-get "server_epub" (wp-get "p_data" data))))
         (limit (wp-get "session_expiration_time" data)))
    (implies client
             (and peer (equal (h-get :sid client) (wp-sid cfg))
                  (equal (h-get :task client) (wp-task cfg))
                  (equal (wp-get "session_id" data) (wp-sid cfg))
                  (equal (wp-get "task" data) (wp-task cfg))
                  (equal (h-get :expires client) limit) (< now limit)
                  (<= limit (+ 120 (hc-time 34)))
                  (equal (len (h-get :key client)) 32)
                  (equal (h-get :key client)
                         (ci-session :s384 :client *hfc-agreement-scalar* peer
                                     (ci-bytes (wp-binary (wp-echo cfg)))
                                     (ci-bytes (wp-ctx cfg)) (ci-bytes (wp-client cfg))
                                     (ci-bytes (wp-sid cfg)) (ci-bytes (wp-task cfg))
                                     (ci-bytes (wp-binary *hfc-signature*)))))))
  :hints (("Goal" :in-theory (enable hfc-establish h-map h-get)))
  :rule-classes nil)

(local
 (defthm hfc-parsed-tag
   (implies (eq (wp-at 0 out) :parsed) (eq (car out) :parsed))
   :hints (("Goal" :in-theory (enable wp-at)))))

(defthm hfc-accepted-reply
  (let* ((n (h-get :pending pending)) (cfg (h-get :cfg pending))
         (key (ci-resolve cfg (hfc-material pending) reply)) (inner (ci-decrypt-exec key reply)))
    (implies (hfc-receive pending reply now)
             (and (equal cfg (hfc-config n (h-get :prior pending)))
                  (natp now) (< now (h-get :deadline pending))
                  key inner (ci-verify-inner cfg :ssk *ci-ssk* inner)
                  (equal (wp-get "jwe_hash" (wp-payload inner)) (ci-bind-exec reply)))))
  :hints (("Goal" :in-theory (enable hfc-receive)
           :use ((:instance ci-process-checked
                            (prior pending) (ticket (h-get :pending pending))
                            (cfg (h-get :cfg pending)) (role :ssk) (pk *ci-ssk*)
                            (material (hfc-material pending)) (wire reply) (verifier nil))
                 (:instance hfc-parsed-tag
                            (out (ci-process pending (h-get :pending pending)
                                             (h-get :cfg pending) :ssk *ci-ssk*
                                             (hfc-material pending) reply nil))))))
  :rule-classes nil)
