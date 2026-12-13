;; GOALS G5o: measured interval cardinality, not a probability theorem.
(in-package "ACL2")
(include-book "../opa-witness")

;; External labels refer to runs of this subject, independently of success.
(defun sa-denied (e allowed)
  (and (oa-success e) (not (member-equal (cadr e) allowed))))

;; Run the inclusive stopping rule on a newest-first path. Other cutoffs
;; and the horizon may have shortened this input already.
(defun sa-hit (tr allowed)
  (and (consp tr)
       (or (sa-denied (car tr) allowed) (sa-hit (cdr tr) allowed))))
(defun sa-measured (tr allowed)
  (if (atom tr) nil
    (let ((past (sa-measured (cdr tr) allowed)))
      (if (sa-hit (cdr tr) allowed) past (cons (car tr) past)))))

(defun sa-authorized-count (tr allowed)
  (if (atom tr) 0
    (+ (if (and (oa-success (car tr)) (member-equal (cadar tr) allowed)) 1 0)
       (sa-authorized-count (cdr tr) allowed))))

;; Derive the last included interval from the completion index. A terminal
;; unauthorized success consumes the old interval. Its fresh successor
;; exists in server state, but is outside the measurement.
(defun sa-last-measured (tr allowed)
  (if (and (consp tr) (sa-denied (car tr) allowed))
      (oa-i (cdr tr))
    (oa-i tr)))

(local (in-theory (disable oa-success)))
(defthm sa-no-hit-preserves
  (implies (not (sa-hit tr allowed))
           (and (equal (oa-i (sa-measured tr allowed)) (oa-i tr))
                (equal (sa-authorized-count (sa-measured tr allowed) allowed)
                       (oa-i tr))))
  :hints (("Goal" :induct (sa-measured tr allowed))))
(defthm sa-j-count
  (let ((m (sa-measured tr allowed)))
    (equal (+ 1 (sa-authorized-count m allowed))
           (+ 1 (sa-last-measured m allowed))))
  :hints (("Goal" :induct (sa-measured tr allowed)
           :in-theory (disable sa-last-measured))
          (and stable-under-simplificationp
               '(:in-theory (enable sa-last-measured))))
  :rule-classes nil)
(defthm sa-j-server-difference
  (let ((m (sa-measured tr allowed)))
    (equal (oa-i m)
           (+ (sa-authorized-count m allowed)
              (if (sa-hit tr allowed) 1 0))))
  :hints (("Goal" :induct (sa-measured tr allowed)))
  :rule-classes nil)

(defthm sa-j-terminal-witness
  (and (equal (sa-measured *oa-account* nil) *oa-success*)
       (equal (sa-measured *oa-account* '(3)) *oa-account*)
       (equal (sa-last-measured *oa-success* nil) 0)
       (equal (oa-i *oa-success*) 1)
       (equal (sa-last-measured *oa-account* '(3)) 1))
  :rule-classes nil)
