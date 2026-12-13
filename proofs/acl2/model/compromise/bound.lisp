; G6a. The C5 boundary requires effective-input authority for every
; distinct record obligation. Only reference accounting is modeled.
(in-package "ACL2")
(include-book "separation")
(include-book "coverage")

(in-theory (disable cp-covered cp-frame cp-effective cp-channel cp-view
                    cp-key cp-alias ds-derives ds-check))

; Record d explicitly by identifying the suffix whose newest event is
; the snapshot. All events through the current prefix u are counted.
(defun cp-snapshot-at (s d tr)
  (if (atom tr) nil
    (or (and (equal d (len (cdr tr))) (equal (car tr) (cp-leak s)))
        (cp-snapshot-at s d (cdr tr)))))

(defthm cp-snapshot-in-history
  (implies (cp-snapshot-at s d tr)
           (and (natp d) (< d (len tr)) (member-equal (cp-leak s) tr)))
  :hints (("Goal" :induct (cp-snapshot-at s d tr)))
  :rule-classes nil)

; Coverage is defined by calls and prior reference identifiers, without
; using either the symbolic proof relation or the decision procedure.
(defun cp-entitled (s prior tr)
  (cp-covered prior (cp-calls s :depwd-op tr)))

(defthm cp-g6a
  (implies (and (cp-admitted tr) (cp-snapshot-at s d tr)
                (ds-derives (cp-effective s r) (cp-frame s prior tr)))
           (member-equal r (cp-entitled s prior tr)))
  :hints (("Goal" :use cp-gap8b-effective))
  :rule-classes nil)

(defthm cp-snapshot-no-increase
  (iff (ds-derives (cp-effective s r) (cp-frame s prior (cons (cp-leak s) tr)))
       (ds-derives (cp-effective s r) (cp-frame s prior tr)))
  :hints (("Goal" :use (cp-gap8b-effective
                         (:instance cp-gap8b-effective (tr (cons (cp-leak s) tr))))))
  :rule-classes nil)

; Identify a corresponding actual output event, including its alias.
(defun cp-release (s r tr)
  (if (atom tr) nil
    (let ((e (car tr)))
      (if (and (eq (car e) :depwd-op) (cp-alias s (cadr e))
               (equal (caddr e) r) (eq (cadddr e) :released))
          tr
        (cp-release s r (cdr tr))))))

(defthm cp-call-occurrence
  (implies (member-equal r (cp-calls s :depwd-op tr))
           (let* ((occ (cp-release s r tr)) (e (car occ)))
             (and (consp occ) (member-equal e tr)
                  (< (len (cdr occ)) (len tr))
                  (equal (car e) :depwd-op) (cp-alias s (cadr e))
                  (equal (caddr e) r) (equal (cadddr e) :released))))
  :hints (("Goal" :induct (cp-release s r tr)))
  :rule-classes nil)

(defthm cp-operation-required
  (implies (and (not (member-equal r prior))
                (ds-derives (cp-effective s r) (cp-frame s prior tr)))
           (and (consp (cp-release s r tr))
                (equal (caddr (car (cp-release s r tr))) r)
                (member-equal r (cp-calls s :depwd-op tr))))
  :hints (("Goal" :use (cp-call-occurrence cp-gap8b-effective)
           :in-theory (disable cp-release cp-calls)))
  :rule-classes nil)

(defthm cp-distinct-operations
  (implies (and (not (equal r v))
                (not (member-equal r prior)) (not (member-equal v prior))
                (ds-derives (cp-effective s r) (cp-frame s prior tr))
                (ds-derives (cp-effective s v) (cp-frame s prior tr)))
           (not (equal (cp-release s r tr) (cp-release s v tr))))
  :hints (("Goal" :use (cp-operation-required
                         (:instance cp-operation-required (r v)))
           :in-theory (disable cp-release cp-calls)))
  :rule-classes nil)

; Any finite list of references supported by the view. Each item must
; have an effective input under the external C5 coverage contract.
(defun cp-supported (s prior tr known)
  (if (atom known) (null known)
    (and (ds-check (cp-effective s (car known)) (cp-frame s prior tr))
         (cp-supported s prior tr (cdr known)))))

(defthm cp-decision-coverage
  (implies (ds-check (cp-effective s r) (cp-frame s prior tr))
           (member-equal r (cp-entitled s prior tr)))
  :hints (("Goal" :use (cp-gap8b-effective
                         (:instance cp-frame-decision (x (cp-effective s r))))))
  :rule-classes nil)

(defthm cp-known-subset
  (implies (cp-supported s prior tr known)
           (subsetp-equal known (cp-entitled s prior tr)))
  :hints (("Goal" :induct (cp-supported s prior tr known)
           :in-theory (disable cp-entitled))
          ("Subgoal *1/2" :use (:instance cp-decision-coverage (r (car known)))))
  :rule-classes nil)

(defthm cp-g6-count
  (implies (and (cp-admitted tr) (cp-snapshot-at s d tr)
                (cp-supported s prior tr known))
           (and (subsetp-equal known (cp-entitled s prior tr))
                (<= (len (cp-distinct known))
                    (+ (len (cp-distinct prior)) (len (cp-calls s :depwd-op tr))))))
  :hints (("Goal" :use (cp-known-subset
                         (:instance cp-subset-bound (ops (cp-calls s :depwd-op tr))))
           :in-theory (disable cp-calls cp-supported cp-admitted cp-snapshot-at)))
  :rule-classes nil)
