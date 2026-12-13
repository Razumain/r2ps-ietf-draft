;; Parallel suite observer for the W5.10b operation schedule. Provider
;; constants are test inputs, independent of the trusted role planner.
(in-package "ACL2")
(include-book "transport")

(defconst *wc-reply*
  (g9-wrap "{\"typ\":\"r2ps-1fa\",\"alg\":\"ECDH-ES\",\"enc\":\"A256GCM\",\"cty\":\"jose\",\"kid\":\"cak\",\"apu\":\"Y3R4\",\"apv\":\"Y2xpZW50\",\"epk\":{\"kty\":\"EC\",\"crv\":\"P-384\",\"x\":\"AQ\",\"y\":\"Ag\"}}"))

(defun wc-ec (id action role key kid detail small)
  (list (list action role) id :v1 "ctx" "client" (if small :s256 :s384)
        key kid :ec (if small "P-256" "P-384") detail))

(defun wc-outer-log (id req direct)
  (if direct
      (list (list '(:open :direct) id :v1 "ctx" "client" :a256gcm
                  :derived-cek "sid" :oct nil '(:dir :a256gcm 32 :protected-aad)))
    (let* ((e (g9-sample-point :s384)) (role (if req :sak :cak))
           (k (if req :server-agree :client-agree)) (kid (if req "sak" "cak")))
      (list
       (wc-ec id :transport-ka role k kid
              (list :ecdh-es e :point-validated :finite 48 :concat-kdf
                    :sha256 :ordered-party-octets :a256gcm 32) nil)
       (wc-ec id :transport-ka (if req :request-epk :response-epk)
              e (if req "req" "res")
              (list :ecdh-es k :point-validated :finite 48 :concat-kdf
                    :sha256 :ordered-party-octets :a256gcm 32) nil)
       (wc-ec id :open role k kid '(:ecdh-es :a256gcm 32 :protected-aad) nil)))))

(defconst *wc-opq*
  '(:opaque-3dh :p384-sha384 :modeoprf "P-384" :compressed :validated :serialized-group
    (:hkdf :hmac :sha384) (:argon2id 19 :zero-salt-16 65536 3 4 48 :empty-secret :empty-ad)
    (:lp "R2PS-1.0-opaque" :s384 "ctx")))

(defun wc-provider-factor (id op factor mixed)
  (cond
   ((not (member-eq op '(:open :finalize))) nil)
   ((eq factor :opaque)
    (list* (wc-ec id :device :cak :client-agree "cak"
                  '(:hash-to-curve "P384_XMD:SHA-384_SSWU_RO_" "R2PS-1.0-DE-PWD-"
                    :padded-x 48 :hkdf :sha384 :zero-salt-hash-width) nil)
           (wc-ec id (if (eq op :open) :opaque-check :opaque-record) :opaque
                  :generation "opaque" *wc-opq* nil)
           (and (eq op :open)
                (list (wc-ec id :derive :opaque :generation "opaque"
                             (list :hkdf :sha384 :opaque-session-input :decoded-finalize-nonce 32
                                   :lp "R2PS-1.0-opaque-cek" *wc-opq*
                                   :client-identity :server-identity :session-id) nil)))))
   (t
    (cons (wc-ec id (if (eq op :open) :assertion :registration) :credential
                 :credential-key "cred"
                 (list :webauthn :ecdsa (if mixed :sha256 :sha384) :validated) mixed)
          (and (eq op :open)
               (list (wc-ec id :factor-ka :client-ephemeral :ce "ce"
                            '(:ecdh :se :point-validated :finite :padded-x 48) nil)
                     (wc-ec id :factor-ka :server-ephemeral :se "se"
                            '(:ecdh :ce :point-validated :finite :padded-x 48) nil)
                     (wc-ec id :derive :client-ephemeral :ce "ce"
                            '(:hkdf :sha384 :ecdh-x 48 :decoded-finalize-nonce 32
                              "r2ps-2fa_authentication-fido2" :lp-transcript :sha384
                              :mode :context :client :session :client-point :server-point
                              :task-presence :assertion-signature) nil)))))))

;; Select by the local operation and the delivered protected mode.
;; A :wrong signature label is modeled by a supported but unselected alg.
(defun wc-observe-suite (r reply mixed)
  (let* ((req (not reply)) (p (nth 8 r))
         (wire (cdr (if req (nth 9 r) (cadr (nth 11 r)))))
         (inner (caddr wire)) (dir (nth 4 inner))
         (id (list (nth 5 p) dir)) (op (cadar r)) (f (cadr (caddr r)))
         (direct (eq (caar wire) :r2ps-2fa))
         (step (case op ((:open :finalize) :complete) ((:reserve :begin) :start) (t :none)))
         (service (case op ((:reserve :open) :create) ((:begin :finalize) :register)
                         (:private :sign) (t :public)))
         (plan (list id :v1 (nth 4 p) dir service (if (eq step :none) :none f) step))
         (small (and req mixed))
         (alg (if (or small (eq (caddr inner) :wrong)) "ES256" "ES384"))
         (verify (wc-ec id :verify (if req :csk :ssk)
                        (if req :client-sign :server-sign) (if req "csk" "ssk")
                        (list :jws (if small "ES256" "ES384")
                              (if req :jwe-hash-sha256 :response)) small)))
    (list plan (if mixed *g9-mixed* *g9-primary*)
          (cond (direct *g9-dir*) (req *g9-first*) (t *wc-reply*))
          (g9-sign-fixture alg req)
          (append (wc-outer-log id req direct)
                  (cons verify (wc-provider-factor id op f mixed))))))

(defun wc-terminal (obs)
  (let* ((p (car obs)) (c (cadr obs)) (o (caddr obs))
         (j (cadddr obs)) (rows (nth 4 obs))
         (prefix (take (if (eq (caddr p) :2fa) 1 3) rows))
         (attempts (list (list :envelope p c o j prefix)
                         (list :inner p c o j (take (1+ (len prefix)) rows))
                         (list :factor p c o j rows))))
    (sb-terminal (sb-submit attempts obs))))

(defun wc-suite-ok (obs)
  (let* ((p (car obs)) (c (cadr obs)) (o (caddr obs))
         (j (cadddr obs)) (rows (nth 4 obs)) (result (wc-terminal obs)))
    (and (equal (car result) (car p)) (equal (cadr result) c)
         (equal (caddr result) (list :dispatch (car p) :v1 (nth 4 p)))
         (equal (cadddr result) rows)
         (g9-dispatch p c o j rows)
         (not (g9-dispatch p c o j (butlast rows 1))))))

(defun wc-profiles (rows mixed)
  (if (atom rows) t
    (let ((r (car rows)))
      (and (wc-server r) (nth 11 r)
           (wc-suite-ok (wc-observe-suite r nil mixed))
           (wc-suite-ok (wc-observe-suite r t mixed))
           (wc-profiles (cdr rows) mixed)))))

(defun wc-profile-keys (keys mixed)
  (if (atom keys) t
    (let ((rows (wb-by-key (car keys))))
      (and (consp rows) (wc-profiles rows mixed)
           (wc-profile-keys (cdr keys) mixed)))))
