;; Relate commit-indexed OA observations to the predicates of G5.ownedRow.
;; The execution labels come from the selected policy state po-i, while the
;; expected owner counts KE3 completions. No matching label is a premise.
(in-package "ACL2")
(include-book "sa-buckets")
(include-book "sa-measured")
(include-book "sa-interval")

(defun sa-start-index (tr p)
  (po-i (oa-state tr p)))
(defun sa-charge-past (s e tr)
  (oa-find s (oa-ticket s e) tr))

(local (in-theory (disable oa-find oa-phase oa-charges oa-success oa-ticket
                           oa-h oa-i oa-reserve oa-release oa-reopen
                           oa-state po-i sa-settlement oa-trace-p)))
(defthm sa-count-from-state
  (implies (oa-conform tr p)
           (equal (sa-start-index tr p) (oa-i tr)))
  :hints (("Goal" :use (:instance oa-counts-agree (s nil)))))
(in-theory (disable sa-start-index))
(defthm sa-past-conforms
  (implies (oa-conform tr p)
           (oa-conform (cdr (oa-find s ticket tr)) p))
  :hints (("Goal" :induct (oa-find s ticket tr)
           :in-theory (enable oa-find oa-conform))))

(defun sa-owned-row (s e tr p)
  (let* ((a (sa-start-index tr p))
         (b (sa-start-index (cons e tr) p))
         (past (sa-charge-past s e tr))
         (id (sa-start-index (cdr past) p)))
    (and (implies (or (oa-reserve e) (oa-reopen e))
                  (and (not (oa-success e)) (equal a (oa-i tr))
                       (equal a b)))
         (implies (or (sa-settlement e) (oa-release e))
                  (and (consp past) (equal (cadar past) (cadr e))
                       (equal id a) (equal id (oa-i tr))
                       (equal b (oa-i (cons e tr)))
                       (equal b (+ id (if (oa-success e) 1 0))))))))

(defthm sa-valid-tail
  (implies (oa-valid s (cons e tr) p) (oa-valid s tr p))
  :hints (("Goal" :in-theory (enable oa-trace-p oa-protocol-p oa-conform))))
(defthm sa-owner-at-commit
  (implies (oa-valid s (cons e tr) p) (sa-owned-row s e tr p))
  :hints (("Goal" :use (sa-owner-motion sa-charge-provenance)
           :expand (oa-valid s (cons e tr) p)
           :in-theory (enable oa-conform)))
  :rule-classes nil)
(defun sa-owned (s tr p)
  (or (atom tr)
      (and (sa-owned-row s (car tr) (cdr tr) p)
           (sa-owned s (cdr tr) p))))
(defthm sa-owners
  (implies (oa-valid s tr p) (sa-owned s tr p))
  :hints (("Goal" :induct (len tr)
           :in-theory (disable oa-valid sa-owned-row))
          (and stable-under-simplificationp '(:use ((:instance sa-owner-at-commit
                                      (e (car tr)) (tr (cdr tr)))
                                (:instance sa-valid-tail
                                      (e (car tr)) (tr (cdr tr))))))))
