;; PI-7 server transitions. The timer input must be scheduled under A5
;; and 30A. A3 authenticates revocation permits. A6b remains external.
(in-package "ACL2")
(include-book "end-final")
(include-book "../../handlers/maintenance")

(local (in-theory (disable h-pending h-update h-final h-opaque h-login
                           h-current-id h-active-slot h-ledger)))

(local
 (defthm h7-get-of-nil
   (not (h-get field nil))
   :hints (("Goal" :in-theory (enable h-get h-map)))))

(defthm h7-missing-session-key
  (implies (not (h-row :sessions sid st))
           (not (h-t-session-key st sid)))
  :hints (("Goal" :in-theory (enable h-t-session-key))))

(defthm h7-missing-session-receipt
  (implies (and (equal (h-get :mode obs) :2fa)
                (not (h-row :sessions (h-get :sid obs) st)))
           (and (not (consp (h-read st wire now obs)))
                (equal (car (h-handle-as st wire now obs expected)) st)))
  :hints (("Goal" :use (h-read-live-session h-reject-before-s1)))
  :rule-classes nil)

;; The same rejection occurs at S2 even for an authenticated request
;; already decoded before the transition. S1 effects stay committed.
(defthm h7-missing-session-before-decision
  (implies (and (h-state-p st)
                (equal (h-get :mode req) :2fa)
                (not (h-row :sessions (h-get :sid req) st)))
           (and (equal (h-get :op (h-decide (h-stage st req now) req now obs expected)) :deny)
                (equal (car (h-process st req now obs expected)) (h-stage st req now))))
  :hints (("Goal" :use ((:instance uret-stage-absent (sid (h-get :sid req)))
                         (:instance h-authority-direct
                                    (st (h-stage st req now))
                                    (expected (if (eq expected :error) nil expected))))
           :in-theory (enable h-session-ok h-decide h-process)))
  :rule-classes nil)

(defthm h7-expire-at-deadline
  (let* ((sess (h-row :sessions sid st))
         (deadline (h-get :expires sess))
         (post (h-retire st sid deadline)))
    (implies (and (h-state-p st) (natp deadline))
             (and (not (h-row :sessions sid post))
                  (not (h-t-session-key post sid))
                  (equal (h-get :used-ids post) (h-get :used-ids st)))))
  :hints (("Goal" :use ((:instance h-expired-removed
                                     (now (h-get :expires (h-row :sessions sid st)))))
           :in-theory (enable h-retire h-delete h-state-p)))
  :rule-classes nil)

(defthm h7-deadline-blocks-new-decision
  (let ((end (h-get :expires (h-row :sessions (h-get :sid obs) st))))
    (implies (and (eq (h-get :mode obs) :2fa)
                  (natp now) (natp end) (<= end now))
             (and (not (consp (h-read st wire now obs)))
                  (equal (car (h-handle-as st wire now obs expected)) st))))
  :hints (("Goal" :use (h-read-live-session h-reject-before-s1)))
  :rule-classes nil)

(local
 (defthm h7-expire-argument-fields
   (and (not (h-get :session (list (cons :ledger ledger) (cons :terminal term))))
        (equal (h-get :ledger (list (cons :ledger ledger) (cons :terminal term))) ledger))
   :hints (("Goal" :in-theory (enable h-get h-map)))))

;; An expired update run selects the session from the stored authority,
;; even if the request supplied a different SID. No factor refund is
;; involved in this branch of h-expire.
(defthm h7-expired-update-loses-authority
  (let* ((run (h-pending st req))
         (sid (h-get :authority run))
         (post (h-expire st req now)))
    (implies (and (h-state-p st) (h-update req) run
                  (natp now) (natp (h-get :expires run)) (<= (h-get :expires run) now))
             (and (not (h-row :sessions sid post))
                  (not (h-pending post req))
                  (not (h-t-session-key post sid)))))
  :hints (("Goal" :use ((:instance h-settled
                                    (req (h-put :sid (h-get :authority (h-pending st req)) req))
                                    (args (list (cons :ledger nil)
                                                (cons :terminal (and (not (h-opaque req)) :expired))))))
           :in-theory (enable h-expire h-update h-login h-run-key h-pending h-state-p h-finish h-row h-delete)))
  :rule-classes nil)

(local
 (defthm h7-purge-keys
   (implies (and (alistp rows) (not (member-equal key (strip-cars rows))))
            (not (member-equal key (strip-cars (h-purge slot rows)))))
   :hints (("Goal" :induct (h-purge slot rows) :in-theory (enable h-purge)))))

(local
 (defthm h7-purge-preserves-map
   (implies (h-t-map-p rows) (h-t-map-p (h-purge slot rows)))
   :hints (("Goal" :induct (h-purge slot rows)
            :in-theory (enable h-t-map-p h-purge)))))

(defthm h7-revoke-removes-session
  (let ((slot (h-get :slot (h-row :sessions sid st)))
        (post (h-revoke st client now permit)))
    (implies (and (h-local-scope st client :revoke nil now permit)
                  (h-t-map-p (h-get :sessions st))
                  (or (equal slot (h-slot-id client "opaque"))
                      (equal slot (h-slot-id client "fido2"))))
             (and (not (h-row :sessions sid post))
                  (not (h-t-session-key post sid))
                  (equal (h-get :used-ids post) (h-get :used-ids st)))))
  :hints (("Goal" :in-theory (enable h-revoke h-evict h-row)))
  :rule-classes nil)

;; A blocked slot already in the current snapshot prevents a 2FA
;; authorization at S2. There is no handler that applies permanent block.
(defthm h7-blocked-slot-denies-2fa
  (implies (and (eq (h-get :mode req) :2fa)
                (eq (h-get :status
                           (h-row :slots
                                  (h-slot-id (h-get :client req)
                                             (h-get :mech (h-row :sessions (h-get :sid req) st)))
                                  st))
                    :blocked))
           (and (not (h-session-ok st req now))
                (equal (h-get :op (h-decide st req now obs expected)) :deny)))
  :hints (("Goal" :use (h-authority-direct)
           :in-theory (enable h-session-ok h-decide)))
  :rule-classes nil)
