;; W6.6 p_data syntax at draft 0d6f046 D281, D516-558, D589-718
;; and HANDLER-CONTRACT ded0c8c. Request or successful response only.
;; The outer codec supplies authenticated routing, pending state, presence
;; and failure handling. The checked JSON value retains the original strings.
;; This strict profile accepts exact field sets, nonempty protocol messages
;; and nonempty opaque strings. It does not interpret WebAuthn/OPAQUE bytes,
;; validate a point, bind a token/continuation, or infer entropy or UV.
(in-package "ACL2")
(include-book "../pkg2/base64")
(include-book "../pkg6/receive")
(include-book "../pkg8/fido-framing")

(defun wp-p-field (name x)
  (declare (xargs :guard t))
  (and (consp x) (eq (car x) :object) (consp (cdr x))
       (alistp (cadr x)) (cdr (assoc-equal name (cadr x)))))

;; Order-independent. The JSON domain excludes duplicate decoded names.
(defun wp-p-exact (names x)
  (declare (xargs :guard (true-listp names)))
  (and (consp x) (eq (car x) :object) (consp (cdr x))
       (alistp (cadr x)) (r2ps-json-valuep x)
       (let ((keys (strip-cars (cadr x))))
         (and (subsetp-equal names keys) (subsetp-equal keys names)))))

(defun wp-p-text (x)
  (declare (xargs :guard t))
  (and (stringp x) (not (equal x "")) (r2ps-utf8-stringp x)))

;; The standard padded alphabet is distinct from the internal WebAuthn
;; challenge spelling. Preserve the decoded octets without reserialization.
(defun wp-p-octets (x)
  (declare (xargs :guard t))
  (mv-let (ok bytes) (r2ps-base64-decode x)
    (and ok (stringp bytes) (not (equal bytes "")) bytes)))

(defun wp-p-challenge (x)
  (declare (xargs :guard t))
  (let ((bytes (wp-p-octets x)))
    (and (stringp bytes) (<= 16 (length bytes)))))

;; D657. Extend pkg8's two widths with P-256. Only the SEC1 framing
;; is checked here. The selected provider must verify the curve point.
(defun wp-p-epub (curve x)
  (declare (xargs :guard t))
  (let* ((bytes (wp-p-octets x))
         (point (and (stringp bytes) (ustring bytes))))
    (cond ((equal curve "P-256")
           (and (consp point) (equal (car point) 4) (equal (len point) 65)))
          ((equal curve "P-384") (r2ps-fido-epub-shapep point 97))
          ((equal curve "P-521") (r2ps-fido-epub-shapep point 133))
          (t nil))))

;; D541-558, gap 13. Only the binary field is base64. The continuation
;; is an opaque string, whose exact echo and authenticity are state checks.
(defun wp-p-offer-error (field x)
  (declare (xargs :guard t))
  (cond ((not (wp-p-exact (list field "continuation") x)) :offer-fields)
        ((not (wp-p-text (wp-p-field "continuation" x))) :continuation)
        ((not (wp-p-octets (wp-p-field field x))) :offer-base64)
        (t nil)))

(defun wp-p-challenge-error (login x)
  (declare (xargs :guard t))
  (cond ((not (wp-p-exact (if login '("challenge" "token" "user_verification")
                             '("challenge")) x)) :challenge-fields)
        ((not (wp-p-challenge (wp-p-field "challenge" x))) :challenge)
        ((and login (not (wp-p-text (wp-p-field "token" x)))) :token)
        ((and login (not (equal (wp-p-field "user_verification" x) "required")))
         :user-verification)
        (t nil)))

(defun wp-p-assertion-error (curve x)
  (declare (xargs :guard t))
  (let ((a (wp-p-field "assertion" x)))
    (cond ((not (wp-p-exact '("token" "assertion") x)) :finalize-fields)
          ((not (wp-p-text (wp-p-field "token" x))) :token)
          ((not (wp-p-exact '("client_epub" "credential_id" "authenticator_data"
                              "client_data" "signature") a)) :assertion-fields)
          ((not (wp-p-epub curve (wp-p-field "client_epub" a))) :client-epub)
          ((not (wp-p-octets (wp-p-field "credential_id" a))) :credential-id)
          ((not (wp-p-octets (wp-p-field "authenticator_data" a))) :authenticator-data)
          ((not (wp-p-octets (wp-p-field "client_data" a))) :client-data)
          ((not (wp-p-octets (wp-p-field "signature" a))) :signature)
          (t nil))))

(defun wp-p-creation-error (x)
  (declare (xargs :guard t))
  (cond ((not (wp-p-exact '("credential_id" "attestation_object" "client_data") x))
         :creation-fields)
        ((not (wp-p-octets (wp-p-field "credential_id" x))) :credential-id)
        ((not (wp-p-octets (wp-p-field "attestation_object" x))) :attestation-object)
        ((not (wp-p-octets (wp-p-field "client_data" x))) :client-data)
        (t nil)))

(defun wp-p-server-error (curve x)
  (declare (xargs :guard t))
  (cond ((not (wp-p-exact '("server_epub") x)) :server-fields)
        ((not (wp-p-epub curve (wp-p-field "server_epub" x))) :server-epub)
        (t nil)))

;; Classify before checking the value. Registration and update have the
;; same p_data formats. Their distinct authorization rules are external.
(defun wp-p-service (service)
  (declare (xargs :guard t))
  (or (equal service "create_session") (equal service "2fa_registration")
      (equal service "2fa_update")))

(defun wp-p-row (service protocol phase dir)
  (declare (xargs :guard t))
  (let ((login (equal service "create_session"))
        (request (eq dir :request)))
    (cond ((not (and (wp-p-service service)
                     (or request (eq dir :response)))) :invalid)
          ((equal protocol "opaque")
           (cond ((equal phase "evaluate") (if (or request login) :binary :response))
                 ((equal phase "finalize")
                  (cond ((not request) :null) (login :binary) (t :record)))
                 (t :invalid)))
          ((equal protocol "fido2")
           (cond ((equal phase "challenge")
                  (cond (request :null) (login :login-challenge) (t :creation-challenge)))
                 ((equal phase "finalize")
                  (if login (if request :assertion :server)
                    (if request :creation :null)))
                 (t :invalid)))
          (t :invalid))))

(defund wp-pdata-error (service protocol phase dir curve x)
  (declare (xargs :guard t))
  (let ((row (wp-p-row service protocol phase dir)))
    (cond ((eq row :invalid) :p-data-route)
          ((not x) :p-data-missing)
          ((eq row :null) (if (eq x :null) nil :p-data-null-required))
          ((eq x :null) :p-data-unexpected-null)
          ((not (r2ps-p-data-p x)) :p-data-type)
          (t (case row
               (:binary (if (wp-p-octets x) nil :p-data-base64))
               (:response (wp-p-offer-error "response" x))
               (:record (wp-p-offer-error "record" x))
               (:login-challenge (wp-p-challenge-error t x))
               (:creation-challenge (wp-p-challenge-error nil x))
               (:assertion (wp-p-assertion-error curve x))
               (:server (wp-p-server-error curve x))
               (:creation (wp-p-creation-error x))
               (otherwise :p-data-route))))))

(local (in-theory (disable wp-p-row wp-p-offer-error wp-p-challenge-error
                           wp-p-assertion-error wp-p-server-error wp-p-creation-error
                           wp-p-octets)))

(defthm wp-p-accepted-shape
  (implies (not (wp-pdata-error service protocol phase dir curve x))
           (and x (r2ps-p-data-p x)
                (not (eq (wp-p-row service protocol phase dir) :invalid))
                (iff (eq x :null) (eq (wp-p-row service protocol phase dir) :null))))
  :hints (("Goal" :in-theory (enable wp-pdata-error)))
  :rule-classes nil)

;; Gaps 17 and 18. This holds for login, registration and update.
(defthm wp-p-challenge-request-null
  (implies (wp-p-service service)
           (iff (not (wp-pdata-error service "fido2" "challenge" :request curve x))
                (eq x :null)))
  :hints (("Goal" :in-theory (e/d (wp-pdata-error wp-p-row) (wp-p-service))))
  :rule-classes nil)

(defthm wp-p-final-response-null
  (implies (and (wp-p-service service)
                (or (equal protocol "opaque")
                    (and (equal protocol "fido2") (not (equal service "create_session")))))
           (iff (not (wp-pdata-error service protocol "finalize" :response curve x))
                (eq x :null)))
  :hints (("Goal" :in-theory (e/d (wp-pdata-error wp-p-row) (wp-p-service))))
  :rule-classes nil)

(defthm wp-p-canonical-octets
  (implies (wp-p-octets x)
           (and (stringp (wp-p-octets x))
                (not (equal (wp-p-octets x) ""))
                (equal (r2ps-base64-encode (wp-p-octets x)) x)))
  :hints (("Goal" :use ((:instance r2ps-base64-accepted-is-canonical (encoded x)))
           :in-theory (e/d (wp-p-octets) (r2ps-base64-decode r2ps-base64-encode))))
  :rule-classes nil)

;; Project the syntax facts needed at the continuation and WebAuthn
;; boundaries without opening either provider's opaque byte strings.
(defthm wp-p-accepted-binary
  (implies (and (not (wp-pdata-error service protocol phase dir curve x))
                (eq (wp-p-row service protocol phase dir) :binary))
           (wp-p-octets x))
  :hints (("Goal" :in-theory (enable wp-pdata-error)))
  :rule-classes nil)

(defthm wp-p-accepted-offer
  (let* ((row (wp-p-row service protocol phase dir))
         (field (if (eq row :response) "response" "record")))
    (implies (and (not (wp-pdata-error service protocol phase dir curve x))
                  (or (eq row :response) (eq row :record)))
             (and (wp-p-exact (list field "continuation") x)
                  (wp-p-text (wp-p-field "continuation" x))
                  (wp-p-octets (wp-p-field field x)))))
  :hints (("Goal" :in-theory (e/d (wp-pdata-error wp-p-offer-error)
                                 (wp-p-exact wp-p-text wp-p-field))))
  :rule-classes nil)

(defthm wp-p-accepted-challenge
  (let ((row (wp-p-row service protocol phase dir))
        (bytes (wp-p-octets (wp-p-field "challenge" x))))
    (implies (and (not (wp-pdata-error service protocol phase dir curve x))
                  (or (eq row :login-challenge) (eq row :creation-challenge)))
             (and (stringp bytes) (<= 16 (length bytes))
                  (implies (eq row :login-challenge)
                           (and (wp-p-text (wp-p-field "token" x))
                                (equal (wp-p-field "user_verification" x)
                                       "required"))))))
  :hints (("Goal" :in-theory (e/d (wp-pdata-error wp-p-challenge-error)
                                 (wp-p-exact wp-p-text wp-p-field))))
  :rule-classes nil)

(defthm wp-p-accepted-assertion
  (let ((a (wp-p-field "assertion" x)))
    (implies (not (wp-pdata-error "create_session" "fido2" "finalize" :request curve x))
             (and (wp-p-text (wp-p-field "token" x))
                  (wp-p-epub curve (wp-p-field "client_epub" a))
                  (wp-p-octets (wp-p-field "credential_id" a))
                  (wp-p-octets (wp-p-field "authenticator_data" a))
                  (wp-p-octets (wp-p-field "client_data" a))
                  (wp-p-octets (wp-p-field "signature" a)))))
  :hints (("Goal" :in-theory (e/d (wp-pdata-error wp-p-assertion-error)
                                 (wp-p-exact wp-p-text wp-p-field wp-p-epub))))
  :rule-classes nil)

(defthm wp-p-accepted-creation
  (implies (and (not (wp-pdata-error service protocol phase dir curve x))
                (eq (wp-p-row service protocol phase dir) :creation))
           (and (wp-p-octets (wp-p-field "credential_id" x))
                (wp-p-octets (wp-p-field "attestation_object" x))
                (wp-p-octets (wp-p-field "client_data" x))))
  :hints (("Goal" :in-theory (e/d (wp-pdata-error wp-p-creation-error)
                                 (wp-p-exact wp-p-field))))
  :rule-classes nil)

(defthm wp-p-accepted-login-reply
  (implies (not (wp-pdata-error "create_session" "fido2" "finalize" :response curve x))
           (and (wp-p-exact '("server_epub") x)
                (wp-p-epub curve (wp-p-field "server_epub" x))))
  :hints (("Goal" :in-theory (e/d (wp-pdata-error wp-p-server-error)
                                 (wp-p-exact wp-p-field wp-p-epub))))
  :rule-classes nil)

(defthm wp-p-rejection-keyword
  (let ((err (wp-pdata-error service protocol phase dir curve x)))
    (implies err (keywordp err)))
  :hints (("Goal" :in-theory
           (e/d (wp-pdata-error wp-p-creation-error wp-p-assertion-error
                 wp-p-server-error wp-p-challenge-error wp-p-offer-error)
                (wp-p-exact wp-p-challenge wp-p-epub wp-p-field wp-p-text))))
  :rule-classes nil)
