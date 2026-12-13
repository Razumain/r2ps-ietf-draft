; W7.4c. Every projected release, including after administrative
; reopening, spends a unit of credit from the latest matching charge.
; There is no :matched flag or success-outcome assumption.
(in-package "ACL2")
(include-book "nk-credit")
(include-book "../lifecycle/nk-obligations")

(local (in-theory (disable sp-nk-valid sp-nk-state sp-action sp-nk-conform
                           nk-b po-u po-c po-h nk-epoch nk-serial nk-phase
                           wn-latest nk-step nk-admit sp-trace-p)))

(local
 (defthm wn-policy-bound
   (let ((ledger (sp-state c tr p)))
     (<= (po-c ledger) (po-b (po-h ledger) p)))
   :hints (("Goal" :use sp-state-invariant
            :in-theory (e/d (po-ok) (sp-state-invariant sp-state))))
   :rule-classes nil))

(local
 (defthm wn-machine-bound
   (let ((ledger (sp-nk-state c tr p)))
     (<= (po-c ledger) (nk-b (po-h ledger) p)))
   :hints (("Goal"
            :use ((:functional-instance wn-policy-bound
                   (po-b nk-b) (po-admit nk-admit) (po-update nk-update)
                   (po-aux-ok nk-aux-ok) (po-step nk-step)
                   (sp-state sp-nk-state)))
            :in-theory (enable po-shape po-i po-h po-c po-u nk-b nk-step nk-admit nk-epoch nk-serial nk-phase)
            :expand ((sp-nk-state c tr p) (nk-step e s p))))
   :rule-classes nil))

(local
 (defthm wn-release
   (let* ((e (car prefix)) (c (cadr e))
          (before (sp-nk-state c (cdr prefix) p))
          (after (sp-nk-state c prefix p)))
     (implies (and (consp prefix) (sp-nk-permits e (cdr prefix) p)
                   (eq (car (sp-action e)) :release))
              (and (eq (nk-phase before) :reserved)
                   (eq (nk-phase after) :released)
                   (equal (cadr (sp-action e)) (nk-epoch before))
                   (equal (caddr (sp-action e)) (nk-serial before))
                   (< 0 (po-u before))
                   (equal (po-u after) (- (po-u before) 1))
                   (equal (po-c after) (po-c before)))))
   :hints (("Goal" :expand (sp-nk-state (cadar prefix) prefix p)
            :in-theory (enable sp-nk-permits nk-admit nk-step po-move po-u po-c
                                nk-phase nk-epoch nk-serial)))
   :rule-classes nil))


(local
 (defthm wn-permitted
   (implies (and (consp prefix) (sp-nk-valid prefix p))
            (and (sp-nk-permits (car prefix) (cdr prefix) p)
                 (sp-nk-conform (cdr prefix) p)))
   :hints (("Goal" :in-theory (e/d (sp-nk-valid sp-nk-conform) (sp-nk-permits))))
   :rule-classes nil))

(defthm wn-payment
  (let* ((e (car prefix)) (c (cadr e))
         (before (sp-nk-state c (cdr prefix) p))
         (after (sp-nk-state c prefix p))
         (past (wn-latest c (cdr prefix)))
         (charge (sp-action (car past)))
         (prior (sp-nk-state c (cdr past) p)))
    (implies (and (sp-nk-valid prefix p) (consp prefix)
                  (eq (car (sp-action e)) :release))
             (and (consp past) (< (len past) (len prefix))
                  (equal (cadar past) c)
                  (equal (car charge) :evaluate-request)
                  (equal (cadr charge) (cadr (sp-action e)))
                  (equal (caddr charge) (caddr (sp-action e)))
                  (equal (po-c before) (+ 1 (po-c prior)))
                  (equal (po-u before) (+ 1 (po-u prior)))
                  (eq (nk-phase before) :reserved)
                  (eq (nk-phase after) :released)
                  (< 0 (po-u before))
                  (equal (po-u after) (- (po-u before) 1))
                  (equal (po-c after) (po-c before))
                  (<= (po-c before) (nk-b (po-h before) p)))))
  :hints (("Goal"
           :use (wn-permitted wn-release
                 (:instance wn-reservation (c (cadar prefix)) (tr (cdr prefix)))
                 (:instance wn-machine-bound (c (cadar prefix)) (tr (cdr prefix))))
           :expand (len prefix)
           :in-theory (disable sp-nk-permits)))
  :rule-classes nil)

(defthm wn-paid
  (let* ((prefix (nthcdr i tr)) (e (car prefix)) (c (cadr e))
         (before (sp-nk-state c (cdr prefix) p))
         (after (sp-nk-state c prefix p))
         (past (wn-latest c (cdr prefix)))
         (charge (sp-action (car past)))
         (prior (sp-nk-state c (cdr past) p)))
    (implies (and (sp-nk-valid tr p) (consp prefix)
                  (eq (car (sp-action e)) :release))
             (and (consp past) (< (len past) (len prefix))
                  (equal (cadar past) c)
                  (equal (car charge) :evaluate-request)
                  (equal (cadr charge) (cadr (sp-action e)))
                  (equal (caddr charge) (caddr (sp-action e)))
                  (equal (po-c before) (+ 1 (po-c prior)))
                  (equal (po-u before) (+ 1 (po-u prior)))
                  (eq (nk-phase before) :reserved)
                  (eq (nk-phase after) :released)
                  (< 0 (po-u before))
                  (equal (po-u after) (- (po-u before) 1))
                  (equal (po-c after) (po-c before))
                  (<= (po-c before) (nk-b (po-h before) p)))))
  :hints (("Goal" :use (ul-nk-prefix (:instance wn-payment (prefix (nthcdr i tr))))
           :in-theory (theory 'minimal-theory)))
  :rule-classes nil)
