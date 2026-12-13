; W5.7. Specialized post-snapshot statement for a V1 continuation.
(in-package "ACL2")
(include-book "bound")
(include-book "composition")

; Domain of the passive-snapshot experiment. Installation honesty,
; inventory completeness and interface fidelity are external contracts.
; Program-level checks are restricted to the event projections below.
(defun cp-passive (s d tr xs)
  (and (cp-admitted tr) (cp-snapshot-at s d tr)
       (member-equal (list :install s) (nthcdr (- (len tr) d) tr))
       (eq (car s) :ctx) (sp-honest (cadr s))
       (sp-trace-p xs)
       (not (member-equal '(:server-control :ctx) xs))
       (not (member-equal (list :extract-device (cadr s)) xs))))

; Derivability of the effective inputs in the combined frame supplies
; the information premise of C5. The covered set is computed separately.
(defun cp-joined-supported (s prior tr xs refs)
  (if (atom refs) (null refs)
    (and (ds-check (cp-effective s (car refs)) (cp-joined s prior tr xs))
         (cp-joined-supported s prior tr xs (cdr refs)))))

(in-theory (disable cp-effective cp-joined cp-frame ds-check ds-derives
                    cp-calls sp-trace-p cp-snapshot-at cp-admitted cp-entitled))

(defthm cp-joined-entitlement
  (implies (and (sp-trace-p xs)
                (ds-check (cp-effective s r) (cp-joined s prior tr xs)))
           (member-equal r (cp-entitled s prior tr)))
  :hints (("Goal" :use ((:instance cp-composition (p nil))
                         (:instance ds-iff (x (cp-effective s r))
                                    (frame (cp-joined s prior tr xs))))
           :in-theory (e/d (cp-entitled) (cp-covered ds-all-ready))))
  :rule-classes nil)

(defthm cp-joined-subset
  (implies (and (sp-trace-p xs) (cp-joined-supported s prior tr xs refs))
           (subsetp-equal refs (cp-entitled s prior tr)))
  :hints (("Goal" :induct (cp-joined-supported s prior tr xs refs))
          ("Subgoal *1/2" :use (:instance cp-joined-entitlement (r (car refs)))))
  :rule-classes nil)

(defthm cp-g6-passive
  (implies (and (cp-passive s d tr xs)
                (cp-joined-supported s prior tr xs refs))
           (let ((f (cp-joined s prior tr xs)))
             (and (member-equal (list :oprf-material (car s)) f)
                  (member-equal (list :records (car s) (caddr s)) f)
                  (subsetp-equal refs (cp-entitled s prior tr))
                  (<= (len (cp-distinct refs))
                      (+ (len (cp-distinct prior)) (len (cp-calls s :depwd-op tr)))))))
  :hints (("Goal" :use (cp-joined-subset cp-snapshot-in-history cp-discloses-snapshot
                         (:instance cp-subset-bound (known refs)
                                    (ops (cp-calls s :depwd-op tr))))
           :in-theory (e/d (cp-joined cp-entitled)
                           (cp-covered sp-frame cp-joined-supported))))
  :rule-classes nil)
