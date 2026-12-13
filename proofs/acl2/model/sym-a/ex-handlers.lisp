; 30A frames for the ledger writes in one concrete server context.
(in-package "ACL2")
(include-book "../../impl/refine/install-generation")
(include-book "../../impl/handlers/maintenance")

(defthm ex-handler-other-slot-budget
  (implies (not (equal other (h-current-id req)))
           (and (equal (h-row :policy other (h-save st req run))
                       (h-row :policy other st))
                (equal (h-row :policy other (h-finish st req args))
                       (h-row :policy other st))
                (equal (h-row :policy other (h-swap st req record))
                       (h-row :policy other st))))
  :hints (("Goal" :in-theory (e/d (h-save h-finish h-swap h-delete h-evict h-row)
                                   (h-current-id h-pending)))))

(defthm ex-handler-lock-refuses-unlock
  (implies (h-locked (h-row :policy (h-slot-id client "opaque") st) (h-get :params st))
           (equal (h-unlock st client now permit) st))
  :hints (("Goal" :use ((:instance h-account-blocked-terminal
                        (s (h-row :policy (h-slot-id client "opaque") st))
                        (p (h-get :params st)) (event :unlock)))
           :in-theory (enable h-unlock)))
  :rule-classes nil)

(defthm ex-handler-recovery-requires-block
  (implies (eq (h-operation st req) :recover)
           (and (h-active-slot st req)
                (equal (h-get :recovery st) t)
                (or (equal (h-get :status (h-active-slot st req)) :blocked)
                    (and (h-opaque req)
                         (h-valid-ledger (h-ledger st req) (h-get :params st))
                         (h-locked (h-ledger st req) (h-get :params st))))))
  :hints (("Goal" :in-theory (e/d (h-operation) (h-active-slot h-ledger h-opaque))))
  :rule-classes nil)

(defthm ex-handler-install-resets-ledger
  (let* ((req (h-get :req row))
         (pre (h-get :pre row))
         (post (h-get :post row))
         (ledger (h-ledger post req)))
    (implies (and (r7-event row) (h-opaque req)
                  (h-account-params (h-get :params post)))
             (and (not (equal (h-get :gen (h-active-slot post req))
                              (h-get :gen (h-active-slot pre req))))
                  (h-valid-ledger ledger (h-get :params post))
                  (equal (po-i ledger) 0)
                  (equal (po-h ledger) 0)
                  (equal (po-c ledger) 0)
                  (not (h-account-open ledger)))))
  :hints (("Goal" :use (r7-generation-step
                         (:instance h-account-initial (p (h-get :params (h-get :post row)))))
           :in-theory (disable r7-event h-opaque h-active-slot h-ledger po-i po-h po-c)))
  :rule-classes nil)
