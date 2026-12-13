; W4.9 provisional defensive slice, GOALS b7ae03c G5o.
(in-package "ACL2")
(include-book "opa-policy")

; No new output can reuse an earlier release ID even across interval
; boundaries. A retry refers to the same output and does not add a row.
(defthm oa-unused-no-result
  (implies (and (oa-ledger-p s tr) (oa-unused s ticket tr))
           (not (member-equal (oa-result ticket) (oa-history s tr))))
  :hints (("Goal" :induct (oa-history s tr)
           :in-theory (disable oa-charges))))
(defthm oa-unspent-no-result
  (implies (and (oa-ledger-p s tr)
                (member-equal ticket (oa-charges s tr))
                (not (member-equal ticket (oa-releases s tr))))
           (not (member-equal (oa-result ticket) (oa-history s tr))))
  :hints (("Goal" :induct (oa-history s tr))))
(defthm oa-global-distinct
  (implies (oa-ledger-p s tr)
           (no-duplicatesp-equal (oa-history s tr)))
  :hints (("Goal" :induct (oa-history s tr))
          (and stable-under-simplificationp
               '(:use ((:instance oa-unspent-no-result
                          (ticket (oa-ticket s (car tr))) (tr (cdr tr))))))))

; A row describes the current interval at one prefix. All previous
; intervals have their last row immediately before their closing event.
; Include the empty prefix and the final unfinished interval.
(defmacro oa-prefix-def (row all budget)
  `(progn
     (defun ,row (s tr p)
       (and (oa-injective s tr)
            (<= (len (oa-releases s tr)) (len (oa-charges s tr)))
            (<= (len (oa-charges s tr)) (,budget (oa-h tr) p))))
     (defun ,all (s tr p)
       (and (,row s tr p) (or (atom tr) (,all s (cdr tr) p))))))
(oa-prefix-def oa-row oa-all po-b)
(oa-prefix-def oa-nk-row oa-nk-all nk-b)

(defthm oa-row-bound
  (implies (and (oa-ledger-p s tr) (oa-conform tr p))
           (oa-row s tr p))
  :hints (("Goal" :use (oa-policy-budget oa-counts-agree oa-release-count
                         oa-injection)
           :in-theory (disable oa-injection oa-injective oa-charges oa-releases
                               oa-h oa-conform oa-ledger-p))))
(in-theory (disable oa-row oa-injective oa-ledger-gate oa-h oa-charges
                    oa-releases oa-protocol-p))
(defthm oa-all-bound
  (implies (and (oa-ledger-p s tr) (oa-conform tr p))
           (oa-all s tr p))
  :hints (("Goal" :induct (len tr) :in-theory (disable oa-row-bound))
          ("Subgoal *1/1" :use oa-row-bound)
          ("Subgoal *1/2" :use oa-row-bound)))
(defthm oa-g5o
  (implies (oa-valid s tr p)
           (and (oa-all s tr p) (no-duplicatesp-equal (oa-history s tr))))
  :rule-classes nil)

; Instantiate the whole protocol statement, not just the budget formula.
(defthm oa-g5o-nk
  (implies (oa-nk-valid s tr p)
           (and (oa-nk-all s tr p) (no-duplicatesp-equal (oa-history s tr))))
  :hints (("Goal"
           :use ((:functional-instance oa-g5o
                   (po-b nk-b) (po-admit nk-admit)
                   (po-aux-ok nk-aux-ok) (po-update nk-update)
                   (po-step nk-step) (sp-filter sp-allow)
                   (oa-state oa-nk-state) (oa-permits oa-nk-permits)
                   (oa-conform oa-nk-conform) (oa-valid oa-nk-valid)
                   (oa-row oa-nk-row) (oa-all oa-nk-all)))
           :in-theory (enable po-shape po-i po-h po-c)
           :expand ((oa-nk-all s tr p) (oa-nk-state tr p)
                    (oa-nk-conform tr p) (nk-step e s p))))
  :rule-classes nil)

; Extract the individual prefix inequality without treating a probability
; cutoff as a precondition for the accounting invariant.
(defthm oa-all-at
  (implies (oa-all s tr p) (oa-row s (nthcdr j tr) p))
  :hints (("Goal" :induct (nthcdr j tr))))
(defthm oa-g5o-at
  (implies (oa-valid s tr p)
           (let ((xs (nthcdr j tr)))
             (and (oa-injective s xs)
                  (<= (len (oa-releases s xs)) (len (oa-charges s xs)))
                  (<= (len (oa-charges s xs)) (po-b (oa-h xs) p)))))
  :hints (("Goal" :use (oa-g5o oa-all-at)
           :in-theory (e/d (oa-row) (oa-all-at oa-all oa-valid))))
  :rule-classes nil)
