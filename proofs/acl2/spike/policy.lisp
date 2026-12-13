; W3.2 slice only. GOALS 61b1cd6, PI-1 through PI-7 as applicable.
; Project each client's accounting events onto the pkg9 interface. Only
; the verified establishment event submits a success. No installations.
(in-package "ACL2")
(include-book "../policy/pkg9/opaque")
(include-book "observations")

(defun sp-action (e)
  (case (car e)
    (:account (caddr e))
    (:establish (nth 5 e))
    (otherwise nil)))
(defun sp-log (c tr)
  (if (atom tr) nil
    (let ((a (sp-action (car tr))) (xs (sp-log c (cdr tr))))
      (if (and (equal c (cadar tr)) a) (append xs (list a)) xs))))

; The core is a filter only. It can refuse policy-governed operations.
; Generation stability, atomicity and irrevocable closure are structural.
(encapsulate
 (((sp-filter * * *) => *))
 (local (defun sp-filter (e tr p) (declare (ignore e tr p)) t))
 (defthm sp-filter-bool (booleanp (sp-filter e tr p))
   :rule-classes :type-prescription))

(defmacro sp-policy-def (statefn permits conform step admit filter)
  `(progn
     (defun ,statefn (c tr p)
       (if (atom tr) (po-init)
         (let* ((e (car tr)) (s (,statefn c (cdr tr) p)) (a (sp-action e)))
           (if (and (equal c (cadr e)) a) (,step a s p) s))))
     (defun ,permits (e tr p)
       (and (or (not (member-eq (car e) '(:request :establish :accept :account)))
                (,filter e tr p))
            (or (not (sp-action e))
                (,admit (sp-action e) (,statefn (cadr e) tr p) p))))
     (defun ,conform (tr p)
       (if (atom tr) t
         (and (,permits (car tr) (cdr tr) p) (,conform (cdr tr) p))))))

(sp-policy-def sp-state sp-permits sp-conform po-step po-admit sp-filter)
(defun sp-allow (e tr p) (declare (ignore e tr p)) t)
(sp-policy-def sp-nk-state sp-nk-permits sp-nk-conform nk-step nk-admit sp-allow)

(defthm sp-state-invariant
  (po-ok (sp-state c tr p) p)
  :hints (("Goal" :induct (sp-state c tr p)
           :in-theory (disable po-init po-step po-ok sp-action))
          ("Subgoal *1/1" :use po-start)))
(defthm sp-interval-bound
  (po-ends (po-run (sp-log c tr) (po-init) p) p)
  :hints (("Goal" :use ((:instance po-endpoints (xs (sp-log c tr))))))
  :rule-classes nil)
(defthm sp-nk-interval-bound
  (nk-ends (nk-run (sp-log c tr) (po-init) p) p)
  :hints (("Goal" :use ((:instance nk-every-interval (xs (sp-log c tr))))))
  :rule-classes nil)

; A positive match is a contract observation on an admitted release.
; No credential values, guessing algorithm or probability model.
(defthm sp-paid-release
  (implies (and (sp-release-match e) (sp-permits e tr p))
           (let* ((c (cadr e)) (s (sp-state c tr p))
                  (next (sp-state c (cons e tr) p)))
             (and (< 0 (po-u s))
                  (equal (po-u next) (- (po-u s) 1))
                  (equal (po-c next) (po-c s))
                  (<= (po-c s) (po-b (po-h s) p)))))
  :hints (("Goal"
           :use ((:instance po-accounting (s (sp-state (cadr e) tr p))
                            (e (sp-action e)))
                 (:instance sp-state-invariant (c (cadr e))))
           :in-theory (e/d (po-ok po-shape) (sp-state-invariant))))
  :rule-classes nil)

(defthm sp-nk-paid-release
  (implies (and (sp-release-match e) (sp-nk-permits e tr p))
           (let* ((c (cadr e)) (s (sp-nk-state c tr p))
                  (next (sp-nk-state c (cons e tr) p)))
             (and (< 0 (po-u s))
                  (equal (po-u next) (- (po-u s) 1))
                  (equal (po-c next) (po-c s))
                  (<= (po-c s) (nk-b (po-h s) p)))))
  :hints (("Goal"
           :use ((:functional-instance sp-paid-release
                  (po-b nk-b) (po-admit nk-admit) (po-update nk-update)
                  (po-aux-ok nk-aux-ok) (po-step nk-step)
                  (sp-state sp-nk-state) (sp-filter sp-allow)
                  (sp-permits sp-nk-permits)))
           :in-theory (enable po-shape)
           :expand ((sp-nk-state c tr p) (nk-step e s p))))
  :rule-classes nil)
