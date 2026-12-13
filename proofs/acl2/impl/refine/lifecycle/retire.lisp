;; W7.4b. A consumed signing session is removed immediately. An
;; unspent live record whose deadline has arrived is ineligible at
;; selection time. No claim about physical wiping of immutable histories.
(in-package "ACL2")
(include-book "../rows")

;; Transport checks map uniqueness even for a rejected receipt.
(local
 (defthm uret-drop-member
   (implies (alistp rows)
            (iff (member-equal x (strip-cars (h-drop k rows)))
                 (and (not (equal x k)) (member-equal x (strip-cars rows)))))
   :hints (("Goal" :induct (h-drop k rows) :in-theory (enable h-drop)))))

(local
 (defthm uret-drop-keeps-unique
   (implies (and (alistp rows) (no-duplicatesp-equal (strip-cars rows)))
            (no-duplicatesp-equal (strip-cars (h-drop k rows))))
   :hints (("Goal" :induct (h-drop k rows) :in-theory (enable h-drop)))))

(local
 (defthm uret-map-put
   (implies (h-t-map-p st) (h-t-map-p (h-put name value st)))
   :hints (("Goal" :in-theory (enable h-t-map-p h-put h-map)))))

(local
 (defthm uret-map-delete
   (implies (h-t-map-p st) (h-t-map-p (h-delete field key st)))
   :hints (("Goal" :in-theory (enable h-delete)))))

(local
 (defthm uret-map-store
   (implies (h-t-map-p st) (h-t-map-p (h-store field key value st)))
   :hints (("Goal" :in-theory (enable h-store)))))

(local
 (defthm uret-map-stage
   (implies (h-t-map-p st) (h-t-map-p (h-stage st req now)))
   :hints (("Goal" :in-theory (enable h-stage h-expire h-finish h-insert)))))

(local
 (defthm uret-stage-fields
   (and (equal (h-get :ctx (h-stage st req now)) (h-get :ctx st))
        (equal (h-get :regs (h-stage st req now)) (h-get :regs st)))
   :hints (("Goal" :in-theory (enable h-stage h-expire h-finish h-delete)))))

(local
 (defthm uret-sessions-map
   (implies (h-state-p st) (alistp (h-get :sessions st)))
   :hints (("Goal" :in-theory (enable h-state-p)))))

(local
 (defthm uret-commit
   (let ((post (h-commit st req plan)))
     (implies (and (eq (h-get :op plan) :sign) (h-state-p st) (h-t-map-p st))
              (and (h-state-p post) (h-t-map-p post)
                   (equal (h-get :ctx post) (h-get :ctx st))
                   (equal (h-get :regs post) (h-get :regs st))
                   (not (h-row :sessions (h-get :sid req) post)))))
   :hints (("Goal" :in-theory (enable h-commit h-row h-delete)))
   :rule-classes nil))

;; Resolve the selected private operation independently of mechanism.
(local
 (defthm uret-admission
   (not (equal (h-get :op (h-admission st req now obs run key ledger terminal pdata))
            :sign))
   :hints (("Goal" :in-theory (enable h-admission)))))

(local
 (defthm uret-branches
   (and (not (equal (h-get :op (h-start st req now obs)) :sign))
        (not (equal (h-get :op (h-installation st req now obs)) :sign))
        (not (equal (h-get :op (h-assertion st req now obs)) :sign))
        (not (equal (h-get :op (h-ke3 st req now obs)) :sign)))
   :hints (("Goal" :in-theory (enable h-start h-installation h-assertion h-ke3)))))

(local
 (defthm uret-signed-mode
   (implies (eq (h-get :op (h-decide st req now obs nil)) :sign)
            (and (equal (h-get :svc req) "private") (eq (h-get :mode req) :2fa)))
   :hints (("Goal" :in-theory (enable h-decide h-exchange h-sign)))
   :rule-classes nil))

(local
 (defthm uret-entered
   (let* ((st (h-get :pre row)) (req (h-get :req row))
          (wire (h-get :wire row)) (now (h-get :now row)) (obs (h-get :obs row)))
     (implies (and (r-real row) (eq (h-get :op row) :sign))
              (and (h-state-p st) (consp req)
                   (equal req (h-read st wire now obs))
                   (eq (h-get :mode req) :2fa) (equal (h-get :svc req) "private")
                   (equal (h-get :before row) (h-stage st req now))
                   (equal (h-get :op (h-get :plan row)) :sign))))
   :hints (("Goal" :in-theory (enable r-enter)
            :use (r-real-projections
                  (:instance uret-signed-mode (st (h-get :before row))
                             (req (h-get :req row)) (now (h-get :now row))
                             (obs (h-get :obs row))))))
   :rule-classes nil))

(local
 (defthm uret-selected
   (let* ((req (h-read st wire now obs))
          (session (h-row :sessions (h-get :sid req) st)))
     (implies (and (consp req) (eq (h-get :mode req) :2fa))
              (and (h-t-map-p st) (h-t-map-p obs)
                   (equal (h-get :mode obs) :2fa)
                   (equal (h-get :sid req) (h-get :sid obs))
                   (equal (h-get :client req) (h-get :client obs))
                   (not (h-t-selection-error st obs))
                   (not (h-t-outer-error (h-t-profile st obs) wire))
                   (eq (h-get :status session) :live)
                   (natp (h-get :expires session))
                   (natp now) (< now (h-get :expires session)))))
   :hints (("Goal" :use (h-read-checked h-read-projections h-read-live-session)
            :in-theory (e/d (h-t-selection-error) (p384-valid-point-p))))
   :rule-classes nil))

(defund uret-route (row obs)
  (declare (xargs :guard t))
  (let ((old (h-get :obs row)))
    (and (h-t-map-p obs)
         (equal (h-get :client obs) (h-get :client old))
         (equal (h-get :mode obs) (h-get :mode old))
         (equal (h-get :sid obs) (h-get :sid old)))))

(defthm uret-sign-spent
  (let* ((st (h-get :pre row)) (req (h-get :req row))
         (obs (h-get :obs row)) (sid (h-get :sid req))
         (session (h-row :sessions sid st)) (post (h-get :post row)))
    (implies (and (r-real row) (eq (h-get :op row) :sign))
             (and (h-state-p st) (h-state-p post)
                  (h-t-map-p post) (uret-route row obs)
                  (eq (h-get :mode obs) :2fa)
                  (equal (h-get :sid obs) sid)
                  (equal (h-get :client obs) (h-get :client req))
                  (not (h-t-selection-error st obs))
                  (not (h-t-outer-error (h-t-profile st obs) (h-get :wire row)))
                  (equal (h-get :ctx post) (h-get :ctx st))
                  (equal (h-get :regs post) (h-get :regs st))
                  (eq (h-get :status session) :live)
                  (natp (h-get :expires session))
                  (natp (h-get :now row)) (< (h-get :now row) (h-get :expires session))
                  (not (h-row :sessions sid post)))))
  :hints (("Goal" :in-theory (enable uret-route)
           :use (uret-entered r-real-commit
                 (:instance uret-selected (st (h-get :pre row)) (wire (h-get :wire row))
                            (now (h-get :now row)) (obs (h-get :obs row)))
                 (:instance uret-commit (st (h-get :before row))
                            (req (h-get :req row)) (plan (h-get :plan row))))))
  :rule-classes nil)

;; With the same valid selector and an unchanged registration, a
;; missing direct-key entry fails before any inspection of the bytes.
(local
 (defthm uret-missing
   (implies (and (not (h-t-selection-error st old))
                 (eq (h-get :mode old) :2fa)
                 (h-t-map-p post) (h-t-map-p obs)
                 (equal (h-get :ctx post) (h-get :ctx st))
                 (equal (h-get :regs post) (h-get :regs st))
                 (equal (h-get :client obs) (h-get :client old))
                 (equal (h-get :mode obs) (h-get :mode old))
                 (equal (h-get :sid obs) (h-get :sid old))
                 (not (h-row :sessions (h-get :sid obs) post)))
            (equal (h-t-selection-error post obs) :session-binding))
   :hints (("Goal" :in-theory (e/d (h-t-selection-error h-row r2ps-utf8-stringp)
                                   (p384-valid-point-p r2ps-utf8p))))
   :rule-classes nil))

(local
 (defthm uret-early
   (let ((retry (r-step st wire now obs)))
     (implies (and (h-state-p st) (natp now)
                   (not (consp reason)) (equal (h-read st wire now obs) reason))
              (and (equal (h-handle st wire now obs) (list st reason))
                   (equal (h-get :req retry) reason)
                   (equal (h-get :reply retry) reason)
                   (equal (h-get :op retry) :early)
                   (equal (h-get :before retry) st)
                   (equal (h-get :post retry) st))))
   :hints (("Goal" :in-theory (enable h-handle h-handle-as r-step r-enter h-get h-map wp-at)))
   :rule-classes nil))

(defthm uret-sign-missing
  (let* ((post (h-get :post row)) (sid (h-get :sid obs)))
    (implies (and (r-real row) (eq (h-get :op row) :sign) (uret-route row obs))
             (and (not (h-row :sessions sid post))
                  (equal (h-t-selection-error post obs) :session-binding)
                  (equal (h-read post wire later obs) :session-binding))))
  :hints (("Goal" :in-theory (enable uret-route h-read)
           :use (uret-sign-spent
                 (:instance uret-missing (st (h-get :pre row)) (old (h-get :obs row))
                            (post (h-get :post row))))))
  :rule-classes nil)

;; The same request, without an intervening operation. Even if its
;; replay-cache entry has aged out, the deleted session cannot be used.
(defthm uret-sign-retry
  (let* ((post (h-get :post row)) (wire (h-get :wire row))
         (retry (r-step post wire later obs)))
    (implies (and (r-real row) (eq (h-get :op row) :sign)
                  (natp later) (uret-route row obs))
             (and (equal (h-handle post wire later obs) (list post :session-binding))
                  (eq (h-get :req retry) :session-binding)
                  (eq (h-get :reply retry) :session-binding)
                  (eq (h-get :op retry) :early)
                  (equal (h-get :before retry) post)
                  (equal (h-get :post retry) post))))
  :hints (("Goal" :use (uret-sign-spent
                         (:instance uret-sign-missing (wire (h-get :wire row)))
                         (:instance uret-early (st (h-get :post row))
                                    (wire (h-get :wire row)) (now later)
                                    (reason :session-binding)))))
  :rule-classes nil)

;; A matching, unspent entry is still physically present at or past
;; expiry. B2b rejects this route before S1 or any authorized service.
(defthm uret-unspent-expired
  (let* ((sid (h-get :sid obs)) (session (h-row :sessions sid st))
         (end (h-get :expires session)) (retry (r-step st wire now obs)))
    (implies (and (h-state-p st) (eq (h-get :mode obs) :2fa)
                  (eq (h-get :status session) :live)
                  (not (h-t-selection-error st obs))
                  (not (h-t-outer-error (h-t-profile st obs) wire))
                  (natp end) (natp now) (<= end now))
             (and (not (h-t-live st obs now))
                  (equal (h-read st wire now obs) :authority)
                  (equal (h-handle st wire now obs) (list st :authority))
                  (eq (h-get :req retry) :authority)
                  (eq (h-get :reply retry) :authority)
                  (eq (h-get :op retry) :early)
                  (equal (h-get :before retry) st)
                  (equal (h-get :post retry) st)
                  (equal (h-row :sessions sid (h-get :post retry)) session))))
  :hints (("Goal" :use (:instance uret-early (reason :authority))
           :in-theory (enable h-read h-t-live)))
  :rule-classes nil)

;; Alternative continuation from the original pre-state. All route
;; and header conditions follow from the original successful opening.
(defthm uret-sign-expired
  (let* ((st (h-get :pre row)) (wire (h-get :wire row)) (obs (h-get :obs row))
         (sid (h-get :sid (h-get :req row))) (session (h-row :sessions sid st))
         (retry (r-step st wire later obs)))
    (implies (and (r-real row) (eq (h-get :op row) :sign)
                  (natp later) (<= (h-get :expires session) later))
             (and (eq (h-get :status session) :live)
                  (not (h-t-live st obs later))
                  (equal (h-handle st wire later obs) (list st :authority))
                  (eq (h-get :req retry) :authority)
                  (eq (h-get :reply retry) :authority)
                  (eq (h-get :op retry) :early)
                  (equal (h-get :before retry) st)
                  (equal (h-get :post retry) st)
                  (equal (h-row :sessions sid (h-get :post retry)) session))))
  :hints (("Goal" :use (uret-sign-spent
                         (:instance uret-unspent-expired (st (h-get :pre row))
                                    (wire (h-get :wire row))
                                    (obs (h-get :obs row)) (now later)))))
  :rule-classes nil)

;; h-expire settles a pending run. It may delete a session but never
;; admits one. h-stage also performs replay insertion. Neither operation
;; can restore a spent key, even if a different task reaches its deadline.
(local
 (defthm uret-expiry-args
   (not (h-get :session (list (cons :ledger val) (cons :terminal term))))
   :hints (("Goal" :in-theory (enable h-get h-map)))))

(local
 (defthm uret-finish-empty
   (implies (and (h-state-p st) (not (h-get :session args))
                 (not (h-row :sessions sid st)))
            (not (h-row :sessions sid (h-finish st req args))))
   :hints (("Goal" :in-theory (enable h-finish h-row h-delete)))))

(defthm uret-expire-absent
  (implies (and (h-state-p st) (not (h-row :sessions sid st)))
           (not (h-row :sessions sid (h-expire st req now))))
  :hints (("Goal" :in-theory (enable h-expire)))
  :rule-classes nil)

(local
 (defthm uret-insert-sessions
   (equal (h-row :sessions sid (h-insert st req now)) (h-row :sessions sid st))
   :hints (("Goal" :in-theory (enable h-row h-insert)))))

(defthm uret-stage-absent
  (implies (and (h-state-p st) (not (h-row :sessions sid st)))
           (not (h-row :sessions sid (h-stage st req now))))
  :hints (("Goal" :in-theory (enable h-stage)
           :use (:instance uret-expire-absent (st (h-insert st req now)))))
  :rule-classes nil)

(defthm uret-sign-after-expiry
  (let* ((sid (h-get :sid (h-get :req row)))
         (end (h-get :expires (h-row :sessions sid (h-get :pre row))))
         (post (h-get :post row)))
    (implies (and (r-real row) (eq (h-get :op row) :sign)
                  (natp later) (<= end later))
             (and (< (h-get :now row) later)
                  (not (h-row :sessions sid post))
                  (not (h-row :sessions sid (h-expire post req later)))
                  (not (h-row :sessions sid (h-stage post req later))))))
  :hints (("Goal" :use (uret-sign-spent
                         (:instance uret-expire-absent (st (h-get :post row)) (now later)
                                    (sid (h-get :sid (h-get :req row))))
                         (:instance uret-stage-absent (st (h-get :post row)) (now later)
                                    (sid (h-get :sid (h-get :req row)))))))
  :rule-classes nil)
