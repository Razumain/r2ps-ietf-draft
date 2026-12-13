; W7.4c. Every physical policy transition is simulated by the
; corresponding complete block of SP events. No epoch-zero restriction.
(in-package "ACL2")
(include-book "nk-policy")

(local
 (in-theory (e/d (wn-sync wc-chunk sp-nk-state sp-phase sp-nk-conform
                           sp-action sp-nk-permits)
                  (wn-link nk-admit nk-step nk-epoch h-budget-nk
                           ul-a ul-b ul-id ul-end r-n))))

(defthm wn-step
  (let ((next (append (wc-chunk k row ledger clock tr) tr)))
    (implies (and (wn-sync ledger tr p) (sp-nk-conform tr p)
                  (member-eq k '(:reserve :failure :expire :unlock :success))
                  (h-budget-nk k ledger p))
             (and (wn-sync (h-budget-nk k ledger p) next p)
                  (sp-nk-conform next p))))
  :hints (("Goal"
           :use ((:instance wn-charge-release
                            (a ledger) (b (sp-nk-state :c1 tr p))
                            (size (len tr)) (serial (caddr (sp-phase :c1 tr))))
                 (:instance wn-finish-run
                            (a ledger) (b (sp-nk-state :c1 tr p))
                            (size (len tr)) (serial (caddr (sp-phase :c1 tr))))
                 (:instance wn-admin
                            (a ledger) (b (sp-nk-state :c1 tr p))
                            (size (len tr)) (serial (caddr (sp-phase :c1 tr)))))))
  :rule-classes nil)

(defthm wn-stutter
  (let ((next (append (wc-chunk nil row ledger clock tr) tr)))
    (implies (and (wn-sync ledger tr p) (sp-nk-conform tr p))
             (and (wn-sync ledger next p)
                  (sp-nk-conform next p))))
  :rule-classes nil)
