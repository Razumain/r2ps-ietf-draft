; R2PS pkg10. GOALS.md at a1137cc, PI-1, PI-6, PI-F1 and G5 scope.
; Companion accounting clauses PI-2, PI-3, PI-4, PI-O1 are in pkg9.
; Project the store onto any one fresh ceremony identifier. Events are
; (kind id policy-input). :expire is the A5 deadline, ordered before any
; operation at that instant. :accept denotes verified, matched evidence.
; :fail-bound already includes outer authentication and a pending match.
(in-package "ACL2")

(encapsulate
 (((pf-filter * *) => *))
 (local (defun pf-filter (e st) (declare (ignore e st)) t))
 (defthm pf-filter-boolean (booleanp (pf-filter e st))
   :rule-classes :type-prescription))

(defun pf-terminal (st)
  (if (member-eq st '(:consumed :invalid :cancelled :expired)) t nil))

; One transition is one linearization point. The output pulse marks
; authentication acceptance. Subsequent session admission is independent.
(defun pf-transition (id st e allow)
  (cond ((not (equal id (cadr e))) (cons nil st))
        ((and (eq st :fresh) (eq (car e) :issue) allow)
         (cons nil :live))
        ((not (eq st :live)) (cons nil st))
        ((and (eq (car e) :accept) allow) (cons t :consumed))
        ((eq (car e) :fail-bound) (cons nil :invalid))
        ((eq (car e) :cancel) (cons nil :cancelled))
        ((eq (car e) :expire) (cons nil :expired))
        (t (cons nil st))))

(defmacro pf-machine (filter step count)
  `(progn
     (defun ,step (id st e)
       (pf-transition id st e (,filter e st)))
     (defun ,count (id st xs)
       (if (atom xs) 0
         (let ((out (,step id st (car xs))))
           (+ (if (car out) 1 0) (,count id (cdr out) (cdr xs))))))))

(pf-machine pf-filter pf-step pf-count)

(defthm pf-terminal-absorbing
  (implies (pf-terminal st)
           (equal (pf-step id st e) (cons nil st))))

(defthm pf-after-terminal
  (implies (pf-terminal st)
           (equal (pf-count id st xs) 0))
  :hints (("Goal" :in-theory (disable pf-terminal pf-step))))

(defthm pf-bound-failure-independent
  (equal (pf-step id :live (list :fail-bound id input))
         (cons nil :invalid)))

(defthm pf-unmatched-preserves
  (implies (not (equal id (cadr e)))
           (equal (pf-step id st e) (cons nil st))))

(defthm pf-expiry-and-cancellation
  (and (equal (pf-step id :live (list :expire id input)) (cons nil :expired))
       (equal (pf-step id :live (list :cancel id input)) (cons nil :cancelled))))

(defthm pf-accept-requires-live-match-and-consumes
  (implies (car (pf-step id st e))
           (and (equal (cadr e) id) (equal (car e) :accept)
                (equal st :live) (pf-filter e st)
                (equal (cdr (pf-step id st e)) :consumed)))
  :rule-classes nil)

(defthm pf-once
  (<= (pf-count id st xs) 1)
  :hints (("Goal" :induct (pf-count id st xs)))
  :rule-classes nil)

(defthm pf-no-second-atomic-accept
  (implies (car (pf-step id st e))
           (not (car (pf-step id (cdr (pf-step id st e)) other))))
  :rule-classes nil)

(defun pf-open (e st) (declare (ignore e st)) t)
(defun pf-select (e st) (declare (ignore st)) (if (caddr e) t nil))

(defmacro pf-witness (filter step count once terminal)
  `(progn
     (pf-machine ,filter ,step ,count)
     (defthm ,once (<= (,count id st xs) 1)
       :hints (("Goal" :use
                (:functional-instance pf-once (pf-filter ,filter)
                  (pf-step ,step) (pf-count ,count))
                :expand (,count id st xs)))
       :rule-classes nil)
     (defthm ,terminal
       (implies (pf-terminal st) (equal (,count id st xs) 0))
       :hints (("Goal" :use
                (:functional-instance pf-after-terminal (pf-filter ,filter)
                  (pf-step ,step) (pf-count ,count)))))))

(pf-witness pf-open pf-open-step pf-open-count pf-open-once pf-open-terminal)
(pf-witness pf-select pf-sel-step pf-sel-count pf-sel-once pf-sel-terminal)

(assert-event
 (let ((xs '((:issue a t) (:accept b t) (:accept a nil)
             (:fail-bound a nil) (:issue a t) (:accept a t))))
   (and (equal (pf-open-count 'a :fresh xs) 1)
        (equal (pf-sel-count 'a :fresh xs) 0)
        (equal (pf-sel-count 'a :fresh '((:issue a t) (:accept a t))) 1))))
