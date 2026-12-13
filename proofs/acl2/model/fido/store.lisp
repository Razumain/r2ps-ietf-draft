; PI-F1 challenge store projected onto a single fresh challenge identifier.
; The head is the newest linearized operation. A nil entry is a stutter.
; As in pkg10, the caller orders deadline events and supplies verified,
; matched evidence for acceptance or an authenticated bound failure.
(in-package "ACL2")

(include-book "../../policy/pkg10/challenge")

(defun fi-state (ch log)
  (if (atom log)
      :fresh
    (cdr (pf-sel-step ch (fi-state ch (cdr log)) (car log)))))

; Count the actual acceptance pulses, including the newest transition.
(defun fi-consumed-count (ch log)
  (if (atom log)
      0
    (let ((out (pf-sel-step ch (fi-state ch (cdr log)) (car log))))
      (+ (if (car out) 1 0)
         (fi-consumed-count ch (cdr log))))))

(local
 (defthm fi-pulse-balance
   (let ((out (pf-sel-step ch st e)))
     (equal (+ (if (car out) 1 0) (if (eq st :consumed) 1 0))
            (if (eq (cdr out) :consumed) 1 0)))
   :rule-classes nil))

(defthm fi-consumed-count-state
  (equal (fi-consumed-count ch log)
         (if (eq (fi-state ch log) :consumed) 1 0))
  :hints (("Goal" :induct (fi-state ch log)
                  :in-theory (disable pf-sel-step))
          ("Subgoal *1/2" :use (:instance fi-pulse-balance
                                          (st (fi-state ch (cdr log)))
                                          (e (car log)))))
  :rule-classes nil)

(defthm fi-consumed-count-once
  (<= (fi-consumed-count ch log) 1)
  :hints (("Goal" :use fi-consumed-count-state))
  :rule-classes :linear)

(defthm fi-state-terminal-absorbing
  (implies (pf-terminal (fi-state ch log))
           (equal (fi-state ch (cons e log)) (fi-state ch log))))

(defthm fi-fresh-issues
  (implies (eq (fi-state ch log) :fresh)
           (equal (fi-state ch (cons (list :issue ch t) log)) :live)))

(defthm fi-live-consumes
  (implies (eq (fi-state ch log) :live)
           (equal (fi-state ch (cons (list :accept ch t) log)) :consumed)))

(defthm fi-bound-invalidates
  (implies (eq (fi-state ch log) :live)
           (equal (fi-state ch (cons (list :fail-bound ch t) log)) :invalid)))

(defthm fi-expire-invalidates
  (implies (eq (fi-state ch log) :live)
           (equal (fi-state ch (cons (list :expire ch t) log)) :expired)))

(defthm fi-cancel-invalidates
  (implies (eq (fi-state ch log) :live)
           (equal (fi-state ch (cons (list :cancel ch t) log)) :cancelled)))

(defthm fi-unrelated-preserves
  (implies (not (equal ch (cadr e)))
           (and (equal (fi-state ch (cons e log)) (fi-state ch log))
                (equal (fi-consumed-count ch (cons e log))
                       (fi-consumed-count ch log)))))

(defthm fi-stutter
  (and (equal (fi-state ch (cons nil log)) (fi-state ch log))
       (equal (fi-consumed-count ch (cons nil log))
              (fi-consumed-count ch log))))
