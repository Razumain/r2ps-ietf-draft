; W4.1. PI-F1 and G5f server evidence for arbitrary interleavings.
(in-package "ACL2")
(include-book "transition")
(include-book "count")
(in-theory (disable fi-step fi-ch fi-run fi-created fi-authenticated
                    fi-armed fi-auth-count fi-session-count fi-consumed-count))

(defthm fi-success-live
  (implies (fi-finish-ok e tr)
           (equal (fi-state (fi-ch e) (fi-log tr)) :live))
  :hints (("Goal" :in-theory (enable fi-finish-ok fi-bound fi-matches))))

(defthm fi-step-armed
  (implies (fi-step e tr)
           (fi-armed e tr))
  :hints (("Goal" :in-theory (enable fi-armed))))
(defthm fi-valid-guarded
  (implies (fi-valid tr) (fi-guarded tr))
  :hints (("Goal" :induct (fi-valid tr))))

(defthm fi-log-head
  (equal (fi-log (cons e tr)) (cons (fi-op e) (fi-log tr)))
  :hints (("Goal" :in-theory (enable fi-log))))

(defthm fi-consumption
  (implies (and (fi-step e tr) (fi-authenticated e))
           (and (equal (fi-state (fi-ch e) (fi-log tr)) :live)
                (equal (fi-state (fi-ch e) (fi-log (cons e tr))) :consumed)
                (not (fi-slot (cadr e) (cons e tr)))))
  :hints (("Goal" :in-theory (e/d (fi-slot fi-created fi-authenticated fi-step)
                                    (fi-slot-cleared))))
  :rule-classes nil)

(defthm fi-terminal-step
  (implies (pf-terminal (fi-state ch (fi-log tr)))
           (equal (fi-state ch (fi-log (cons e tr)))
                  (fi-state ch (fi-log tr))))
  :hints (("Goal" :in-theory (disable fi-op pf-terminal))))

(defthm fi-terminal-prefix
  (implies (and (sp-occurs occ tr) (pf-terminal (fi-state ch (fi-log occ))))
           (equal (fi-state ch (fi-log tr)) (fi-state ch (fi-log occ))))
  :hints (("Goal" :induct (sp-occurs occ tr)
           :in-theory (e/d (sp-occurs) (pf-terminal)))
          (and stable-under-simplificationp
               '(:use ((:instance fi-terminal-step (e (car tr)) (tr (cdr tr)))))))
  :rule-classes nil)

(defthm fi-g5f-server
  (implies (fi-valid tr)
           (and (equal (fi-auth-count ch tr)
                       (if (eq (fi-state ch (fi-log tr)) :consumed) 1 0))
                (<= (fi-auth-count ch tr) 1)
                (<= (fi-session-count ch tr) 1)))
  :hints (("Goal" :use fi-single-use :in-theory (disable fi-guarded fi-valid)))
  :rule-classes nil)

(defthm fi-step-termination
  (implies (and (fi-step e tr)
                (member-eq (car e) '(:fi-fail :fi-cancel :fi-expire)))
           (and (equal (fi-state (caddr e) (fi-log (cons e tr)))
                       (case (car e) (:fi-fail :invalid)
                             (:fi-cancel :cancelled) (otherwise :expired)))
                (not (fi-slot (cadr e) (cons e tr)))))
  :hints (("Goal" :in-theory (enable fi-step fi-authenticated fi-created
                                      fi-failure-ok fi-bound fi-matches fi-slot)))
  :rule-classes nil)

(defthm fi-issued-live
  (implies (and (fi-step e tr) (eq (car e) :fi-issue))
           (and (equal (fi-state (caddr e) (fi-log tr)) :fresh)
                (equal (fi-state (caddr e) (fi-log (cons e tr))) :live)))
  :hints (("Goal" :in-theory (enable fi-step fi-created fi-authenticated fi-issue-ok)))
  :rule-classes nil)

; Recover the consumed state of an actual earlier authentication at any
; later prefix, even if admission was refused or the session has ended.
(defthm fi-auth-stays-consumed
  (implies (and (fi-valid tr) (sp-occurs occ tr)
                (fi-authenticated (car occ)))
           (equal (fi-state (fi-ch (car occ)) (fi-log tr)) :consumed))
  :hints (("Goal" :use (fi-at-occurrence
                         (:instance fi-consumption (e (car occ)) (tr (cdr occ)))
                         (:instance fi-terminal-prefix (ch (fi-ch (car occ)))))
           :in-theory (disable fi-valid sp-occurs fi-op fi-log-head)))
  :rule-classes nil)

(defthm fi-g5f-distinct
  (implies (and (fi-valid tr) (fi-step e tr) (fi-authenticated e)
                (sp-occurs occ tr) (fi-authenticated (car occ)))
           (not (equal (fi-ch e) (fi-ch (car occ)))))
  :hints (("Goal" :use (fi-auth-stays-consumed fi-consumption)
           :in-theory (disable fi-valid sp-occurs fi-op fi-log-head)))
  :rule-classes nil)
