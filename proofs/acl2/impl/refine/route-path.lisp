;; W7.4. Project only real handler plans with a governed operation.
;; :finish can settle an unsuccessful factor. This is not a claim of
;; session admission or successful factor authentication.
(in-package "ACL2")
(include-book "core")
(include-book "route-wire")
(include-book "../../spike/mode")

(defund r9-go (row)
  (and (r-real row) (not (member-eq (h-get :op row) '(:early :deny)))))

(local
 (defthm r9-decision
   (implies (not (eq (h-get :op (h-decide st req now obs nil)) :deny))
            (and (not (h-authority-error st req now nil))
                 (h-allowed st req obs)))
   :hints (("Goal" :in-theory (enable h-decide)))))

(local
 (defthm r9-computed
   (let ((row (r-step st wire now obs)))
     (implies (not (member-eq (h-get :op row) '(:early :deny)))
              (and (equal (h-get :req row) (h-read st wire now obs))
                   (consp (h-get :req row))
                   (not (h-replay-error st (h-get :req row) now))
                   (not (h-authority-error (h-get :before row) (h-get :req row) now nil))
                   (h-allowed (h-get :before row) (h-get :req row) obs))))
   :hints (("Goal" :in-theory (enable r-step r-enter h-get h-map)
            :use ((:instance r9-decision
                             (st (h-stage st (h-read st wire now obs) now))
                             (req (h-read st wire now obs))))))
   :rule-classes nil))

(defthm r9-entered
  (let ((st (h-get :pre row)) (req (h-get :req row))
        (obs (h-get :obs row)) (now (h-get :now row)))
    (implies (r9-go row)
             (and (equal req (h-read st (h-get :wire row) now obs))
                  (consp req)
                  (not (h-replay-error st req now))
                  (not (h-authority-error (h-get :before row) req now nil))
                  (h-allowed (h-get :before row) req obs))))
  :hints (("Goal" :in-theory (enable r9-go r-real)
           :use ((:instance r9-computed (st (h-get :pre row)) (wire (h-get :wire row))
                            (obs (h-get :obs row)) (now (h-get :now row))))))
  :rule-classes nil)

(defund r9-path (id revision req)
  (let ((svc (h-get :svc req)) (mech (h-get :mech req)) (phase (h-get :phase req)))
    (list id revision (h-get :mode req) :request
          (cond ((equal svc "private") :sign) ((equal svc "create_session") :create)
                ((equal svc "2fa_update") :update) ((equal svc "2fa_registration") :register))
          (cond ((equal mech "opaque") :opaque) ((equal mech "fido2") :fido2)
                ((not mech) :none))
          (cond ((equal phase "finalize") :complete)
                ((or (equal phase "evaluate") (equal phase "challenge")) :start)
                ((not phase) :none)))))

(defund r9-p (row id)
  (r9-path id (h-get :version (h-get :pre row)) (h-get :req row)))

(local
 (defthm r9-allowed-path
   (implies (not (h-authority-error st req now nil))
            (and (wp-route-p :request (h-get :mode req) (h-get :svc req)
                             (h-get :mech req) (h-get :phase req))
                 (implies (eq (h-get :mode req) :2fa) (h-session-ok st req now))))
   :hints (("Goal" :in-theory (e/d (h-authority-error wp-service-error)
                                    (h-pending h-registered h-opaque h-active-slot
                                     h-final h-login wp-registration-error
                                     r2ps-json-valuep))))
   :rule-classes nil))

(local
 (defthm r9-typed-route
   (implies (and (g9-map-ok cfg) id
                 (wp-route-p :request (h-get :mode req) (h-get :svc req)
                             (h-get :mech req) (h-get :phase req)))
            (g9-route (r9-path id (caddr cfg) req) cfg))
   :hints (("Goal" :in-theory (enable wp-route-p r9-path g9-route)))
   :rule-classes nil))

(defthm r9-routed
  (implies (and (r9-go row) (g9-map-ok cfg) id
                (equal (caddr cfg) (h-get :version (h-get :pre row))))
           (g9-route (r9-p row id) cfg))
  :hints (("Goal" :in-theory (enable r9-p)
           :use (r9-entered
                 (:instance r9-allowed-path (st (h-get :before row))
                            (req (h-get :req row)) (now (h-get :now row)))
                 (:instance r9-typed-route (req (h-get :req row))))))
  :rule-classes nil)

;; Original input and original opened compact JWS, with no serialization.
(defund r9-inner-bytes (row)
  (h-get :inner (h-get :req row)))

(defund r9-csk (st obs)
  (h-get :csk (h-row :regs (h-get :client obs) st)))

(defund r9-csk-id (st obs)
  (h-get :csk-id (h-row :regs (h-get :client obs) st)))

(defund r9-verified (row)
  (let* ((st (h-get :pre row)) (obs (h-get :obs row))
         (wire (h-get :wire row)) (inner (r9-inner-bytes row))
         (key (h-t-open-key st obs wire)))
    (and key (stringp inner) (equal (ci-decrypt-exec key wire) inner)
         (ci-verify-inner (h-t-profile st obs) :csk (r9-csk st obs) inner)
         (equal (wp-get "jwe_hash" (wp-payload inner)) (ci-bind-exec wire)))))

(defthm r9-opened
  (let* ((st (h-get :pre row)) (obs (h-get :obs row))
         (wire (h-get :wire row)) (req (h-get :req row))
         (mode (h-get :mode obs)) (kid (if (eq mode :1fa) (h-get :sek-id st)
                                        (h-get :sid obs))))
    (implies (r9-go row)
             (and (r9-verified row) (h-t-map-p (h-get :regs st))
                  (equal (h-get :mode req) mode)
                  (equal (h-get :client req) (h-get :client obs))
                  (equal (h-get :sid req) (h-get :sid obs))
                  (equal (h-get :svc req) (wp-get "type" (wp-payload (r9-inner-bytes row))))
                  (or (eq mode :1fa) (eq mode :2fa))
                  (not (wp-outer-error wire :request mode "P-384" kid
                                       (h-get :client obs) (h-get :ctx st)))
                  (not (wp-inner-error (r9-inner-bytes row) :request "ES384"
                                       (r9-csk-id st obs))))))
  :hints (("Goal"
           :in-theory (e/d (r9-verified r9-inner-bytes r9-csk r9-csk-id
                             h-t-profile h-t-outer-error wp-signature-error wp-at)
                            (r2ps-compact-parse))
           :use (r9-entered
                 (:instance h-read-checked (st (h-get :pre row)) (obs (h-get :obs row))
                            (wire (h-get :wire row)) (now (h-get :now row)))
                 (:instance h-read-projections (st (h-get :pre row)) (obs (h-get :obs row))
                            (wire (h-get :wire row)) (now (h-get :now row)))
                 (:instance h-read-candidate (st (h-get :pre row)) (obs (h-get :obs row))
                            (wire (h-get :wire row)) (now (h-get :now row))))))
  :rule-classes nil)

;; The spike's fixed map has just these two entries. Use its unique
;; routing flag for the single, fixed service and registration lookup.
(defund r9-service (req)
  (cond ((equal (h-get :svc req) "create_session") :create-session)
        ((equal (h-get :svc req) "private") :sign)))

(defund r9-sp (row)
  (let ((req (h-get :req row)))
    (sp-dispatch (h-get :mode req) (r9-service req)
                 (h-t-map-p (h-get :regs (h-get :pre row)))
                 (r9-verified row)
                 (h-session-ok (h-get :before row) req (h-get :now row)))))

(local
 (defthm r9-sp-exists
   (implies (and (r9-go row) (r9-service (h-get :req row))) (r9-sp row))
   :hints (("Goal" :use (r9-entered r9-opened)
            :in-theory (e/d (r9-sp r9-service h-authority-error)
                             (h-pending h-registered h-opaque h-active-slot
                              h-final h-login))))))

(defthm r9-g2
  (let* ((req (h-get :req row)) (mode (h-get :mode req)) (svc (r9-service req)))
    (implies (and (r9-go row) svc)
             (and (r9-sp row) (equal (r9-sp row) (sp-handler svc))
                  (equal mode (sp-required svc))
                  (implies (eq svc :sign)
                           (and (eq mode :2fa)
                                (h-session-ok (h-get :before row) req (h-get :now row))))
                  (r9-verified row))))
  :hints (("Goal"
           :in-theory (e/d (r9-sp) (sp-dispatch sp-handler sp-required))
           :use (r9-sp-exists
                 (:instance sp-g2-slice
                            (service (r9-service (h-get :req row)))
                            (mode (h-get :mode (h-get :req row)))
                            (unique (h-t-map-p (h-get :regs (h-get :pre row))))
                            (verified (r9-verified row))
                            (live (h-session-ok (h-get :before row) (h-get :req row)
                                                (h-get :now row)))))))
  :rule-classes nil)
