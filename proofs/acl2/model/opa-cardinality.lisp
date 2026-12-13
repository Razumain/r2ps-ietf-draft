; W4.9 provisional defensive slice, GOALS b7ae03c G5o.
; Generic finite injection lemma. Lists hold occurrence identifiers.
(in-package "ACL2")
(defthm oa-member-subset
  (implies (and (member-equal x a) (subsetp-equal a b))
           (member-equal x b)))
(defthm oa-subset-more
  (implies (subsetp-equal a b) (subsetp-equal a (cons x b))))
(defthm oa-member-remove
  (iff (member-equal y (remove-equal x a))
       (and (not (equal x y)) (member-equal y a))))
(defthm oa-remove-absent
  (implies (and (not (member-equal x a)) (subsetp-equal a b))
           (subsetp-equal a (remove-equal x b))))
(defthm oa-remove-shorter
  (implies (member-equal x b)
           (< (len (remove-equal x b)) (len b)))
  :rule-classes :linear)
(defun oa-consume (a b)
  (if (atom a) b
    (oa-consume (cdr a) (remove-equal (car a) b))))
(defthm oa-injection-count
  (implies (and (no-duplicatesp-equal a) (subsetp-equal a b))
           (<= (len a) (len b)))
  :hints (("Goal" :induct (oa-consume a b)))
  :rule-classes nil)
