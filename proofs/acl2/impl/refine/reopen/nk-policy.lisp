; W7.4c. Simulate the handler's executable N/K transition by the
; corresponding pkg9 actions with SP serials. The admission checks use
; the same short count, epoch and cumulative charge after any reopen.
(in-package "ACL2")
(include-book "nk-state")

(local (in-theory (e/d (wn-link wn-fields h-budget-nk h-nk-transition
                          h-nk-apply h-nk-event nk-admit nk-step nk-update
                          nk-short nk-epoch nk-serial nk-phase po-move
                          po-i po-h po-c po-u po-data)
                         (h-ledger-p nk-n nk-k))))

(defthm wn-charge-release
  (let* ((e (list :evaluate-request (nk-epoch a) (+ 1 size) t))
         (ticket (nk-step e b p))
         (f (list :release (nk-epoch a) (+ 1 size) t))
         (next (h-budget-nk :reserve a p)))
    (implies (and (natp size) (wn-link a b size serial) next)
             (and (nk-admit e b p)
                  (nk-admit f ticket p)
                  (wn-link next (nk-step f ticket p) (+ 4 size) (+ 1 size)))))
  :rule-classes nil)

(defthm wn-finish-run
  (let* ((e (list (case k (:failure :fail) (otherwise k))
                  (nk-epoch a) serial t))
         (next (h-budget-nk k a p)))
    (implies (and (member-eq k '(:success :failure :expire))
                  (wn-link a b size serial) next)
             (and (nk-admit e b p)
                  (wn-link next (nk-step e b p)
                           (+ (if (eq k :success) 2 1) size) nil))))
  :hints (("Goal" :cases ((eq k :success) (eq k :failure))))
  :rule-classes nil)

; No idle assumption: the policy permits an authorized unlock at the
; short ceiling to close a still-open release. The admin tag's run
; field is ignored by pkg9, and SP uses the canonical value zero.
(defthm wn-admin
  (let* ((e (list :reopen-admin (nk-epoch a) 0 t))
         (next (h-budget-nk :unlock a p)))
    (implies (and (wn-link a b size serial) next)
             (and (nk-admit e b p)
                  (wn-link next (nk-step e b p) (+ 1 size) nil))))
  :rule-classes nil)
