; W4.9 provisional defensive slice, GOALS b7ae03c G5o.
(in-package "ACL2")
(include-book "../spike/policy")
(include-book "opa-interface")

; Abstract only the protocol actions that affect the pkg9 machine.
; Commit evidence in field 3 is established by the surrounding contracts.
(defun oa-op (e)
  (cond ((oa-reserve e) :evaluate-request)
        ((oa-release e) :release)
        ((oa-success e) :success)
        ((eq (car e) :ke3) :fail)
        ((oa-reopen e) (car e))
        ((eq (car e) :settle-other) :cancel)
        ((member-eq (car e) '(:expire :cancel)) (car e))
        (t nil)))
(defun oa-action (e)
  (and (oa-op e) (list (oa-op e) (caddr e) (cadr e) t)))

; The core may filter admission. Mandatory consequences of an already
; committed decision, in particular successful completion, are structural.
(defmacro oa-policy-def (statefn permits conform valid step admit filter)
  `(progn
     (defun ,statefn (tr p)
       (if (atom tr) (po-init)
         (let ((a (oa-action (car tr))) (s (,statefn (cdr tr) p)))
           (if a (,step a s p) s))))
     (defun ,permits (e tr p)
       (and (or (not (or (oa-reserve e) (oa-reopen e)
                         (eq (car e) :registration-evaluate)))
                (,filter e tr p))
            (or (not (oa-action e))
                (,admit (oa-action e) (,statefn tr p) p))))
     (defun ,conform (tr p)
       (if (atom tr) t
         (and (,permits (car tr) (cdr tr) p)
              (,conform (cdr tr) p))))
     (defun ,valid (s tr p)
       (and (oa-trace-p s tr) (,conform tr p)))))
(oa-policy-def oa-state oa-permits oa-conform oa-valid po-step po-admit sp-filter)
(oa-policy-def oa-nk-state oa-nk-permits oa-nk-conform oa-nk-valid nk-step nk-admit sp-allow)

(defthm oa-state-ok
  (po-ok (oa-state tr p) p)
  :hints (("Goal" :induct (oa-state tr p)
           :in-theory (disable po-init po-step po-ok oa-action))
          ("Subgoal *1/1" :use po-start)))

(defthm oa-policy-budget
  (<= (po-c (oa-state tr p)) (po-b (po-h (oa-state tr p)) p))
  :hints (("Goal" :use oa-state-ok :in-theory (e/d (po-ok) (oa-state-ok))))
  :rule-classes nil)

(defthm oa-action-facts
  (and (iff (eq (car (oa-action e)) :success) (oa-success e))
       (iff (eq (car (oa-action e)) :evaluate-request) (oa-reserve e))
       (iff (po-reopen (oa-action e)) (oa-reopen e)))
  :hints (("Goal" :in-theory (enable oa-success oa-reserve oa-release))))

(defthm oa-step-counts
  (implies (oa-permits e tr p)
           (let* ((x (oa-state tr p)) (y (oa-state (cons e tr) p)))
             (and (equal (po-c y)
                         (if (oa-success e) 0
                           (+ (po-c x) (if (oa-reserve e) 1 0))))
                  (equal (po-h y)
                         (if (oa-success e) 0
                           (+ (po-h x) (if (oa-reopen e) 1 0))))
                  (equal (po-i y) (+ (po-i x) (if (oa-success e) 1 0))))))
  :hints (("Goal" :use ((:instance po-accounting
                           (e (oa-action e)) (s (oa-state tr p)))
                        (:instance oa-action-facts)
                        oa-state-ok)
           :in-theory (e/d (po-ok po-shape)
                           (oa-state-ok oa-action oa-action-facts oa-reopen
                            po-step po-reopen))))
  :rule-classes nil)

; The ledger is computed independently of po-c. Relate counts by
; induction on committed actions instead of defining one as the other.
(in-theory (disable oa-reopen oa-action oa-permits oa-state po-h po-i po-c))
(defthm oa-counts-agree
  (implies (oa-conform tr p)
           (and (equal (len (oa-charges s tr)) (po-c (oa-state tr p)))
                (equal (oa-h tr) (po-h (oa-state tr p)))
                (equal (oa-i tr) (po-i (oa-state tr p)))))
  :hints (("Goal" :induct (oa-conform tr p))
          ("Subgoal *1/2" :use ((:instance oa-step-counts (e (car tr)) (tr (cdr tr)))))
          ("Subgoal *1/1" :in-theory (enable oa-state po-h po-i po-c)))
  :rule-classes nil)
