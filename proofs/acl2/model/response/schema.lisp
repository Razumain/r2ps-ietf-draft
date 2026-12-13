; G4 (GOALS bb150a6), symbolic final OPAQUE and sign service slice.
; The gap 14 presence rule follows the proposal at 0183b96. These lists
; represent decoded fields in canonical order, not a JSON parser or JOSE.
(in-package "ACL2")
(include-book "../../spike/mode")

(defun ra-label-p (x)
  (and (symbolp x) (not (equal x nil))))

(defun ra-peer-p (peer)
  (and (true-listp peer) (equal (len peer) 4)
       (ra-label-p (car peer)) (ra-label-p (cadr peer))
       (ra-label-p (caddr peer)) (ra-label-p (cadddr peer))))

; Request direction. The symbolic epk is indexed by the fresh nonce.
; Generation and freshness of both values are obligations of the sender.
(defun ra-request-header (peer nonce mode sid)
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
(defun ra-request-at (peer nonce service sid payload iat)
  (let* ((mode (sp-required service))
         (h (ra-request-header peer nonce mode sid))
         (key (list :csk (cadr peer) (caddr peer) (cadddr peer)))
         (input (list (list :r2ps-request+jws :es256 key)
                      "1.0" nonce iat payload service
                      (list :sha-256 (list :ascii-protected-segment h)))))
    (list peer nonce mode sid service payload h iat key input)))

(defun ra-request (peer nonce service sid payload)
  (ra-request-at peer nonce service sid payload 0))

(defun ra-request-p (q)
  (let ((peer (car q)) (nonce (cadr q)) (sid (nth 3 q))
        (service (nth 4 q)) (payload (nth 5 q)))
    (and (ra-peer-p peer) (ra-label-p nonce) (ra-label-p payload)
         (case service
           (:create-session (equal sid nil))
           (:sign (stringp sid))
           (otherwise nil))
         (natp (nth 7 q))
         (equal q (ra-request-at peer nonce service sid payload (nth 7 q))))))

(defun ra-created-data (sid expiry)
  (list :success t :session-id sid :p-data :null :task :sign
        :session-expiration-time expiry))

; The sign result is an opaque service-specific value.
(defun ra-signed-data (result)
  (list :success t :result result))

; Classification alone never validates a response.
(defun ra-class (data)
  (if (equal (cadr data) t) :success :error))

(defun ra-schema (q data)
  (and (ra-request-p q)
       (or (equal data '(:success nil))
           (case (nth 4 q)
             (:create-session
              (and (stringp (nth 3 data)) (natp (nth 9 data))
                   (equal data (ra-created-data (nth 3 data) (nth 9 data)))))
             (:sign
              (and (ra-label-p (nth 3 data))
                   (equal data (ra-signed-data (nth 3 data)))))
             (otherwise nil)))))

(defthm ra-create-request-valid
  (implies (and (ra-peer-p peer) (ra-label-p nonce) (ra-label-p ke3))
           (ra-request-p (ra-request peer nonce :create-session nil ke3))))

(defthm ra-sign-request-valid
  (implies (and (ra-peer-p peer) (ra-label-p nonce)
                (stringp sid) (ra-label-p document))
           (ra-request-p (ra-request peer nonce :sign sid document))))

(defthm ra-created-success
  (implies (and (ra-request-p q) (equal (nth 4 q) :create-session)
                (stringp sid) (natp expiry))
           (and (ra-schema q (ra-created-data sid expiry))
                (equal (ra-class (ra-created-data sid expiry)) :success)))
  :hints (("Goal" :in-theory (disable ra-request-p)))
  :rule-classes nil)

(defthm ra-signed-success
  (implies (and (ra-request-p q) (equal (nth 4 q) :sign)
                (ra-label-p result))
           (and (ra-schema q (ra-signed-data result))
                (equal (ra-class (ra-signed-data result)) :success)))
  :hints (("Goal" :in-theory (disable ra-request-p)))
  :rule-classes nil)

(defthm ra-schema-success-exact
  (implies (and (ra-schema q data) (equal (ra-class data) :success))
           (or (and (equal (nth 4 q) :create-session)
                    (stringp (nth 3 data)) (natp (nth 9 data))
                    (equal data (ra-created-data (nth 3 data) (nth 9 data))))
               (and (equal (nth 4 q) :sign)
                    (ra-label-p (nth 3 data))
                    (equal data (ra-signed-data (nth 3 data))))))
  :hints (("Goal" :in-theory (disable ra-request-p)))
  :rule-classes nil)

; Both services use exactly the same protected failure data. In 2FA the
; envelope can still identify a session independently of these fields.
(defthm ra-schema-error-exact
  (equal (and (ra-schema q data) (equal (ra-class data) :error))
         (and (ra-request-p q) (equal data '(:success nil))))
  :hints (("Goal" :in-theory (disable ra-request-p)))
  :rule-classes nil)

(defthm ra-error-no-session-id
  (implies (and (ra-schema q data) (equal (ra-class data) :error))
           (not (member-equal :session-id data)))
  :hints (("Goal" :use ra-schema-error-exact
                  :in-theory (disable ra-schema ra-class)))
  :rule-classes nil)

(defthm ra-schema-boolean
  (booleanp (ra-schema q data))
  :rule-classes :type-prescription)

(defthm ra-schema-examples
  (let* ((peer '(:s :ctx :c1 :reg))
         (q1 (ra-request peer :n1 :create-session nil :ke3))
         (q2 (ra-request peer :n2 :sign "sid" :document))
         (created (ra-created-data "sid" 200))
         (signed (ra-signed-data :signature))
         (failure '(:success nil)))
    (and (ra-request-p q1) (equal (nth 2 q1) :1fa)
         (ra-request-p q2) (equal (nth 2 q2) :2fa)
         (ra-schema q1 created) (equal (ra-class created) :success)
         (ra-schema q2 signed) (equal (ra-class signed) :success)
         (ra-schema q1 failure) (ra-schema q2 failure)
         (equal (ra-class failure) :error)))
  :rule-classes nil)
