; Independent W1.7 observer fixtures for G9. No g9-prepare or
; g9-expected calls produce inputs. Constants denote symbolic references.
(in-package "ACL2")
(include-book "gate")
(include-book "../w17/profiles")
; S521 supplemental check changes the SSK only.
(defun rw-map (suite)
  (let ((m (w17-profile (not (eq suite :s384)))))
    (if (eq suite :s521)
        (update-nth 3 (cons '(:ssk :s521 "ssk" :server-sign) (cdr (cadddr m))) m)
      m)))
(defun rw-attest (id slot suite key kid curve details)
  (list slot id :v1 "ctx" "client" suite key kid
        (if (eq suite :a256gcm) :oct :ec) curve details))
(defun rw-verify (id request suite)
  (if request
      (if (eq suite :s384)
          (rw-attest id '(:verify :csk) :s384 :client-sign "csk" "P-384"
                     '(:jws "ES384" :jwe-hash-sha256))
        (rw-attest id '(:verify :csk) :s256 :client-sign "csk" "P-256"
                   '(:jws "ES256" :jwe-hash-sha256)))
    (if (eq suite :s521)
        (rw-attest id '(:verify :ssk) :s521 :server-sign "ssk" "P-521"
                   '(:jws "ES512" :response))
      (rw-attest id '(:verify :ssk) :s384 :server-sign "ssk" "P-384"
                 '(:jws "ES384" :response)))))
(defun rw-point (request)
  (r2ps-read-jose-header
   (if request
       "{\"kty\":\"EC\",\"crv\":\"P-384\",\"x\":\"AQ\",\"y\":\"Ag\"}"
     "{\"kty\":\"EC\",\"crv\":\"P-384\",\"x\":\"Aw\",\"y\":\"BA\"}")))
(defun rw-ephemeral-text (phase request)
  (if (eq phase :complete)
      (if request
          "{\"kty\":\"EC\",\"crv\":\"P-384\",\"x\":\"BQ\",\"y\":\"Bg\"}"
        "{\"kty\":\"EC\",\"crv\":\"P-384\",\"x\":\"Bw\",\"y\":\"CA\"}")
    (if request
        "{\"kty\":\"EC\",\"crv\":\"P-384\",\"x\":\"AQ\",\"y\":\"Ag\"}"
      "{\"kty\":\"EC\",\"crv\":\"P-384\",\"x\":\"Aw\",\"y\":\"BA\"}")))
(defun rw-phase-map (suite phase)
  (let* ((m (rw-map suite))
         (a (r2ps-read-jose-header (rw-ephemeral-text phase t)))
         (b (r2ps-read-jose-header (rw-ephemeral-text phase nil)))
         (rows (update-nth 4 (list :request-epk :s384 "req" a) (cadddr m))))
    (update-nth 3 (update-nth 5 (list :response-epk :s384 "res" b) rows) m)))
(defun rw-phase-outer (phase request)
  (g9-wrap
   (concatenate 'string
    "{\"typ\":\"r2ps-1fa\",\"alg\":\"ECDH-ES\",\"enc\":\"A256GCM\",\"cty\":\"jose\","
    (if request
        "\"kid\":\"sak\",\"apu\":\"Y2xpZW50\",\"apv\":\"Y3R4\",\"epk\":"
      "\"kid\":\"cak\",\"apu\":\"Y3R4\",\"apv\":\"Y2xpZW50\",\"epk\":")
    (rw-ephemeral-text phase request) "}")))
(defun rw-agree (id request)
  (let ((ep (if (consp id) (r2ps-read-jose-header (rw-ephemeral-text (cadr id) request))
              (rw-point request)))
        (key (if request :server-agree :client-agree))
        (kid (if request "sak" "cak")))
    (list
     (rw-attest id (if request '(:transport-ka :sak) '(:transport-ka :cak))
                :s384 key kid "P-384"
                (list :ecdh-es ep :point-validated :finite 48 :concat-kdf :sha256
                      :ordered-party-octets :a256gcm 32))
     (rw-attest id (if request '(:transport-ka :request-epk) '(:transport-ka :response-epk))
                :s384 ep (if request "req" "res") "P-384"
                (list :ecdh-es key :point-validated :finite 48 :concat-kdf :sha256
                      :ordered-party-octets :a256gcm 32))
     (rw-attest id (if request '(:open :sak) '(:open :cak))
                :s384 key kid "P-384" '(:ecdh-es :a256gcm 32 :protected-aad)))))
(defun rw-rows (id request direct suite)
  (append (if direct
              (list (rw-attest id '(:open :direct) :a256gcm :derived-cek "sid" nil
                               '(:dir :a256gcm 32 :protected-aad)))
            (rw-agree id request))
          (list (rw-verify id request suite))))
(defun rw-outer (request direct)
  (cond (direct *g9-dir*) (request *g9-first*) (t *w17-outer-response*)))
(defun rw-inner (request suite)
  (g9-sign-fixture (if request (if (eq suite :s384) "ES384" "ES256")
                     (if (eq suite :s521) "ES512" "ES384")) request))
(defun rw-fido-rows (id suite)
  (list (if (eq suite :s384)
            (rw-attest id '(:assertion :credential) :s384 :credential-key "cred"
                       "P-384" '(:webauthn :ecdsa :sha384 :validated))
          (rw-attest id '(:assertion :credential) :s256 :credential-key "cred"
                     "P-256" '(:webauthn :ecdsa :sha256 :validated)))
        (rw-attest id '(:factor-ka :client-ephemeral) :s384 :ce "ce" "P-384"
                   '(:ecdh :se :point-validated :finite :padded-x 48))
        (rw-attest id '(:factor-ka :server-ephemeral) :s384 :se "se" "P-384"
                   '(:ecdh :ce :point-validated :finite :padded-x 48))
        (rw-attest id '(:derive :client-ephemeral) :s384 :ce "ce" "P-384"
                   '(:hkdf :sha384 :ecdh-x 48 :decoded-finalize-nonce 32
                     "r2ps-2fa_authentication-fido2" :lp-transcript :sha384
                     :mode :context :client :session :client-point :server-point
                     :task-presence :assertion-signature))))
; Named public suite descriptors only.
(defconst *rw-profile*
  '(:opaque-3dh :p384-sha384 :modeoprf "P-384" :compressed :validated :serialized-group
    (:hkdf :hmac :sha384) (:argon2id 19 :zero-salt-16 65536 3 4 48 :empty-secret :empty-ad)
    (:lp "R2PS-1.0-opaque" :s384 "ctx")))
(defun rw-opq-rows (id)
  (list (rw-attest id '(:device :cak) :s384 :client-agree "cak" "P-384"
                   '(:hash-to-curve "P384_XMD:SHA-384_SSWU_RO_" "R2PS-1.0-DE-PWD-"
                     :padded-x 48 :hkdf :sha384 :zero-salt-hash-width))
        (rw-attest id '(:opaque-check :opaque) :s384 :generation "opaque" "P-384" *rw-profile*)
        (rw-attest id '(:derive :opaque) :s384 :generation "opaque" "P-384"
                   (list :hkdf :sha384 :opaque-session-input :decoded-finalize-nonce 32
                         :lp "R2PS-1.0-opaque-cek" *rw-profile*
                         :client-identity :server-identity :session-id))))
(defun rw-factor (mode suite phase request)
  (let* ((id (list :open phase (if request :client :server)))
         (mechanism (if (eq mode :opq) :opaque :fido2))
         (p (list id :v1 :1fa (if request :request :success) :create mechanism phase))
         (rows (append (rw-rows id request nil suite)
                       (and (eq phase :complete)
                            (if (eq mode :opq) (rw-opq-rows id) (rw-fido-rows id suite)))))
         (rec (g9-receipt p (rw-phase-map suite phase) (rw-phase-outer phase request)
                          (rw-inner request suite) rows)))
    (and (equal (nth 6 rec) (list :dispatch id :v1 :create))
         (equal (nth 5 rec) rows) (equal (len rows) (if (eq phase :start) 4
                                                       (if (eq mode :opq) 7 8))))))
(defthm rw-profile-check
  (and (rb-role-map (rw-map :mixed)) (rb-role-map (rw-map :s384))
       (rb-role-map (rw-map :s521))
       (rw-factor :opq :mixed :complete t) (rw-factor :platform :s384 :complete nil))
  :rule-classes nil)
