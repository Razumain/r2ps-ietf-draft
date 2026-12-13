; G5f server-side, GOALS L763. Count actual trace observations,
; including successful factors which do not lead to an admission.
(in-package "ACL2")
(include-book "events")

(defun fi-auth-count (ch tr)
  (if (atom tr) 0
    (+ (if (and (fi-authenticated (car tr)) (equal (fi-ch (car tr)) ch)) 1 0)
       (fi-auth-count ch (cdr tr)))))
(defun fi-session-count (ch tr)
  (if (atom tr) 0
    (+ (if (and (fi-created (car tr)) (equal (fi-ch (car tr)) ch)) 1 0)
       (fi-session-count ch (cdr tr)))))

(defthm fi-admissions-bounded-by-factors
  (<= (fi-session-count ch tr) (fi-auth-count ch tr))
  :hints (("Goal" :induct (fi-session-count ch tr)
           :in-theory (disable fi-created fi-ch)))
  :rule-classes :linear)

; A local premise only. No count bound or history freshness test.
(defun fi-armed (e tr)
  (implies (fi-authenticated e)
           (equal (fi-state (fi-ch e) (fi-log tr)) :live)))
(defun fi-guarded (tr)
  (if (atom tr) t
    (and (fi-armed (car tr) (cdr tr)) (fi-guarded (cdr tr)))))

(defthm fi-actual-pulse
  (implies (fi-armed e tr)
           (equal (car (pf-sel-step ch (fi-state ch (fi-log tr)) (fi-op e)))
                  (and (fi-authenticated e) (equal (fi-ch e) ch))))
  :hints (("Goal" :in-theory (disable fi-created fi-ch fi-state fi-log))))

(defthm fi-counts-agree
  (implies (fi-guarded tr)
           (equal (fi-auth-count ch tr)
                  (fi-consumed-count ch (fi-log tr))))
  :hints (("Goal" :induct (fi-auth-count ch tr)
           :in-theory (disable fi-armed pf-sel-step fi-op fi-authenticated fi-ch)))
  :rule-classes nil)

(defthm fi-single-use
  (implies (fi-guarded tr)
           (and (equal (fi-auth-count ch tr)
                       (if (eq (fi-state ch (fi-log tr)) :consumed) 1 0))
                (<= (fi-auth-count ch tr) 1)
                (<= (fi-session-count ch tr) 1)))
  :hints (("Goal" :use (fi-counts-agree
                        (:instance fi-consumed-count-state (log (fi-log tr))))
           :in-theory (disable fi-guarded fi-auth-count fi-session-count
                               fi-state fi-log fi-consumed-count)))
  :rule-classes nil)
