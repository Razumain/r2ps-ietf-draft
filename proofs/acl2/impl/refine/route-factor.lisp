;; W7.4. Successful factor completions only. Obtain the actual checked
;; provider and key derivation from the real plan. Provider internals
;; require the separately named external profile observations below.
(in-package "ACL2")
(include-book "route-dispatch")
(include-book "../handlers/atomic")

(defund r9-provider (req now obs)
  (h-provider req now obs
              (if (h-login req) (if (h-opaque req) :ke3 :assertion)
                (if (h-opaque req) :record :creation))))

(defund r9-admitted (plan)
  (h-get :session (h-get :args plan)))

(defund r9-completion (row)
  (let ((req (h-get :req row)) (plan (h-get :plan row)))
    (and (r9-go row) (h-final req)
         (member-equal (h-get :mech req) '("opaque" "fido2"))
         (if (h-login req) (r9-admitted plan)
           (and (member-equal (h-get :svc req) '("2fa_registration" "2fa_update"))
                (eq (h-get :op plan) :install))))))

(defund r9-login-key (st req now obs)
  (let ((run (h-pending st req)) (p (r9-provider req now obs)))
    (if (h-opaque req)
        (ci-d-opaque-exec :s384 (h-get :secret p)
                          (ci-bytes (wp-binary (h-get :nonce req)))
                          (ci-bytes (h-get :ctx st)) (ci-bytes (h-get :client req))
                          (ci-bytes (h-get :sid run)))
      (h-fido-key st req run p (wp-get "assertion" (h-pdata req))))))

(local
 (defthm r9-no-session
   (not (h-get :session nil))
   :hints (("Goal" :in-theory (enable h-get h-map)))))

(local
 (defthm r9-projections
   (and (not (h-get :session (list (cons :ledger l) (cons :terminal x))))
        (equal (h-get :key (h-session st req now run key)) key)
        (equal (h-get :session
                 (list (cons :session s) (cons :ledger l) (cons :terminal x))) s))
   :hints (("Goal" :in-theory (enable h-session h-map h-get)))))

(local
 (defthm r9-32
   (implies (h-admission-p st req now obs run key)
            (equal (len key) 32))
   :hints (("Goal" :in-theory (enable h-admission-p)))
   :rule-classes nil))

(local
 (defthm r9-admission
   (let ((s (r9-admitted (h-admission st req now obs run key ledger terminal pdata))))
     (implies s (and (equal (h-get :key s) key) (equal (len key) 32))))
   :hints (("Goal" :in-theory (enable h-admission r9-admitted)
            :use r9-32))
   :rule-classes nil))

(local
 (defthm r9-no-stop
   (and (not (r9-admitted (h-stop ledger terminal)))
        (not (r9-admitted (h-refuse))))
   :hints (("Goal" :in-theory (enable r9-admitted h-get h-map h-plan)))))

(local
 (defthm r9-ke3
   (let ((p (h-provider req now obs :ke3)) (run (h-pending st req))
         (s (r9-admitted (h-ke3 st req now obs))))
     (implies (and (h-login req) (h-opaque req) s)
              (and p (equal (h-get :id run) (h-get :id p))
                   (equal (h-get :valid p) t)
                   (equal (h-get :key s) (r9-login-key st req now obs))
                   (equal (len (h-get :key s)) 32))))
   :hints (("Goal" :in-theory (e/d (h-ke3 r9-provider r9-login-key)
                                    (h-stop h-refuse h-pending))
            :use ((:instance r9-admission
                     (run (h-pending st req)) (key (r9-login-key st req now obs))
                     (ledger (h-account :success (h-ledger st req) (h-get :params st)))
                     (terminal nil) (pdata "null")))))
   :rule-classes nil))

(local
 (defthm r9-live
   (implies (h-live-ceremony st now run p)
            (and p (equal (h-get :id run) (h-get :id p))))
   :hints (("Goal" :in-theory (enable h-live-ceremony)))
   :rule-classes nil))

(local
 (defthm r9-valid
   (implies (h-assertion-ok st req p a)
            (equal (h-get :valid p) t))
   :hints (("Goal" :in-theory (e/d (h-assertion-ok) (p384-valid-point-p))))
   :rule-classes nil))

(local
 (defthm r9-consume
   (equal (h-challenge matched valid)
          (cond ((not (eq matched t)) :live) ((eq valid t) :consumed) (t :failed)))
   :hints (("Goal" :use h-challenge-decision))))

(local
 (defthm r9-assertion
   (let ((p (h-provider req now obs :assertion)) (run (h-pending st req))
         (s (r9-admitted (h-assertion st req now obs))))
     (implies (and (h-login req) (not (h-opaque req)) s)
              (and p (equal (h-get :id run) (h-get :id p))
                   (equal (h-get :valid p) t)
                   (h-assertion-ok st req p (wp-get "assertion" (h-pdata req)))
                   (equal (h-get :key s) (r9-login-key st req now obs))
                   (equal (len (h-get :key s)) 32))))
   :hints (("Goal" :in-theory (e/d (h-assertion r9-provider r9-login-key
                                      r9-consume)
                                    (h-stop h-refuse h-pending h-pdata h-registered
                                     h-active-slot p384-valid-point-p))
            :use ((:instance r9-live (run (h-pending st req)) (p (h-provider req now obs :assertion)))
                  (:instance r9-valid (a (wp-get "assertion" (h-pdata req)))
                             (p (h-provider req now obs :assertion)))
                  (:instance r9-admission
                     (run (h-pending st req)) (key (r9-login-key st req now obs))
                     (ledger nil) (terminal :consumed)
                     (pdata (concatenate 'string "{\"server_epub\":"
                              (h-quoted-b64 (ci-point-bytes :s384
                                (ci-a-public :s384 (h-get :server-scalar
                                  (h-provider req now obs :assertion))))) "}"))))))
   :rule-classes nil))

(local
 (defthm r9-install
   (let ((p (r9-provider req now obs)) (run (h-pending st req))
         (plan (h-installation st req now obs)))
     (implies (and (not (h-login req)) (eq (h-get :op plan) :install))
              (and p (equal (h-get :id run) (h-get :id p))
                   (equal (h-get :valid p) t)
                   (h-validated st req p)
                   (equal (h-get :value (h-get :args plan)) (h-validated st req p)))))
   :hints (("Goal" :in-theory (e/d (r9-provider h-live-ceremony h-record-match h-validated)
                                    (h-pending p384-valid-point-p h-pdata h-registered))
            :use h-installation-preconditions))
   :rule-classes nil))

(defthm r9-checked-factor
  (let* ((st (h-get :before row)) (req (h-get :req row))
         (now (h-get :now row)) (obs (h-get :obs row))
         (plan (h-get :plan row)) (p (r9-provider req now obs))
         (run (h-pending st req)) (session (r9-admitted plan)))
    (implies (r9-completion row)
             (and p (equal (h-get :id run) (h-get :id p))
                  (equal (h-get :valid p) t)
                  (if (h-login req)
                      (and (equal (h-get :key session) (r9-login-key st req now obs))
                           (equal (len (h-get :key session)) 32)
                           (or (h-opaque req)
                               (h-assertion-ok st req p (wp-get "assertion" (h-pdata req)))))
                    (and (h-validated st req p)
                         (equal (h-get :value (h-get :args plan)) (h-validated st req p)))))))
  :hints (("Goal"
           :in-theory (e/d (r9-completion r9-go r9-provider h-decide h-exchange)
                            (h-pending h-pdata h-refuse h-stop))
           :use (r-real-projections r9-entered
                 (:instance r9-ke3 (st (h-get :before row)) (req (h-get :req row))
                            (now (h-get :now row)) (obs (h-get :obs row)))
                 (:instance r9-assertion (st (h-get :before row)) (req (h-get :req row))
                            (now (h-get :now row)) (obs (h-get :obs row)))
                 (:instance r9-install (st (h-get :before row)) (req (h-get :req row))
                            (now (h-get :now row)) (obs (h-get :obs row))))))
  :rule-classes nil)

;; External evidence, deliberately absent from the handler. For this
;; invocation only, the OPAQUE client must have used the S384 CAK for
;; DE-PWD and the provider must implement the specified 3DH/KSF profile.
;; WebAuthn requires the credential ECDSA verification/attestation
;; contract. The handler's :valid flag alone implies none of these.
(defund r9-profile-evidence (row evidence)
  (let ((req (h-get :req row)))
    (and (equal (h-get :wire evidence) (h-get :wire row))
         (equal (h-get :now evidence) (h-get :now row))
         (equal (h-get :provider evidence) (h-get :provider (h-get :obs row)))
         (if (h-opaque req)
             (and (eq (h-get :device evidence) :de-pwd-s384)
                  (eq (h-get :opaque evidence) :opaque-3dh-p384-sha384-argon2id))
           (eq (h-get :webauthn evidence) :validated-es384)))))

(defund r9-factor-map (row cfg)
  (let* ((req (h-get :req row)) (st (h-get :before row))
         (p (r9-provider req (h-get :now row) (h-get :obs row)))
         (run (h-pending st req)))
    (if (h-opaque req)
        (and (equal (g9-selected :cak cfg) :s384)
             (equal (g9-key :cak cfg) (h-get :cak (h-registered st req)))
             (equal (g9-kid :cak cfg) (h-get :cak-id (h-registered st req)))
             (equal (g9-selected :opaque cfg) :s384)
             (equal (g9-key :opaque cfg) (h-get (if (h-login req) :gen :new-gen) run)))
      (and (equal (g9-selected :credential cfg) :s384)
           (equal (g9-key :credential cfg) (h-get :public-key p))
           (equal (g9-kid :credential cfg) (h-get :credential-id p))
           (or (not (h-login req))
               (and (equal (g9-selected :client-ephemeral cfg) :s384)
                    (equal (g9-selected :server-ephemeral cfg) :s384)
                    (equal (g9-key :client-ephemeral cfg)
                           (h-point (wp-get "client_epub" (wp-get "assertion" (h-pdata req)))))
                    (equal (g9-key :server-ephemeral cfg)
                           (ci-a-public :s384 (h-get :server-scalar p)))))))))

;; Local metadata supplies selectors not transmitted on the wire.
(defun r9-factor-item (slot id row key kid op)
  (let ((st (h-get :pre row)))
    (list slot id (h-get :version st) (h-get :ctx st) (h-get :client (h-get :obs row))
          :s384 key kid :ec "P-384" op)))

(defund r9-opaque-items (row id cfg)
  (let* ((req (h-get :req row)) (st (h-get :before row))
         (reg (h-registered st req)) (login (h-login req))
         (gen (h-get (if login :gen :new-gen) (h-pending st req)))
         (kid (g9-kid :opaque cfg))
         (profile (list :opaque-3dh :p384-sha384 :modeoprf "P-384"
                        :compressed :validated :serialized-group
                        '(:hkdf :hmac :sha384)
                        '(:argon2id 19 :zero-salt-16 65536 3 4 48 :empty-secret :empty-ad)
                        (list :lp "R2PS-1.0-opaque" :s384 (h-get :ctx (h-get :pre row))))))
    (list*
     (r9-factor-item '(:device :cak) id row (h-get :cak reg) (h-get :cak-id reg)
                     '(:hash-to-curve "P384_XMD:SHA-384_SSWU_RO_" "R2PS-1.0-DE-PWD-"
                       :padded-x 48 :hkdf :sha384 :zero-salt-hash-width))
     (r9-factor-item (if login '(:opaque-check :opaque) '(:opaque-record :opaque))
                     id row gen kid profile)
     (and login
          (list (r9-factor-item '(:derive :opaque) id row gen kid
                  (list :hkdf :sha384 :opaque-session-input :decoded-finalize-nonce 32
                        :lp "R2PS-1.0-opaque-cek" profile
                        :client-identity :server-identity :session-id)))))))

(defund r9-fido-items (row id cfg)
  (let* ((req (h-get :req row)) (p (r9-provider req (h-get :now row) (h-get :obs row)))
         (login (h-login req))
         (client (h-point (wp-get "client_epub" (wp-get "assertion" (h-pdata req)))))
         (server (ci-a-public :s384 (h-get :server-scalar p)))
         (kid (g9-kid :client-ephemeral cfg)))
    (cons (r9-factor-item (if login '(:assertion :credential) '(:registration :credential))
                          id row (h-get :public-key p) (h-get :credential-id p)
                          '(:webauthn :ecdsa :sha384 :validated))
          (and login
               (list
                (r9-factor-item '(:factor-ka :client-ephemeral) id row client kid
                                (list :ecdh server :point-validated :finite :padded-x 48))
                (r9-factor-item '(:factor-ka :server-ephemeral) id row server
                                (g9-kid :server-ephemeral cfg)
                                (list :ecdh client :point-validated :finite :padded-x 48))
                (r9-factor-item '(:derive :client-ephemeral) id row client kid
                                '(:hkdf :sha384 :ecdh-x 48 :decoded-finalize-nonce 32
                                  "r2ps-2fa_authentication-fido2" :lp-transcript :sha384
                                  :mode :context :client :session :client-point :server-point
                                  :task-presence :assertion-signature)))))))

(defund r9-factor-items (row id cfg evidence)
  (and (r9-profile-evidence row evidence)
       (eq (h-get :valid (r9-provider (h-get :req row) (h-get :now row) (h-get :obs row))) t)
       (if (h-opaque (h-get :req row))
           (r9-opaque-items row id cfg)
         (r9-fido-items row id cfg))))

(local
 (defthm r9-completion-checked
   (implies (r9-completion row)
            (eq (h-get :valid (r9-provider (h-get :req row)
                                           (h-get :now row) (h-get :obs row))) t))
   :hints (("Goal" :use r9-checked-factor))
   :rule-classes nil))

(local
 (defthm r9-projected
   (implies (and (r9-completion row) (r9-bind row cfg)
                 (r9-profile-evidence row evidence) (r9-factor-map row cfg))
            (equal (r9-factor-items row id cfg evidence)
                   (g9-prepare (g9-factor-roles (r9-p row id)) (r9-p row id) cfg)))
   :hints (("Goal" :use r9-completion-checked
            :in-theory (e/d (r9-completion r9-factor-items r9-opaque-items r9-fido-items
                                          r9-factor-map r9-bind r9-path r9-p
                                          g9-expected g9-operation)
                             (h-pending h-registered h-pdata g9-key g9-selected g9-kid))))
   :rule-classes nil))

(defthm r9-complete-receipt
  (let ((tail (r9-factor-items row id cfg evidence)))
    (implies (and (r9-completion row) id (r9-bind row cfg)
                  (r9-factor-map row cfg) (r9-profile-evidence row evidence))
             (nth 6 (r9-receipt row id cfg tail))))
  :hints (("Goal" :use (r9-projected
                         (:instance r9-factor-boundary
                                    (tail (r9-factor-items row id cfg evidence))))
           :in-theory (enable r9-completion)))
  :rule-classes nil)

;; The invocation is independently checked by h-provider. The profile
;; claim above must address this exact invocation, not merely its role.
(local
 (defthm r9-call-bound
   (let ((p (h-provider req now obs tag)))
     (implies p (and (equal p (h-get :provider obs))
                     (equal (h-get :kind p) tag)
                     (equal (h-get :provider-version p) 1)
                     (equal (h-get :wire p) (h-get :wire req))
                     (equal (h-get :now p) now))))
   :hints (("Goal" :in-theory (enable h-provider)))
   :rule-classes nil))

(defthm r9-completion-provenance
  (let* ((req (h-get :req row)) (now (h-get :now row)) (obs (h-get :obs row))
         (p (h-get :provider obs)))
    (implies (r9-completion row)
             (and (equal p (r9-provider req now obs))
                  (equal (h-get :kind p)
                         (if (h-login req) (if (h-opaque req) :ke3 :assertion)
                           (if (h-opaque req) :record :creation)))
                  (equal (h-get :provider-version p) 1)
                  (equal (h-get :wire p) (h-get :wire row))
                  (equal (h-get :now p) now)
                  (equal (h-get :valid p) t))))
  :hints (("Goal"
           :in-theory (e/d (r9-completion r9-provider) (h-login h-opaque))
           :use (r9-checked-factor r9-entered
                 (:instance h-read-projections (st (h-get :pre row)) (wire (h-get :wire row))
                            (obs (h-get :obs row)) (now (h-get :now row)))
                 (:instance r9-call-bound
                            (req (h-get :req row)) (now (h-get :now row)) (obs (h-get :obs row))
                            (tag (if (h-login (h-get :req row))
                                     (if (h-opaque (h-get :req row)) :ke3 :assertion)
                                   (if (h-opaque (h-get :req row)) :record :creation)))))))
  :rule-classes nil)

(defthm r9-profile-required
  (let ((tail (r9-factor-items row id cfg evidence)))
    (implies (and (r9-completion row) id (r9-bind row cfg)
                  (not (r9-profile-evidence row evidence)))
             (and (not tail) (not (nth 6 (r9-receipt row id cfg tail))))))
  :hints (("Goal" :use ((:instance r9-factor-boundary (tail nil)))
           :in-theory (enable r9-completion r9-p r9-path r9-factor-items)))
  :rule-classes nil)
