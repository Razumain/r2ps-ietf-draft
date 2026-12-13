; W7.3. Single trusted context, S384 agreement and ES384 signing.
; Input selectors cannot supply any key. Replay, active registration,
; continued authority, service selection and schema checks follow B5.
(in-package "ACL2")
(include-book "base")
(include-book "../crypto/route")
(include-book "std/strings/decimal" :dir :system)

(defund h-t-map-p (xs)
  (declare (xargs :guard t))
  (and (alistp xs) (no-duplicatesp-equal (strip-cars xs))))

; The mode and session select a candidate. This is not authorization.
(defund h-t-selection-error (st obs)
  (declare (xargs :guard t))
  (let* ((client (h-get :client obs)) (mode (h-get :mode obs))
         (sid (h-get :sid obs)) (reg (h-row :regs client st))
         (session (h-row :sessions sid st)))
    (cond
     ((not (and (h-t-map-p st) (h-t-map-p obs)
                (h-t-map-p (h-get :regs st)) (h-t-map-p reg)
                (r2ps-utf8-stringp client) (r2ps-utf8-stringp (h-get :ctx st))
                (r2ps-utf8-stringp (h-get :csk-id reg))
                (p384-valid-point-p (h-get :csk reg))))
      :configuration)
     ((equal mode :1fa)
      (and (or sid (not (r2ps-utf8-stringp (h-get :sek-id st)))) :configuration))
     ((equal mode :2fa)
      (and (not (and (r2ps-utf8-stringp sid)
                     (h-t-map-p (h-get :sessions st)) (h-t-map-p session)
                     (equal client (h-get :client session))
                     (equal (h-get :csk-id session) (h-get :csk-id reg))))
           :session-binding))
     (t :configuration))))

; B2b. Screen the state-bound direct-key candidate before decryption.
; S2 rechecks authority against the authenticated request and current
; state. Neither the request iat nor data can extend this key lifetime.
(defund h-t-live (st obs now)
  (declare (xargs :guard t))
  (or (not (equal (h-get :mode obs) :2fa))
      (let* ((client (h-get :client obs))
             (session (h-row :sessions (h-get :sid obs) st))
             (end (h-get :expires session)))
        (and (eq (h-get :status session) :live)
             (equal (h-get :ctx session) (h-get :ctx st))
             (natp (h-get :version st))
             (equal (h-get :version session) (h-get :version st))
             (equal (h-get :binding session) (h-row :regs client st))
             (natp now) (natp end) (< now end)))))

; wp-config-p would presuppose the service. Only the direction, header
; profile and resolved role bindings are available before decryption.
(defund h-t-profile (st obs)
  (declare (xargs :guard t))
  (let ((mode (h-get :mode obs)) (client (h-get :client obs)))
    (wp-config :request mode nil nil nil client (h-get :ctx st)
               (if (equal mode :1fa) (h-get :sek-id st) (h-get :sid obs))
               "P-384" (h-get :csk-id (h-row :regs client st))
               "ES384" nil nil nil nil)))

(defund h-t-outer-error (cfg wire)
  (declare (xargs :guard t))
  (wp-outer-error wire :request (wp-mode cfg) "P-384" (wp-recipient cfg)
                  (wp-client cfg) (wp-ctx cfg)))

(defund h-t-session-key (st sid)
  (declare (xargs :guard t))
  (let ((key (h-get :key (h-row :sessions sid st))))
    (and (unsigned-byte-listp 8 key) (equal (len key) 32) key)))

(defund h-t-open-key (st obs wire)
  (declare (xargs :guard t))
  (case (h-get :mode obs)
    (:1fa (ci-a-cek :s384 :request (h-get :sek st)
                    (ci-ephemeral (h-t-profile st obs) wire)
                    (ci-bytes (h-get :client obs)) (ci-bytes (h-get :ctx st))))
    (:2fa (h-t-session-key st (h-get :sid obs)))
    (otherwise nil)))

(defund h-t-label (name data)
  (declare (xargs :guard t))
  (let ((x (wp-get name data))) (and (stringp x) x)))

(defund h-t-request (wire inner obs)
  (declare (xargs :guard t))
  (let* ((x (wp-payload inner)) (data (wp-get "data" x)))
    (list (cons :wire wire) (cons :inner inner)
          (cons :client (h-get :client obs)) (cons :mode (h-get :mode obs))
          (cons :sid (h-get :sid obs)) (cons :nonce (wp-get "nonce" x))
          (cons :iat (wp-get "iat" x)) (cons :svc (wp-get "type" x))
          (cons :mech (h-t-label "protocol" data))
          (cons :phase (h-t-label "state" data)) (cons :data data))))

; B5 validates the type as a string but does not choose a service. The
; complete decoded data includes every original protocol-specific field.
(defund h-t-body-error (wire inner)
  (declare (xargs :guard t))
  (let ((x (wp-payload inner)))
    (or (wp-common-error wire :request (wp-get "type" x) nil x)
        (and (not (equal (wp-get "jwe_hash" x) (ci-bind-exec wire)))
             :header-digest))))

(defund h-read (st wire now obs)
  (declare (xargs :guard t))
  (let* ((cfg (h-t-profile st obs))
         (early (or (h-t-selection-error st obs) (h-t-outer-error cfg wire)
                    (and (not (h-t-live st obs now)) :authority)))
         (key (and (not early) (h-t-open-key st obs wire)))
         (inner (and key (ci-decrypt-exec key wire)))
         (csk (h-get :csk (h-row :regs (h-get :client obs) st))))
    (cond (early early)
          ((not key) :key)
          ((not (stringp inner)) :opening)
          ((wp-signature-error cfg inner))
          ((not (ci-verify-inner cfg :csk csk inner)) :signature)
          ((h-t-body-error wire inner))
          (t (h-t-request wire inner obs)))))

; T. Use the pre-transition key snapshot, including the old session key
; for an authorized concluding response. The caller owns IV and scalar
; freshness, key-use budgets, permitted output and subsequent erasure.
(defund h-t-agreement-header (kid point u v)
  (declare (xargs :guard t))
  (and (r2ps-utf8-stringp kid) (stringp u) (stringp v)
       (p384-valid-point-p point)
       (consp point) (natp (car point)) (natp (cdr point))
       (let ((x (ci-text (unpackbv 48 8 (car point))))
             (y (ci-text (unpackbv 48 8 (cdr point)))))
         (and (stringp x) (stringp y)
              (concatenate 'string
               "{\"typ\":\"r2ps-1fa\",\"cty\":\"jose\",\"alg\":\"ECDH-ES\","
               "\"enc\":\"A256GCM\",\"kid\":" (h-quote kid)
               ",\"apu\":" (h-quote (r2ps-base64url-encode u))
               ",\"apv\":" (h-quote (r2ps-base64url-encode v))
               ",\"epk\":{\"kty\":\"EC\",\"crv\":\"P-384\",\"x\":"
               (h-quote (r2ps-base64url-encode x))
               ",\"y\":" (h-quote (r2ps-base64url-encode y)) "}}")))))

(defund h-t-direct-header (sid)
  (declare (xargs :guard t))
  (and (r2ps-utf8-stringp sid)
       (concatenate 'string
         "{\"typ\":\"r2ps-2fa\",\"alg\":\"dir\",\"enc\":\"A256GCM\","
         "\"cty\":\"jose\",\"kid\":" (h-quote sid) "}")))

(defund h-t-response-header (st req obs)
  (declare (xargs :guard t))
  (let ((client (h-get :client req)))
    (case (h-get :mode req)
      (:1fa (h-t-agreement-header (h-get :cak-id (h-row :regs client st))
                                  (ci-a-public :s384 (h-get :ephemeral obs))
                                  (h-get :ctx st) client))
      (:2fa (h-t-direct-header (h-get :sid req)))
      (otherwise nil))))

(defund h-t-response-key (st req obs)
  (declare (xargs :guard t))
  (let ((client (h-get :client req)))
    (case (h-get :mode req)
      (:1fa (ci-a-cek :s384 :response (h-get :ephemeral obs)
                      (h-get :cak (h-row :regs client st))
                      (ci-bytes client) (ci-bytes (h-get :ctx st))))
      (:2fa (h-t-session-key st (h-get :sid req)))
      (otherwise nil))))

(defund h-t-response-payload (header nonce now data-text)
  (declare (xargs :guard t))
  (and (stringp header) (wp-nonce nonce) (integerp now)
       (stringp data-text) (wp-object (r2ps-read-json data-text))
       (let ((digest (ci-bind-exec (wp-print (list header "" "" "" "")))))
         (and (stringp digest)
              (concatenate 'string
               "{\"ver\":\"1.0\",\"iat\":" (str::int-to-dec-string now)
               ",\"nonce\":" (h-quote nonce)
               ",\"jwe_hash\":" (h-quote digest)
               ",\"data\":" data-text "}")))))

(defund h-t-response-inner (st header nonce now data-text)
  (declare (xargs :guard t))
  (let ((kid (h-get :ssk-id st)))
    (and (r2ps-utf8-stringp kid)
         (ci-jws-exec :ssk "ES384" (h-get :ssk st)
                      (concatenate 'string
                        "{\"typ\":\"r2ps-response+jws\",\"alg\":\"ES384\",\"kid\":"
                        (h-quote kid) "}")
                      (h-t-response-payload header nonce now data-text)))))

; Check the serialized outer header and digest on the actual resulting
; wire, including direction and nonce echo. No request type in a reply.
(defund h-t-transmitted-p (st req wire inner now data-text)
  (declare (xargs :guard t))
  (let* ((client (h-get :client req)) (mode (h-get :mode req))
         (kid (if (equal mode :1fa) (h-get :cak-id (h-row :regs client st))
                (h-get :sid req)))
         (x (wp-payload inner)))
    (and (stringp wire) (stringp inner)
         (not (wp-outer-error wire :response mode "P-384" kid client (h-get :ctx st)))
         (not (wp-inner-error inner :response "ES384" (h-get :ssk-id st)))
         (not (wp-common-error wire :response nil (h-get :nonce req) x))
         (equal (wp-get "iat" x) now)
         (equal (wp-get "data" x) (r2ps-read-json data-text)))))

(defund h-send (st req now obs data-text)
  (declare (xargs :guard t))
  (and (not (h-t-selection-error st req)) (h-t-map-p obs) (h-t-live st req now)
       (let* ((header (h-t-response-header st req obs))
              (key (and header (h-t-response-key st req obs)))
              (inner (and key (h-t-response-inner st header (h-get :nonce req)
                                                   now data-text)))
              (wire (and inner (ci-wrap-exec key (h-get :iv obs) header inner))))
         (and wire (h-t-transmitted-p st req wire inner now data-text) wire))))

; Totality and the successful B0-B5 observations. A parsed request is
; still subject to the receiver's replay, authorization and service rules.
(local
 (defthm h-t-selection-reason
   (let ((e (h-t-selection-error st obs))) (implies e (keywordp e)))
   :hints (("Goal" :in-theory (e/d (h-t-selection-error)
                                    (keywordp p384-valid-point-p))))))

(local
 (defthm h-t-outer-reason
   (let ((e (h-t-outer-error cfg wire))) (implies e (keywordp e)))
   :hints (("Goal" :in-theory
            (e/d (h-t-outer-error wp-outer-error wp-h-agreement-error
                  wp-h-direct-error wp-h-epk-error) (keywordp))))))

(local
 (defthm h-t-inner-reason
   (let ((e (wp-signature-error cfg inner))) (implies e (keywordp e)))
   :hints (("Goal" :in-theory (e/d (wp-signature-error wp-inner-error) (keywordp))))))

(local
 (defthm h-t-body-reason
   (let ((e (h-t-body-error wire inner))) (implies e (keywordp e)))
   :hints (("Goal" :in-theory (e/d (h-t-body-error wp-common-error)
                                    (keywordp r2ps-check-jwe-hash))))))

(local
 (defthm h-t-errors-atomic
   (and (not (consp (h-t-selection-error st obs)))
        (not (consp (h-t-outer-error cfg wire)))
        (not (consp (wp-signature-error cfg inner)))
        (not (consp (h-t-body-error wire inner))))
   :hints (("Goal" :use (h-t-selection-reason h-t-outer-reason
                         h-t-inner-reason h-t-body-reason)))))

(defthm h-read-type
  (let ((out (h-read st wire now obs)))
    (if (consp out) (alistp out) (keywordp out)))
  :hints (("Goal" :in-theory (e/d (h-read h-t-request) (keywordp))))
  :rule-classes nil)

(defthm h-read-checked
  (let* ((out (h-read st wire now obs))
         (cfg (h-t-profile st obs))
         (pk (h-get :csk (h-row :regs (h-get :client obs) st)))
         (key (h-t-open-key st obs wire))
         (inner (ci-decrypt-exec key wire)) (x (wp-payload inner)))
    (implies (consp out)
             (and (not (h-t-selection-error st obs))
                  (not (h-t-outer-error cfg wire)) (h-t-live st obs now)
                  key (stringp inner)
                  (not (wp-signature-error cfg inner))
                  (ci-verify-inner cfg :csk pk inner)
                  (not (wp-common-error wire :request (wp-get "type" x) nil x))
                  (equal (wp-get "jwe_hash" x) (ci-bind-exec wire))
                  (equal out (h-t-request wire inner obs)))))
  :hints (("Goal" :in-theory (enable h-read h-t-body-error)))
  :rule-classes nil)

(defthm h-read-live-session
  (let* ((out (h-read st wire now obs))
         (session (h-row :sessions (h-get :sid obs) st)))
    (implies (and (consp out) (equal (h-get :mode obs) :2fa))
             (and (eq (h-get :status session) :live)
                  (equal (h-get :binding session) (h-row :regs (h-get :client obs) st))
                  (equal (h-get :ctx session) (h-get :ctx st))
                  (equal (h-get :version session) (h-get :version st))
                  (natp now) (natp (h-get :expires session))
                  (< now (h-get :expires session)))))
  :hints (("Goal" :use h-read-checked :in-theory (enable h-t-live)))
  :rule-classes nil)

(defthm h-read-candidate
  (let* ((out (h-read st wire now obs))
         (client (h-get :client obs)) (sid (h-get :sid obs))
         (reg (h-row :regs client st)) (session (h-row :sessions sid st)))
    (implies (consp out)
             (and (h-t-map-p (h-get :regs st)) (p384-valid-point-p (h-get :csk reg))
                  (r2ps-utf8-stringp client)
                  (or (and (equal (h-get :mode obs) :1fa) (not sid))
                      (and (equal (h-get :mode obs) :2fa) (r2ps-utf8-stringp sid)
                           (h-t-map-p (h-get :sessions st))
                           (equal client (h-get :client session))
                           (equal (h-get :csk-id session) (h-get :csk-id reg)))))))
  :hints (("Goal" :use h-read-checked
           :in-theory (e/d (h-t-selection-error) (p384-valid-point-p))))
  :rule-classes nil)

(local
 (defthm h-t-request-projections
   (let* ((req (h-t-request wire inner obs))
          (x (wp-payload inner)) (data (wp-get "data" x)))
     (and (equal (h-get :wire req) wire)
          (equal (h-get :inner req) inner)
          (equal (h-get :client req) (h-get :client obs))
          (equal (h-get :mode req) (h-get :mode obs))
          (equal (h-get :sid req) (h-get :sid obs))
          (equal (h-get :nonce req) (wp-get "nonce" x))
          (equal (h-get :iat req) (wp-get "iat" x))
          (equal (h-get :svc req) (wp-get "type" x))
          (equal (h-get :mech req) (h-t-label "protocol" data))
          (equal (h-get :phase req) (h-t-label "state" data))
          (equal (h-get :data req) data)))
   :hints (("Goal" :in-theory (enable h-get h-map h-t-request)))))

(defthm h-read-projections
  (let* ((req (h-read st wire now obs))
         (inner (ci-decrypt-exec (h-t-open-key st obs wire) wire))
         (x (wp-payload inner)) (data (wp-get "data" x)))
    (implies (consp req)
             (and (equal (h-get :wire req) wire) (stringp wire)
                  (equal (h-get :inner req) inner) (stringp inner)
                  (equal (h-get :client req) (h-get :client obs))
                  (equal (h-get :mode req) (h-get :mode obs))
                  (equal (h-get :sid req) (h-get :sid obs))
                  (equal (h-get :nonce req) (wp-get "nonce" x))
                  (wp-nonce (h-get :nonce req))
                  (equal (h-get :iat req) (wp-get "iat" x))
                  (integerp (h-get :iat req))
                  (equal (h-get :svc req) (wp-get "type" x))
                  (stringp (h-get :svc req))
                  (equal (h-get :mech req) (h-t-label "protocol" data))
                  (equal (h-get :phase req) (h-t-label "state" data))
                  (equal (h-get :data req) data) (wp-object data))))
  :hints (("Goal" :use (h-read-checked
                        (:instance wp-common-binds-header-in-both-directions
                                   (outer wire) (dir :request) (echo nil)
                                   (svc (wp-get "type" (wp-payload
                                         (ci-decrypt-exec (h-t-open-key st obs wire) wire))))
                                   (x (wp-payload (ci-decrypt-exec
                                                   (h-t-open-key st obs wire) wire)))))))
  :rule-classes nil)

(defthm h-send-checked
  (let* ((wire (h-send st req now obs data-text))
         (header (h-t-response-header st req obs))
         (key (h-t-response-key st req obs))
         (inner (h-t-response-inner st header (h-get :nonce req) now data-text)))
    (implies wire
             (and (not (h-t-selection-error st req)) (h-t-map-p obs) (h-t-live st req now)
                  header key inner
                  (equal wire (ci-wrap-exec key (h-get :iv obs) header inner))
                  (h-t-transmitted-p st req wire inner now data-text))))
  :hints (("Goal" :in-theory (enable h-send)))
  :rule-classes nil)

(defthm h-send-type
  (let ((wire (h-send st req now obs data-text))) (or (stringp wire) (not wire)))
  :hints (("Goal" :use h-send-checked :in-theory (enable h-t-transmitted-p)))
  :rule-classes :type-prescription)

(defthm h-send-projections
  (let* ((wire (h-send st req now obs data-text))
         (header (h-t-response-header st req obs))
         (inner (h-t-response-inner st header (h-get :nonce req) now data-text))
         (x (wp-payload inner))
         (client (h-get :client req)) (mode (h-get :mode req))
         (kid (if (equal mode :1fa) (h-get :cak-id (h-row :regs client st))
                (h-get :sid req))))
    (implies wire
             (and (stringp wire) (stringp inner)
                  (not (wp-outer-error wire :response mode "P-384" kid client (h-get :ctx st)))
                  (not (wp-inner-error inner :response "ES384" (h-get :ssk-id st)))
                  (not (wp-common-error wire :response nil (h-get :nonce req) x))
                  (equal (wp-get "nonce" x) (h-get :nonce req))
                  (equal (wp-get "iat" x) now)
                  (equal (wp-get "data" x) (r2ps-read-json data-text))
                  (equal (wp-get "jwe_hash" x) (r2ps-jwe-hash wire))
                  (not (wp-get "type" x)))))
  :hints (("Goal" :use (h-send-checked
                        (:instance wp-common-binds-header-in-both-directions
                                   (outer (h-send st req now obs data-text))
                                   (dir :response) (svc nil) (echo (h-get :nonce req))
                                   (x (wp-payload
                                       (h-t-response-inner st
                                        (h-t-response-header st req obs)
                                        (h-get :nonce req) now data-text)))))
           :in-theory (enable h-t-transmitted-p)))
  :rule-classes nil)
