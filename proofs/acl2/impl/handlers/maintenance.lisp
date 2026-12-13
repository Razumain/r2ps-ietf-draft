;; Independent local controls. The last argument is a trusted A3
;; observation, scoped to this command and snapshot, never a peer field.
(in-package "ACL2")
(include-book "total")

(defund h-local-scope (st client op subject now permit)
  (declare (xargs :guard t))
  (let ((end (h-get :until permit)) (reg (h-row :regs client st)))
    (and (h-state-p st) (eq (h-get :active reg) t)
         (h-future now end) (eq (h-get :authorized permit) t)
         (equal (h-get :scope permit)
                (list (h-get :ctx st) (h-get :version st) client reg op subject end)))))

(defund h-unlock (st client now permit)
  (declare (xargs :guard t))
  (let* ((slot (h-slot-id client "opaque")) (row (h-row :slots slot st))
         (ledger (h-row :policy slot st)) (subject (list slot (h-get :gen row) ledger))
         (next (and (eq (h-get :status row) :active)
                    (not (h-account-open ledger))
                    (h-local-scope st client :unlock subject now permit)
                    (h-account :unlock ledger (h-get :params st)))))
    (if next (h-store :policy slot next st) st)))

;; Cancellation has the same Q effect as expiry. Match the precise run
;; and select the task from that run, never from an admin input.
(defund h-cancel (st req now permit)
  (declare (xargs :guard t))
  (let* ((run (h-pending st req)) (subject (list (h-run-key req) (h-get :id run))))
    (if (and run (h-local-scope st (h-get :client req) :cancel subject now permit))
        (h-expire st req (h-get :expires run))
      st)))

;; First close a live OPAQUE release without a refund. Purge both
;; mechanisms in one transition and disable future authenticated use.
(defund h-revoke (st client now permit)
  (declare (xargs :guard t))
  (let* ((reg (h-row :regs client st))
         (slot (h-slot-id client "opaque")) (ledger (h-row :policy slot st))
         (close (and (h-account-open ledger)
                     (h-account :expire ledger (h-get :params st)))))
    (if (h-local-scope st client :revoke nil now permit)
        (let* ((s1 (if close (h-store :policy slot close st) st))
               (s2 (h-evict slot s1))
               (s3 (h-evict (h-slot-id client "fido2") s2)))
          (h-store :regs client (h-put :active nil reg) s3))
      st)))

(defund h-retire (st sid now)
  (declare (xargs :guard t))
  (let* ((s (h-row :sessions sid st)) (end (h-get :expires s)))
    (if (and (natp now) (natp end) (<= end now))
        (h-delete :sessions sid st) st)))

(defthm h-control-types
  (implies (h-state-p st)
           (and (h-state-p (h-unlock st client now permit))
                (h-state-p (h-cancel st req now permit))
                (h-state-p (h-revoke st client now permit))
                (h-state-p (h-retire st sid now))))
  :hints (("Goal" :in-theory (enable h-unlock h-cancel h-revoke h-retire))))

(defthm h-unlock-frame
  (let ((post (h-unlock st client now permit)))
    (and (implies (not (equal field :policy)) (equal (h-get field post) (h-get field st)))
         (implies (not (equal other (h-slot-id client "opaque")))
                  (equal (h-row :policy other post) (h-row :policy other st)))))
  :hints (("Goal" :in-theory (enable h-unlock)))
  :rule-classes nil)

(defthm h-revoked
  (let ((post (h-revoke st client now permit)))
    (and (implies (h-local-scope st client :revoke nil now permit)
                  (not (h-get :active (h-row :regs client post))))
         (implies (not (equal client other))
                  (equal (h-row :regs other post) (h-row :regs other st)))
         (equal (h-get :replay post) (h-get :replay st))
         (equal (h-get :slots post) (h-get :slots st))))
  :hints (("Goal" :in-theory (enable h-revoke h-evict h-row)))
  :rule-classes nil)

(defthm h-expired-removed
  (implies (and (alistp (h-get :sessions st)) (natp now)
                (natp (h-get :expires (h-row :sessions sid st)))
                (<= (h-get :expires (h-row :sessions sid st)) now))
           (not (h-row :sessions sid (h-retire st sid now))))
  :hints (("Goal" :in-theory (enable h-retire)))
  :rule-classes nil)
