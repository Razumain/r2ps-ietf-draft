;; G5o: late observations refer to the original charging interval. The
;; ledger and external (ticket . output) observations are different inputs.
(in-package "ACL2")
(include-book "sa-buckets")
(defun sa-tickets (s a tr)
  (if (atom tr) nil
    (let ((past (sa-tickets s a (cdr tr))))
      (if (and (oa-reserve (car tr)) (equal (oa-i (cdr tr)) a))
          (cons (oa-ticket s (car tr)) past)
        past))))
(defthm sa-ticket-count
  (equal (len (sa-tickets s a tr)) (sa-count-at :c a tr))
  :hints (("Goal" :induct (sa-tickets s a tr))))

;; Check the output of each repeated ticket against the next use. This
;; examines the entire observation stream, not just its counted projection.
(defun sa-consistent (pairs)
  (if (atom pairs) t
    (let ((later (assoc-equal (caar pairs) (cdr pairs))))
      (and (consp (car pairs))
           (or (not later) (equal (car pairs) later))
           (sa-consistent (cdr pairs))))))
(defun sa-delivered (tickets pairs)
  (if (atom pairs) nil
    (let ((tail (sa-delivered tickets (cdr pairs))))
      (if (and (member-equal (caar pairs) tickets)
               (not (member-equal (car pairs) (cdr pairs))))
          (cons (caar pairs) tail)
        tail))))
(defthm sa-delivered-subset
  (subsetp-equal (sa-delivered tickets pairs) tickets)
  :hints (("Goal" :induct (sa-delivered tickets pairs))))
(defthm sa-assoc-member
  (implies (assoc-equal id pairs)
           (member-equal (assoc-equal id pairs) pairs)))
(defthm sa-delivered-implies-seen
  (implies (and (sa-consistent pairs)
                (member-equal id (sa-delivered tickets pairs)))
           (assoc-equal id pairs))
  :hints (("Goal" :induct (sa-delivered tickets pairs))))
(defthm sa-no-duplicate-delivery
  (implies (sa-consistent pairs)
           (no-duplicatesp-equal (sa-delivered tickets pairs)))
  :hints (("Goal" :induct (sa-delivered tickets pairs))
          (and stable-under-simplificationp
               '(:use ((:instance sa-delivered-implies-seen
                                 (id (caar pairs)) (pairs (cdr pairs)))
                       (:instance sa-assoc-member (id (caar pairs))
                                 (pairs (cdr pairs))))))))
(defthm sa-delivery-bound
  (implies (sa-consistent pairs)
           (<= (len (sa-delivered (sa-tickets s a tr) pairs))
               (sa-count-at :c a tr)))
  :hints (("Goal" :use ((:instance oa-injection-count
                      (a (sa-delivered (sa-tickets s a tr) pairs))
                      (b (sa-tickets s a tr))))))
  :rule-classes nil)
;; This bound counts only associated releases. ex-paid-prefix separately
;; detects observations that lack a prior or simultaneous charge.
(defthm sa-delayed-prefix
  (let ((pre (nthcdr j tr)))
    (implies (and (oa-valid s tr p) (natp a) (<= a (oa-i pre))
                  (sa-consistent pairs))
             (and (<= (len (sa-delivered (sa-tickets s a pre) pairs))
                      (sa-count-at :c a pre))
                  (<= (sa-count-at :c a pre) (po-b (sa-count-at :h a pre) p)))))
  :hints (("Goal" :use (sa-all-intervals-at-prefix
                         (:instance sa-delivery-bound (tr (nthcdr j tr))))
           :in-theory (disable oa-valid oa-i sa-consistent sa-delivered
                               sa-count-at sa-tickets)))
  :rule-classes nil)
(defthm sa-pair-witness
  (let* ((tickets (sa-tickets *oa-s* 0 *oa-account*))
         (x (car tickets)) (y (cadr tickets))
         (one (cons x :same)) (two (cons y :same))
         (stream (list one two one)))
    (and (sa-consistent stream)
         (equal (len (sa-delivered tickets stream)) 2)
         (not (sa-delivered (sa-tickets *oa-s* 1 *oa-account*) stream))
         (not (sa-consistent (cons (cons x :different) stream)))))
  :rule-classes nil)
