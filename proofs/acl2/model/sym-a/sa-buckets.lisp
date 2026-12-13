;; GOALS G5o: all charging intervals of one subject and generation.
(in-package "ACL2")
(include-book "sa-ownership")

;; Scan the entire trace for contributions. Count each first release once.
;; Redelivery, even after closure, is a reference to the original output.
;; sa-charge-provenance identifies the reserve owner on each release.
(defun sa-count-at (kind a tr)
  (if (atom tr) 0
    (+ (if (and (equal (oa-i (cdr tr)) a)
                (case kind
                  (:r (oa-release (car tr)))
                  (:c (oa-reserve (car tr)))
                  (:h (oa-reopen (car tr)))))
           1 0)
       (sa-count-at kind a (cdr tr)))))

(local (in-theory (enable oa-i oa-h oa-charges oa-releases oa-release
                          oa-success oa-reserve oa-reopen)))
(defthm sa-no-future
  (implies (and (natp a) (< (oa-i tr) a))
           (equal (sa-count-at kind a tr) 0))
  :hints (("Goal" :induct (len tr))))
(defthm sa-active-counts
  (let ((a (oa-i tr)))
    (and (equal (sa-count-at :r a tr) (len (oa-releases s tr)))
         (equal (sa-count-at :c a tr) (len (oa-charges s tr)))
         (equal (sa-count-at :h a tr) (oa-h tr))))
  :hints (("Goal" :induct (len tr) :in-theory (disable oa-ticket)))
  :rule-classes nil)

;; The closed row is frozen at the prefix before its closing KE3.
(defun sa-cut (a tr)
  (if (or (atom tr) (<= (oa-i tr) a)) tr
    (sa-cut a (cdr tr))))
(defthm sa-cut-owner
  (implies (and (natp a) (<= a (oa-i tr)))
           (equal (oa-i (sa-cut a tr)) a))
  :hints (("Goal" :induct (sa-cut a tr))))
(defthm sa-cut-stable
  (implies (natp a)
           (equal (sa-count-at kind a (sa-cut a tr)) (sa-count-at kind a tr)))
  :hints (("Goal" :induct (sa-cut a tr))))
(defthm sa-cut-valid
  (implies (oa-all s tr p) (oa-row s (sa-cut a tr) p))
  :hints (("Goal" :induct (sa-cut a tr)
           :in-theory (e/d (oa-all) (oa-row oa-success oa-i)))))
(defthm sa-cut-accounting
  (implies (and (oa-all s tr p) (natp a) (<= a (oa-i tr)))
           (and (<= (sa-count-at :r a tr) (sa-count-at :c a tr))
                (<= (sa-count-at :c a tr) (po-b (sa-count-at :h a tr) p))))
  :hints (("Goal" :use (sa-cut-valid
                         (:instance sa-active-counts (tr (sa-cut a tr))))
           :in-theory (e/d (oa-row)
                (oa-all sa-cut-valid oa-charges oa-releases oa-injective
                 oa-i oa-h sa-count-at sa-cut))))
  :rule-classes nil)
(defthm sa-all-prefix
  (implies (oa-all s tr p) (oa-all s (nthcdr j tr) p))
  :hints (("Goal" :induct (nthcdr j tr))))
(defthm sa-all-intervals-at-prefix
  (let ((pre (nthcdr j tr)))
    (implies (and (oa-valid s tr p) (natp a) (<= a (oa-i pre)))
             (and (<= (sa-count-at :r a pre) (sa-count-at :c a pre))
                  (<= (sa-count-at :c a pre) (po-b (sa-count-at :h a pre) p)))))
  :hints (("Goal" :use (oa-g5o (:instance sa-cut-accounting (tr (nthcdr j tr))))
           :in-theory (disable oa-valid oa-history oa-i sa-count-at oa-row)))
  :rule-classes nil)
