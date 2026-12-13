;; Combine the option C observation stream with derived intervals.
(in-package "ACL2")
(include-book "sa-adapter")
(include-book "ex-cutoff")

(local (in-theory (disable ex-snapshot-class oa-key oa-id oa-subject)))
(defthm sa-passive-index
  (equal (oa-i (ex-project s tr)) (oa-i tr))
  :hints (("Goal" :induct (ex-project s tr)
           :in-theory (enable oa-i oa-success oa-exposure))))
(defthm sa-passive-count
  (equal (sa-count-at kind a (ex-project s tr)) (sa-count-at kind a tr))
  :hints (("Goal" :induct (ex-project s tr)
           :in-theory (enable oa-i oa-success oa-exposure oa-reserve
                              oa-release oa-reopen))))

;; No G5p admissibility premise on either accounting statement.
(defthm sa-extended-accounting
  (let ((pre (nthcdr j tr)))
    (implies (and (oa-valid s (ex-project s tr) p)
                  (natp a) (<= a (oa-i pre)))
             (and (<= (sa-count-at :r a pre) (sa-count-at :c a pre))
                  (<= (sa-count-at :c a pre) (po-b (sa-count-at :h a pre) p)))))
  :hints (("Goal" :use ((:instance sa-all-intervals-at-prefix (tr (ex-project s tr))))
           :in-theory (disable sa-count-at oa-valid oa-i ex-project)))
  :rule-classes nil)

;; An unauthorized completion and any other cutoff are both inclusive.
;; First restrict to the externally measured horizon and the first other
;; stop, then retain through the first unauthorized completion in that cut.
(defun sa-window (s tr observations other-stops allowed)
  (sa-measured (ex-measured s tr observations other-stops) allowed))

(defthm sa-window-count
  (let ((m (sa-window s tr observations other-stops allowed)))
    (and (equal (+ 1 (sa-authorized-count m allowed))
                (+ 1 (sa-last-measured m allowed)))
         (equal (oa-i m)
                (+ (sa-authorized-count m allowed)
                   (if (sa-hit (ex-measured s tr observations other-stops) allowed)
                       1 0)))))
  :hints (("Goal" :use ((:instance sa-j-count
                             (tr (ex-measured s tr observations other-stops)))
                        (:instance sa-j-server-difference
                             (tr (ex-measured s tr observations other-stops))))
           :in-theory (disable sa-measured sa-last-measured sa-authorized-count
                               sa-hit ex-measured oa-i)))
  :rule-classes nil)

;; Nonempty histories: a record-only disclosure precedes a later login.
;; The measured cut ends, whereas G5o still includes the next charge.
(defconst *sa-record* (list :db-leak nil (list :record-ref (nth 5 *oa-s*))))
(defconst *sa-early* (cons *sa-record* *oa-admin*))
(defconst *sa-later* (oa-respond 3 1 *sa-early*))
(defthm sa-disclosure-witness
  (and (oa-nk-valid *oa-s* (ex-project *oa-s* *sa-later*) *oa-p*)
       (equal (sa-window *oa-s* *sa-later* nil nil '(3)) *sa-early*)
       (equal (sa-count-at :c 0 *sa-early*) 2)
       (equal (sa-count-at :c 0 *sa-later*) 3)
       (equal (sa-count-at :r 0 *sa-later*) 3)
       (equal (sa-count-at :h 0 *sa-later*) 1))
  :rule-classes nil)
