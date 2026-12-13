; W4.6b suite variant of response/schema.lisp at 71c830d. Reuses RA pending and history.
; G4 (GOALS bb150a6), symbolic public, final session and sign slice.
; The gap 14 presence rule follows the proposal at 0183b96. These lists
; represent decoded fields in canonical order, not a JSON parser or JOSE.
(in-package "ACL2")
(include-book "../../spike/mode")

(defun rb-label-p (x)
  (and (symbolp x) (not (equal x nil))))

(include-book "authority")
(defun rb-peer-p (peer)
  (and (true-listp peer) (equal (len peer) 4)
       (rb-authority (car peer)) (stringp (cadr peer))
       (stringp (caddr peer)) (rb-label-p (cadddr peer))))

; Request direction. The symbolic epk is indexed by the fresh nonce.
; Generation and freshness of both values are obligations of the sender.
(defun rb-request-header (peer nonce mode sid)
  (case mode
    (:1fa (list :typ :r2ps-1fa :alg :ecdh-es :enc :a256gcm
                :epk (list :request-epk nonce)
                :kid (list :server-agreement (car peer) (cadr peer))
                :apu (caddr peer) :apv (cadr peer) :cty :jose))
    (:2fa (list :typ :r2ps-2fa :alg :dir :enc :a256gcm :kid sid :cty :jose))
    (otherwise nil)))

; For create-session the payload label denotes KE3 in the OPAQUE
; finalize request. The initial exchange requested task :sign. For
; sign the payload label denotes the data to sign.
; Record the request signing input as a private observation, including
; its timestamp and digest of the original encoded protected segment.
(defun rb-request-at (peer nonce service sid payload iat)
  (let* ((mode (if (eq service :public) :1fa (sp-required service)))
         (h (rb-request-header peer nonce mode sid))
         (key (list :csk (cadr peer) (caddr peer) (cadddr peer)))
         (input (list (list :r2ps-request+jws (rb-client-alg peer) key)
                      "1.0" nonce iat payload service
                      (list :sha-256 (list :ascii-protected-segment h)))))
    (list peer nonce mode sid service payload h iat key input)))

(defun rb-request (peer nonce service sid payload)
  (rb-request-at peer nonce service sid payload 0))

(defun rb-request-p (q)
  (let ((peer (car q)) (nonce (cadr q)) (sid (nth 3 q))
        (service (nth 4 q)) (payload (nth 5 q)))
    (and (rb-peer-p peer) (rb-label-p nonce) (rb-label-p payload)
         (case service
           ((:create-session :public) (equal sid nil))
           (:sign (stringp sid))
           (otherwise nil))
         (natp (nth 7 q))
         (equal q (rb-request-at peer nonce service sid payload (nth 7 q))))))

(defun rb-created-data (sid expiry)
  (list :success t :session-id sid :p-data :null :task :sign
        :session-expiration-time expiry))

; The sign result is an opaque service-specific value.
(defun rb-signed-data (result)
  (list :success t :result result))

; Classification alone never validates a response.
(defun rb-class (data)
  (if (equal (cadr data) t) :success :error))

(defun rb-schema (q data)
  (and (rb-request-p q)
       (or (equal data '(:success nil))
           (case (nth 4 q)
             (:create-session
              (and (stringp (nth 3 data)) (natp (nth 9 data))
                   (equal data (rb-created-data (nth 3 data) (nth 9 data)))))
             (:public (equal data '(:success t :public :answer)))
             (:sign
              (and (rb-label-p (nth 3 data))
                   (equal data (rb-signed-data (nth 3 data)))))
             (otherwise nil)))))

(defthm rb-create-request-valid
  (implies (and (rb-peer-p peer) (rb-label-p nonce) (rb-label-p ke3))
           (rb-request-p (rb-request peer nonce :create-session nil ke3))))

(defthm rb-sign-request-valid
  (implies (and (rb-peer-p peer) (rb-label-p nonce)
                (stringp sid) (rb-label-p document))
           (rb-request-p (rb-request peer nonce :sign sid document))))

(defthm rb-created-success
  (implies (and (rb-request-p q) (equal (nth 4 q) :create-session)
                (stringp sid) (natp expiry))
           (and (rb-schema q (rb-created-data sid expiry))
                (equal (rb-class (rb-created-data sid expiry)) :success)))
  :hints (("Goal" :in-theory (disable rb-request-p)))
  :rule-classes nil)

(defthm rb-signed-success
  (implies (and (rb-request-p q) (equal (nth 4 q) :sign)
                (rb-label-p result))
           (and (rb-schema q (rb-signed-data result))
                (equal (rb-class (rb-signed-data result)) :success)))
  :hints (("Goal" :in-theory (disable rb-request-p)))
  :rule-classes nil)

(defthm rb-schema-success-exact
  (implies (and (rb-schema q data) (equal (rb-class data) :success))
           (or (and (equal (nth 4 q) :public)
                    (equal data '(:success t :public :answer)))
               (and (equal (nth 4 q) :create-session)
                    (stringp (nth 3 data)) (natp (nth 9 data))
                    (equal data (rb-created-data (nth 3 data) (nth 9 data))))
               (and (equal (nth 4 q) :sign)
                    (rb-label-p (nth 3 data))
                    (equal data (rb-signed-data (nth 3 data))))))
  :hints (("Goal" :in-theory (disable rb-request-p)))
  :rule-classes nil)

; All services use exactly the same protected failure data. In 2FA the
; envelope can still identify a session independently of these fields.
(defthm rb-schema-error-exact
  (equal (and (rb-schema q data) (equal (rb-class data) :error))
         (and (rb-request-p q) (equal data '(:success nil))))
  :hints (("Goal" :in-theory (disable rb-request-p)))
  :rule-classes nil)

(defthm rb-error-no-session-id
  (implies (and (rb-schema q data) (equal (rb-class data) :error))
           (not (member-equal :session-id data)))
  :hints (("Goal" :use rb-schema-error-exact
                  :in-theory (disable rb-schema rb-class)))
  :rule-classes nil)

(defthm rb-schema-boolean
  (booleanp (rb-schema q data))
  :rule-classes :type-prescription)

(defthm rb-schema-examples
  (let* ((peer '((:s :s384 :s256) "ctx" "client" :reg))
         (q1 (rb-request peer :n1 :create-session nil :ke3))
         (q2 (rb-request peer :n2 :sign "sid" :document))
         (created (rb-created-data "sid" 200))
         (signed (rb-signed-data :signature))
         (failure '(:success nil)))
    (and (rb-request-p q1) (equal (nth 2 q1) :1fa)
         (rb-request-p q2) (equal (nth 2 q2) :2fa)
         (rb-schema q1 created) (equal (rb-class created) :success)
         (rb-schema q2 signed) (equal (rb-class signed) :success)
         (rb-schema q1 failure) (rb-schema q2 failure)
         (equal (rb-class failure) :error)))
  :rule-classes nil)
