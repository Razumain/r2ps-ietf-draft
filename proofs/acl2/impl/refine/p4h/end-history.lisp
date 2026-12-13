;; Irreversibility for concrete serialized suffixes. The starting cut
;; records a spent SID with no outstanding allocation of the same SID.
;; The input list consists of calls, with results computed by handlers.
(in-package "ACL2")
(include-book "end-loss")

(local (in-theory (disable h-pending h-update h-final h-opaque h-login
                           h-current-id h-active-slot h-ledger
                           h-ke3 h-assertion h-admission h-stop)))

(defun h7-pending-sid (sid runs)
  (if (atom runs) nil
    (or (and (consp (car runs)) (equal (h-get :sid (cdar runs)) sid))
        (h7-pending-sid sid (cdr runs)))))

(defund h7-spent-sid (sid st)
  (and sid (h-row :used-ids sid st)
       (not (h-row :sessions sid st))
       (not (h7-pending-sid sid (h-get :runs st)))))

(local
 (defthm h7-map-tables
   (implies (h-state-p st)
            (and (alistp (h-get :runs st)) (alistp (h-get :sessions st))))
   :hints (("Goal" :in-theory (enable h-state-p)))))

(local
 (defthm h7-row-delete
   (implies (alistp (h-get f st))
            (equal (h-row f i (h-delete f k st))
                   (if (equal i k) nil (h-row f i st))))
   :hints (("Goal" :in-theory (enable h-row h-delete)))))

(local
 (defthm h7-no-pending-drop
   (implies (not (h7-pending-sid sid rows))
            (not (h7-pending-sid sid (h-drop k rows))))
   :hints (("Goal" :induct (h-drop k rows) :in-theory (enable h-drop)))))

(local
 (defthm h7-no-pending-purge
   (implies (not (h7-pending-sid sid rows))
            (not (h7-pending-sid sid (h-purge slot rows))))
   :hints (("Goal" :induct (h-purge slot rows) :in-theory (enable h-purge)))))

(local
 (defthm h7-no-pending-store
   (implies (and (alistp rows)
                 (not (equal (h-get :sid value) sid))
                 (not (h7-pending-sid sid rows)))
            (not (h7-pending-sid sid (h-put key value rows))))
   :hints (("Goal" :in-theory (enable h-put h-map)))))

(local
 (defthm h7-pending-lookup
   (implies (and (alistp rows) sid (not (h7-pending-sid sid rows)))
            (not (equal (h-get :sid (h-get k rows)) sid)))
   :hints (("Goal" :induct (h7-pending-sid sid rows)
            :in-theory (enable h-get h-map)))))

(local
 (defthm h7-purge-unchanged-lookup
   (implies (and (alistp rows) (not (equal (h-get :slot (h-get key rows)) slot)))
            (equal (h-get key (h-purge slot rows)) (h-get key rows)))
   :hints (("Goal" :induct (h-purge slot rows) :in-theory (enable h-purge h-get h-map)))))

(local
 (defthm h7-get-of-empty
   (not (h-get f nil))
   :hints (("Goal" :in-theory (enable h-get h-map)))))

(local
 (defthm h7-session-row-evict
   (implies (and slot (alistp (h-get :sessions st)) (not (h-row :sessions sid st)))
            (not (h-row :sessions sid (h-evict slot st))))
   :hints (("Goal" :in-theory (enable h-evict h-row)))))

(local
 (defthm h7-spent-evict
   (implies (and slot (h-state-p st) (h7-spent-sid sid st))
            (h7-spent-sid sid (h-evict slot st)))
   :hints (("Goal" :use h7-session-row-evict
            :in-theory (e/d (h7-spent-sid h-evict h-row)
                             (h7-session-row-evict))))))

(local
 (defthm h7-spent-finish
   (implies (and (h-state-p st) (h7-spent-sid sid st))
            (h7-spent-sid sid (h-finish st req args)))
   :hints (("Goal" :use ((:instance h7-pending-lookup
                                    (rows (h-get :runs st)) (k (h-run-key req))))
            :in-theory (e/d (h7-spent-sid h-finish h-row h-pending h-delete)
                             (h7-pending-lookup))))))

(local
 (defthm h7-spent-save
   (implies (and (h-state-p st) (h7-spent-sid sid st)
                 (not (equal (h-get :sid run) sid))
                 (or (not (h-update req)) (not (equal (h-get :sid req) sid))))
            (h7-spent-sid sid (h-save st req run)))
   :hints (("Goal" :in-theory (enable h7-spent-sid h-save h-update h-row)))))

(local
 (defthm h7-spent-insert
   (implies (h7-spent-sid sid st)
            (h7-spent-sid sid (h-insert st req now)))
   :hints (("Goal" :in-theory (enable h7-spent-sid h-row)))))

(local
 (defthm h7-spent-expire
   (implies (and (h-state-p st) (h7-spent-sid sid st))
            (h7-spent-sid sid (h-expire st req now)))
   :hints (("Goal" :in-theory (enable h-expire)))))

(local
 (defthm h7-spent-stage
   (implies (and (h-state-p st) (h7-spent-sid sid st))
            (h7-spent-sid sid (h-stage st req now)))
   :hints (("Goal" :in-theory (enable h-stage)))))

(local
 (defthm h7-spent-swap
   (implies (and (h-state-p st) (h7-spent-sid sid st))
            (h7-spent-sid sid (h-swap st req args)))
   :hints (("Goal" :in-theory
            (enable h7-spent-sid h-swap h-evict h-delete h-row h-current-id h-slot-id)))))

(local
 (defthm h7-not-start-admission
   (not (equal (h-get :op (h-admission st req now obs run key ledger terminal pdata))
               :start))
   :hints (("Goal" :in-theory (enable h-admission h-stop)))))

(local
 (defthm h7-nonstarter-branches
   (and (not (equal (h-get :op (h-sign st req now obs)) :start))
        (not (equal (h-get :op (h-ke3 st req now obs)) :start))
        (not (equal (h-get :op (h-assertion st req now obs)) :start))
        (not (equal (h-get :op (h-installation st req now obs)) :start)))
   :hints (("Goal" :in-theory (enable h-sign h-ke3 h-assertion h-installation h-stop)))))

(local
 (defthm h7-get-cons-field
   (implies (alistp rest)
            (equal (h-get field (cons (cons name value) rest))
                   (if (equal field name) value (h-get field rest))))
   :hints (("Goal" :in-theory (enable h-get h-map)))))

(local
 (defthm h7-run-data-sid
   (equal (h-get :sid (h-run-data st req now p))
          (and (h-login req) (h-get :sid p)))
   :hints (("Goal" :in-theory (e/d (h-run-data) (h-registered min nfix))))))

(local
 (defthm h7-new-run-sid
   (equal (h-get :sid (h-new-run st req now p ledger))
          (and (h-login req) (h-get :sid p)))
   :hints (("Goal" :in-theory (enable h-new-run)))))

(local
 (defthm h7-start-allocates-other-id
   (let ((plan (h-start st req now obs)))
     (implies (and sid (h-row :used-ids sid st)
                   (equal (h-get :op plan) :start))
              (not (equal (h-get :sid (h-get :args plan)) sid))))
   :hints (("Goal" :in-theory
            (enable h-start h-first-ok)))))

(local
 (defthm h7-decide-start-allocates-other-id
   (let ((plan (h-decide st req now obs expected)))
     (implies (and sid (h-row :used-ids sid st)
                   (equal (h-get :op plan) :start))
              (not (equal (h-get :sid (h-get :args plan)) sid))))
   :hints (("Goal" :use h7-start-allocates-other-id
            :in-theory (e/d (h-decide h-exchange) (h7-start-allocates-other-id))))))

(local
 (defthm h7-update-without-error-has-mode
   (implies (and (h-update req) (not (h-authority-error st req now expected)))
            (eq (h-get :mode req) :2fa))
   :hints (("Goal" :in-theory (enable h-authority-error h-update)))))

(local
 (defthm h7-session-ok-has-row
   (implies (h-session-ok st req now)
            (h-row :sessions (h-get :sid req) st))
   :hints (("Goal" :in-theory (enable h-session-ok)))))

(local
 (defthm h7-start-authorized-update-sid
   (let ((plan (h-decide st req now obs expected)))
     (implies (and (h-update req) (equal (h-get :op plan) :start))
              (h-row :sessions (h-get :sid req) st)))
   :hints (("Goal" :use ((:instance h-authority-direct
                                    (expected (if (eq expected :error) nil expected))))
            :in-theory (enable h-decide)))))

(local
 (defthm h7-spent-sign
   (implies (and (h-state-p st) (h7-spent-sid sid st))
            (h7-spent-sid sid (h-put :dispatch args (h-delete :sessions key st))))
   :hints (("Goal" :in-theory (enable h7-spent-sid h-delete h-row)))))

(local
 (defthm h7-spent-commit
   (implies (and (h-state-p st) (h7-spent-sid sid st)
                 (implies (eq (h-get :op plan) :start)
                          (and (not (equal (h-get :sid (h-get :args plan)) sid))
                               (or (not (h-update req))
                                   (not (equal (h-get :sid req) sid))))))
            (h7-spent-sid sid (h-commit st req plan)))
   :hints (("Goal" :in-theory (enable h-commit)))))

(local
 (defthm h7-spent-sid-facts
   (implies (h7-spent-sid sid st)
            (and sid (h-row :used-ids sid st) (not (h-row :sessions sid st))))
   :hints (("Goal" :in-theory (enable h7-spent-sid)))
   :rule-classes nil))

(local
 (defthm h7-spent-decide
   (implies (and (h-state-p st) (h7-spent-sid sid st))
            (h7-spent-sid sid (h-commit st req (h-decide st req now obs expected))))
   :hints (("Goal" :use (h7-spent-sid-facts h7-start-authorized-update-sid
                         h7-decide-start-allocates-other-id
                         (:instance h7-spent-commit (plan (h-decide st req now obs expected))))
            :in-theory (disable h7-spent-commit h7-start-authorized-update-sid
                               h7-decide-start-allocates-other-id)))))

(defthm h7-spent-receipt
  (implies (and (h-state-p st) (h7-spent-sid sid st))
           (and (h-state-p (car (h-handle-as st wire now obs expected)))
                (h7-spent-sid sid (car (h-handle-as st wire now obs expected)))))
  :hints (("Goal" :in-theory (enable h-handle-as h-process))))

(local
 (defthm h7-spent-other-store
   (implies (and (h7-spent-sid sid st) (not (member-eq f '(:used-ids :sessions :runs))))
            (h7-spent-sid sid (h-store f k v st)))
   :hints (("Goal" :in-theory (enable h7-spent-sid h-row)))))

(local
 (defthm h7-spent-session-delete
   (implies (and (h-state-p st) (h7-spent-sid sid st))
            (h7-spent-sid sid (h-delete :sessions k st)))
   :hints (("Goal" :in-theory (enable h7-spent-sid h-delete h-row)))))

(defthm h7-spent-maintenance
  (implies (and (h-state-p st) (h7-spent-sid sid st))
           (and (h7-spent-sid sid (h-retire st other now))
                (h7-spent-sid sid (h-expire st req now))
                (h7-spent-sid sid (h-cancel st req now permit))
                (h7-spent-sid sid (h-revoke st client now permit))
                (h7-spent-sid sid (h-unlock st client now permit))
                (h7-spent-sid sid (h-grant st token client mech gen kind now))))
  :hints (("Goal" :in-theory (enable h-retire h-cancel h-revoke h-unlock h-grant))))

;; A schedule supplies inputs to existing calls. Tags here select a
;; function; no trace-event or handler-state constructors are added.
(defund h7-call (st input)
  (case (car input)
    (h-handle-as (car (h-handle-as st (nth 1 input) (nth 2 input)
                                   (nth 3 input) (nth 4 input))))
    (h-retire (h-retire st (nth 1 input) (nth 2 input)))
    (h-expire (h-expire st (nth 1 input) (nth 2 input)))
    (h-cancel (h-cancel st (nth 1 input) (nth 2 input) (nth 3 input)))
    (h-revoke (h-revoke st (nth 1 input) (nth 2 input) (nth 3 input)))
    (h-unlock (h-unlock st (nth 1 input) (nth 2 input) (nth 3 input)))
    (h-grant (h-grant st (nth 1 input) (nth 2 input) (nth 3 input)
                     (nth 4 input) (nth 5 input) (nth 6 input)))
    (otherwise st)))

(defun h7-run (st inputs)
  (if (atom inputs) st
    (h7-run (h7-call st (car inputs)) (cdr inputs))))

(local
 (defthm h7-spent-call
   (implies (and (h-state-p st) (h7-spent-sid sid st))
            (and (h-state-p (h7-call st input))
                 (h7-spent-sid sid (h7-call st input))))
   :hints (("Goal" :in-theory (enable h7-call h-grant)))))

(defthm h7-spent-history
  (implies (and (h-state-p st) (h7-spent-sid sid st))
           (and (h-state-p (h7-run st inputs))
                (h7-spent-sid sid (h7-run st inputs))))
  :hints (("Goal" :induct (h7-run st inputs))))

(defthm h7-late-receipt-from-any-suffix
  (let ((post (h7-run st inputs)))
    (implies (and (h-state-p st) (h7-spent-sid sid st)
                  (eq (h-get :mode obs) :2fa) (equal (h-get :sid obs) sid))
             (and (not (h-t-session-key post sid))
                  (not (consp (h-read post wire now obs)))
                  (equal (car (h-handle-as post wire now obs expected)) post))))
  :hints (("Goal" :use (h7-spent-history
                         (:instance h7-missing-session-receipt (st (h7-run st inputs))))
           :in-theory (e/d (h7-spent-sid) (h7-spent-history))))
  :rule-classes nil)

(local
 (defthm h7-no-allocation-stage
   (implies (not (h7-pending-sid sid (h-get :runs st)))
            (not (h7-pending-sid sid (h-get :runs (h-stage st req now)))))
   :hints (("Goal" :in-theory (enable h-stage h-expire h-finish h-delete)))))

(local
 (defthm h7-no-allocation-closing-commit
   (let ((post (h-commit st req plan)))
     (implies (and (not (equal (h-get :op plan) :start))
                   (not (h7-pending-sid sid (h-get :runs st))))
              (and (equal (h-get :used-ids post) (h-get :used-ids st))
                   (not (h7-pending-sid sid (h-get :runs post))))))
   :hints (("Goal" :in-theory (enable h-commit h-finish h-swap h-evict h-delete)))))

;; Show that a terminating receipt establishes the cut required by the
;; suffix theorem when the old SID is allocated and has no pending
;; login allocation in the input table. Those are storage premises.
(defthm h7-final-reply-establishes-spent-cut
  (let* ((req (h-read st wire now obs))
         (before (h-stage st req now))
         (plan (h-decide before req now obs expected))
         (op (h-get :op plan))
         (sid (h-get :sid req))
         (post (car (h-handle-as st wire now obs expected))))
    (implies (and (r-enter st req now)
                  (eq (h-get :mode req) :2fa)
                  (or (eq op :sign)
                      (and (h-update req) (member-eq op '(:finish :install))))
                  sid (h-row :used-ids sid st)
                  (not (h7-pending-sid sid (h-get :runs st))))
             (h7-spent-sid sid post)))
  :hints (("Goal" :use (h7-handle-final-reply
                         (:instance h7-no-allocation-closing-commit
                                    (st (h-stage st (h-read st wire now obs) now))
                                    (req (h-read st wire now obs))
                                    (sid (h-get :sid (h-read st wire now obs)))
                                    (plan (h-decide (h-stage st (h-read st wire now obs) now)
                                                    (h-read st wire now obs) now obs expected)))
                         (:instance h-stage-frame (name :used-ids) (req (h-read st wire now obs))))
           :in-theory (enable h7-spent-sid h-row)))
  :rule-classes nil)

(defthm h7-deadline-establishes-spent-cut
  (let* ((deadline (h-get :expires (h-row :sessions sid st)))
         (post (h-retire st sid deadline)))
    (implies (and (h-state-p st) sid (natp deadline) (h-row :used-ids sid st)
                  (not (h7-pending-sid sid (h-get :runs st))))
             (h7-spent-sid sid post)))
  :hints (("Goal" :use h7-expire-at-deadline
           :in-theory (enable h7-spent-sid h-row h-retire h-delete)))
  :rule-classes nil)

(defthm h7-revocation-establishes-spent-cut
  (let* ((slot (h-get :slot (h-row :sessions sid st)))
         (post (h-revoke st client now permit)))
    (implies (and (h-local-scope st client :revoke nil now permit)
                  (h-t-map-p (h-get :sessions st))
                  (or (equal slot (h-slot-id client "opaque"))
                      (equal slot (h-slot-id client "fido2")))
                  sid (h-row :used-ids sid st)
                  (not (h7-pending-sid sid (h-get :runs st))))
             (h7-spent-sid sid post)))
  :hints (("Goal" :use h7-revoke-removes-session
           :in-theory (enable h7-spent-sid h-row h-revoke h-evict)))
  :rule-classes nil)
