; G7, GOALS L814, L816 and L818: effects at the existing handler boundary.
(in-package "ACL2")
(include-book "../../impl/handlers/maintenance")

(defthm ga-handler-unlock-preserves-credential-table
  (equal (h-get :slots (h-unlock st client now permit))
         (h-get :slots st))
  :hints (("Goal" :use ((:instance h-unlock-frame (field :slots)))))
  :rule-classes nil)

; A finish plan carries an admission or settlement, including session
; effects. The credential table is unchanged irrespective of the plan.
(defthm ga-handler-admission-preserves-credential-table
  (equal (h-get :slots (h-finish st req args))
         (h-get :slots st))
  :hints (("Goal" :use ((:instance h-noninstallation
                          (plan (h-plan :finish args nil))))
           :in-theory (enable h-commit h-get h-map)))
  :rule-classes nil)

; An enabled recovery is selected only at an existing slot carrying
; either the explicit block marker or a valid terminal OPAQUE ledger.
(defthm ga-handler-recovery-requires-permanent-block
  (let ((slot (h-active-slot st req)) (ledger (h-ledger st req))
        (params (h-get :params st)))
    (implies (eq (h-operation st req) :recover)
             (and slot (eq (h-get :recovery st) t)
                  (or (eq (h-get :status slot) :blocked)
                      (and (h-opaque req) (h-valid-ledger ledger params)
                           (h-locked ledger params))))))
  :hints (("Goal" :in-theory (enable h-operation)))
  :rule-classes nil)

; For admin unlock, an explicit marker disallows the operation and a
; valid terminal ledger cannot transition under the accounting contract.
(defthm ga-handler-unlock-cannot-clear-permanent-block
  (let* ((slot (h-slot-id client "opaque"))
         (row (h-row :slots slot st))
         (ledger (h-row :policy slot st)))
    (implies (or (eq (h-get :status row) :blocked)
                 (h-locked ledger (h-get :params st)))
             (equal (h-unlock st client now permit) st)))
  :hints (("Goal" :use ((:instance h-account-blocked-terminal
                          (event :unlock)
                          (s (h-row :policy (h-slot-id client "opaque") st))
                          (p (h-get :params st))))
           :in-theory (enable h-unlock)))
  :rule-classes nil)
