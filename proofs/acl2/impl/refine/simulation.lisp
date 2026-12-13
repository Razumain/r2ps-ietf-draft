;; Proof over arbitrary finite histories. The concrete computation and
;; chronological state threading are independent of the model checker.
(in-package "ACL2")
(include-book "project")

(defun r-initial (st)
  (and (h-state-p st) (not (h-get :runs st)) (not (h-get :sessions st))
       (not (h-get :replay st)) (not (h-get :challenges st))))

(defun r-last-state (initial xs)
  (if (atom xs) initial
    (if (eq (caar xs) :rx) (h-get :post (cadar xs))
      (r-last-state initial (cdr xs)))))

(defun r-concrete (initial xs)
  (if (atom xs) (and (null xs) (r-initial initial))
    (let ((x (car xs)) (st (r-last-state initial (cdr xs))))
      (and (r-concrete initial (cdr xs))
           (case (car x)
             ((:emit :rx) (and (equal x (list (car x) (cadr x))) (r-real (cadr x)) (equal (h-get :pre (cadr x)) st)
                               (or (eq (car x) :rx) (consp (h-get :req (cadr x))))))
             ((:sign-access :extract-device :leak-factor :reveal-session
               :server-control :close) t)
             (otherwise nil))))))

;; Explicitly carry which provider completed a protected signing call.
;; A row is evidence for a typed call, never a secret key or its value.
(defun r-calls (p tr)
  (if (atom tr) nil
    (cons (fp-row p (car tr) (len (cdr tr))) (r-calls p (cdr tr)))))

(defthm r-calls-shaped
  (fp-contract p tr (r-calls p tr))
  :hints (("Goal" :induct (r-calls p tr) :in-theory (e/d (fp-contract) (fp-row)))))

(defun r-schedule (mech e tr)
  (and (sp-shape e)
       (if (equal mech "opaque")
           (or (r-common-window e tr) (r-opaque-window e tr))
         (or (and (r-common-window e tr)
                  (implies (eq (car e) :accept)
                           (r-fresh (cadr e) (nth 4 e) (fi-cache tr))))
             (r-fido-window e tr)))))

(defun r-local-checks (mech block tr)
  (if (atom block) t
    (and (r-schedule mech (car block) (append (cdr block) tr))
         (r-local-checks mech (cdr block) tr))))

(defun r-coupled (mech client c clock xs)
  (if (atom xs) t
    (let ((tr (r-alpha mech client c clock (cdr xs))))
      (and (r-local-checks mech (r-block mech client c clock (car xs) tr) tr)
           (r-coupled mech client c clock (cdr xs))))))

(defun r-valid (mech tr)
  (if (equal mech "opaque") (sp-trace-p tr) (fi-valid tr)))

(local (in-theory (disable r-fido-window r-common-window r-opaque-window
                            sp-shape r-fresh fi-step sp-step-p r-block)))

(defthm r-schedule-step
  (implies (r-schedule mech e tr)
           (if (equal mech "opaque") (sp-step-p e tr) (fi-step e tr)))
  :hints (("Goal" :use (r-common-fido-enabled r-fido-enabled r-opaque-enabled)
           :in-theory (disable r-fido-enabled r-common-fido-enabled r-opaque-enabled)))
  :rule-classes nil)

(local (in-theory (disable r-schedule)))

(defthm r-stuttering-simulation
  (implies (and (r-local-checks mech block tr) (r-valid mech tr))
           (r-valid mech (append block tr)))
  :hints (("Goal" :induct (r-local-checks mech block tr)
           :in-theory (enable sp-trace-p fi-valid))
          ("Subgoal *1/2" :use ((:instance r-schedule-step
                                    (e (car block)) (tr (append (cdr block) tr)))))))

(defthm r-induction
  (implies (r-coupled mech client c clock xs)
           (r-valid mech (r-alpha mech client c clock xs)))
  :hints (("Goal" :induct (r-coupled mech client c clock xs)
           :in-theory (disable r-valid r-local-checks))
          ("Subgoal *1/1" :in-theory (enable r-valid fi-valid sp-trace-p))))

(defun r-trace (initial mech client c clock xs)
  (and (r-concrete initial xs) (sp-client c)
       (or (equal mech "opaque") (equal mech "fido2"))
       (r-coupled mech client c clock xs)))

(defthm r-simulation
  (let ((tr (r-alpha mech client c clock xs)))
    (implies (and (r-trace initial mech client c clock xs) (fp-profile p))
             (if (equal mech "opaque") (sp-trace-p tr)
               (fp-valid p tr (r-calls p tr)))))
  :hints (("Goal" :use r-induction
           :in-theory (e/d (fp-valid) (r-concrete sp-client r-coupled r-induction
                                        sp-trace-p fi-valid r-alpha))))
  :rule-classes nil)
