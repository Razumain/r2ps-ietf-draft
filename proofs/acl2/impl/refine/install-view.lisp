; W7.4. Project checked installation inputs to the one-slot G7 model.
; Authenticated state already names the active registration, configuration
; and pending run. The principal reference is address-only. Establishing
; that this enrollment belongs to a physical person is outside this map.
(in-package "ACL2")
(include-book "install")
(include-book "../handlers/atomic")
(include-book "rows")

(defund r7-target (st req)
  (declare (xargs :guard t))
  (let ((client (h-get :client req)))
    (list (list (h-get :ctx st) client (h-registered st req) (list :address client))
          (if (h-opaque req) :opaque :fido2))))

(defund r7-branch (st req)
  (declare (xargs :guard t))
  (if (h-update req) :update
    (case (h-operation st req) (:enroll :enrol) (:recover :recover) (otherwise nil))))

(defund r7-old (st req g)
  (let ((slot (h-active-slot st req)))
    (and slot (r7-record (r7-target st req) g (h-get :gen slot) (h-get :record slot)))))

(defund r7-serial (req)
  (declare (xargs :guard t))
  (if (h-update req) (h-get :sid req) (wp-get "authorization" (h-get :data req))))

(defund r7-expiry (st req)
  (declare (xargs :guard t))
  (if (h-update req)
      (h-get :expires (h-row :sessions (h-get :sid req) st))
    (wp-at 5 (h-row :grants (r7-serial req) st))))

(defund r7-used (st req)
  (declare (xargs :guard t))
  (and (not (h-update req)) (h-row :spent (r7-serial req) st)))

(defund r7-checked (st req now obs)
  (declare (xargs :guard t))
  (h-validated st req (h-provider req now obs (if (h-opaque req) :record :creation))))

; Prior representation invariant. The single relevant pending entry is
; a saved first round, indexed by a nonempty id. Installation ordinals
; start at one. Room for a pending update ends by the session deadline.
; All checks of the grant, live session, provider and new generation
; below are consequences of the decision, not part of this invariant.
(defund r7-represented (st req g)
  (declare (xargs :guard t))
  (let* ((slot (h-active-slot st req))
         (run (h-pending st req)) (end (h-get :expires run))
         (expiry (r7-expiry st req)))
    (and (h-get :ctx st) (h-get :client req) (h-registered st req)
         (member-equal (h-get :mech req) '("opaque" "fido2"))
         (h-get :id run)
         (if slot (and (posp g) (h-generation (h-get :gen slot)) (h-get :record slot))
           (equal g 0))
         (or (not (h-update req))
             (and (h-get :sid req) (natp end) (natp expiry) (<= end expiry)
                  (not (and (h-opaque req)
                            (h-locked (h-ledger st req) (h-get :params st)))))))))

(local
 (defthm r7-slot
   (implies (r7-represented st req g)
            (g7-slotp (r7-target st req)))
   :hints (("Goal" :in-theory (enable r7-target r7-represented)))))

(local
 (defthm r7-grant
   (implies (and (not (h-update req)) (h-live-grant st req now))
            (and (r7-serial req)
                 (not (r7-used st req))
                 (g7-before now (r7-expiry st req))
                 (h-operation st req)))
   :hints (("Goal" :in-theory (enable r7-serial r7-expiry r7-used h-live-grant)))))

(local
 (defthm r7-task
   (implies (and (h-update req) (h-update-authority st req now))
            (and (h-active-slot st req)
                 (g7-before now (r7-expiry st req))))
   :hints (("Goal" :in-theory (enable h-update-authority r7-expiry)))))

(local
 (defthm r7-conditions
   (let ((run (h-pending st req)))
     (implies (and (r7-represented st req g)
                   (h-install-authority st req now) permit
                   value (equal value checked))
              (r7-shape (r7-branch st req) (r7-target st req) g (h-get :id run)
                        (h-get :expires run) (r7-old st req g) (r7-serial req)
                        (r7-expiry st req) (r7-used st req)
                        (h-get :new-gen run) value checked permit now)))
   :hints (("Goal" :use (h-installation-predecessor r7-slot r7-grant r7-task)
            :in-theory (e/d (r7-shape r7-represented r7-branch r7-old h-current
                                      h-operation r7-serial r7-used h-generation)
                             (r7-slot r7-grant r7-task h-update h-opaque
                              h-active-slot h-pending h-registered g7-slotp))))))

; Recover the checked input from the actual byte decision row.
(defund r7-event (row)
  (declare (xargs :guard t))
  (and (r-real row) (equal (h-get :op row) :install)))

(defthm r7-install-facts
  (let* ((st (h-get :before row)) (req (h-get :req row))
         (now (h-get :now row)) (obs (h-get :obs row))
         (args (h-get :args (h-get :plan row))))
    (implies (r7-event row)
             (and (h-install-authority st req now)
                  (h-allowed st req obs)
                  (r7-checked st req now obs)
                  (equal (h-get :value args) (r7-checked st req now obs))
                  (equal (h-get :grant args)
                         (and (not (h-update req)) (h-live-grant st req now)))
                  (equal (h-get :post row) (h-swap st req args)))))
  :hints (("Goal" :use (r-real-projections r-real-commit
                        (:instance h-sole-installer
                           (st (h-get :before row)) (req (h-get :req row))
                           (now (h-get :now row)) (obs (h-get :obs row)) (expected nil))
                        (:instance h-installation-preconditions
                           (st (h-get :before row)) (req (h-get :req row))
                           (now (h-get :now row)) (obs (h-get :obs row))))
           :in-theory (e/d (r7-event r7-checked)
                           (h-login h-opaque h-update h-pending))))
  :rule-classes nil)

(defund r7-cut (row g)
  (declare (xargs :guard t))
  (and (r7-event row)
       (r7-represented (h-get :before row) (h-get :req row) g)))

; Build the L1 input and state, retaining an independent projection of
; the provider value and the commit argument. No g7 verdict is read.
(defund r7-view (row g)
  (let* ((st (h-get :before row)) (req (h-get :req row))
         (run (h-pending st req)) (now (h-get :now row)) (obs (h-get :obs row))
         (q (r7-target st req))
         (plan (g7-plan (r7-branch st req) q g (h-get :id run) (h-get :expires run)))
         (old (r7-old st req g))
         (auth (r7-auth plan old (r7-serial req) (r7-expiry st req)))
         (pre (r7-before plan old auth (r7-used st req)))
         (d (h-get :plan row))
         (e (r7-command plan auth (h-get :new-gen run) (h-get :value (h-get :args d))
                        (r7-checked st req now obs) (h-allowed st req obs))))
    (list q e now pre)))

(defthm r7-cut-shape
  (let* ((st (h-get :before row)) (req (h-get :req row)) (run (h-pending st req))
         (now (h-get :now row)) (obs (h-get :obs row)))
    (implies (r7-cut row g)
             (r7-shape (r7-branch st req) (r7-target st req) g (h-get :id run)
                       (h-get :expires run) (r7-old st req g) (r7-serial req)
                       (r7-expiry st req) (r7-used st req)
                       (h-get :new-gen run) (h-get :value (h-get :args (h-get :plan row)))
                       (r7-checked st req now obs) (h-allowed st req obs) now)))
  :hints (("Goal"
           :use (r7-install-facts
                 (:instance r7-conditions (st (h-get :before row)) (req (h-get :req row))
                   (now (h-get :now row))
                   (permit (h-allowed (h-get :before row) (h-get :req row) (h-get :obs row)))
                   (checked (r7-checked (h-get :before row) (h-get :req row)
                                        (h-get :now row) (h-get :obs row)))
                   (value (h-get :value (h-get :args (h-get :plan row))))))
           :in-theory (e/d (r7-cut) (r7-conditions h-pending))))
  :rule-classes nil)

(local (in-theory (disable r7-record r7-before r7-auth r7-command g7-plan
                           g7-write g7-change g7-observed-write g7-spent g7-work
                           h-pending h-active-slot h-current-id)))

(defthm r7-model-projection
  (let* ((v (r7-view row g)) (q (car v)) (e (cadr v))
         (now (caddr v)) (s (cadddr v))
         (next (g7-step q e now s)) (notice (g7-change q e now s))
         (run (h-pending (h-get :before row) (h-get :req row)))
         (id (h-get :new-gen run)) (value (h-get :value (h-get :args (h-get :plan row)))))
    (implies (r7-cut row g)
             (and (g7-authorized q e now s) notice
                  (equal q (r7-target (h-get :before row) (h-get :req row)))
                  (equal (g7-write q s next) (g7-observed-write notice))
                  (equal (g7-write q s next)
                         (list q g (+ 1 g) (r7-record q (+ 1 g) id value)))
                  (equal (nth 3 notice) (h-get :id run))
                  (not (g7-work next)))))
  :hints (("Goal" :use
           (r7-cut-shape
            (:instance r7-authorized
             (kind (r7-branch (h-get :before row) (h-get :req row)))
             (q (r7-target (h-get :before row) (h-get :req row)))
             (run (h-get :id (h-pending (h-get :before row) (h-get :req row))))
             (end (h-get :expires (h-pending (h-get :before row) (h-get :req row))))
             (old (r7-old (h-get :before row) (h-get :req row) g))
             (serial (r7-serial (h-get :req row)))
             (expiry (r7-expiry (h-get :before row) (h-get :req row)))
             (spent (r7-used (h-get :before row) (h-get :req row)))
             (id (h-get :new-gen (h-pending (h-get :before row) (h-get :req row))))
             (value (h-get :value (h-get :args (h-get :plan row))))
             (checked (r7-checked (h-get :before row) (h-get :req row)
                                    (h-get :now row) (h-get :obs row)))
             (permit (h-allowed (h-get :before row) (h-get :req row) (h-get :obs row)))
             (now (h-get :now row)))
            (:instance r7-model-write
             (kind (r7-branch (h-get :before row) (h-get :req row)))
             (q (r7-target (h-get :before row) (h-get :req row)))
             (run (h-get :id (h-pending (h-get :before row) (h-get :req row))))
             (end (h-get :expires (h-pending (h-get :before row) (h-get :req row))))
             (old (r7-old (h-get :before row) (h-get :req row) g))
             (serial (r7-serial (h-get :req row)))
             (expiry (r7-expiry (h-get :before row) (h-get :req row)))
             (spent (r7-used (h-get :before row) (h-get :req row)))
             (id (h-get :new-gen (h-pending (h-get :before row) (h-get :req row))))
             (value (h-get :value (h-get :args (h-get :plan row))))
             (checked (r7-checked (h-get :before row) (h-get :req row)
                                    (h-get :now row) (h-get :obs row)))
             (permit (h-allowed (h-get :before row) (h-get :req row) (h-get :obs row)))
             (now (h-get :now row))))
           :in-theory (enable r7-view)))
  :rule-classes nil)
