; G5 option C. Retain the :db-leak event and its (OPRF, record)
; payload. NIL denotes an absent component. References are canonical
; object names, so equal seed names may affect more than one subject.
(in-package "ACL2")
(include-book "../opa-g5o")

(defun ex-snapshot-class (s e)
  (and (eq (car e) :db-leak)
       (let ((oprf (or (equal (cadr e) (list :seed-ref (car s)))
                        (equal (cadr e) (oa-key s))))
             (record (equal (caddr e) (list :record-ref (nth 5 s)))))
         (cond ((and oprf record) :combined)
               (oprf :oprf)
               (record :records)
               (t nil)))))

(defthm ex-snapshot-classes
  (and (equal (ex-snapshot-class s (list :db-leak nil (list :record-ref (nth 5 s))))
              :records)
       (equal (ex-snapshot-class s (list :db-leak (list :seed-ref (car s)) nil))
              :oprf)
       (equal (ex-snapshot-class s (list :db-leak (oa-key s) nil))
              :oprf)
       (equal (ex-snapshot-class s (oa-exposure s)) :combined)
       (equal (ex-snapshot-class s (list :db-leak (oa-key s) (list :record-ref (nth 5 s))))
              :combined))
  :hints (("Goal" :in-theory (enable oa-key)))
  :rule-classes nil)

(defthm ex-same-seed-affects-other-subject
  (implies (equal (car s) (car other))
           (equal (ex-snapshot-class other (list :db-leak (list :seed-ref (car s)) nil))
                  :oprf))
  :hints (("Goal" :in-theory (enable oa-key)))
  :rule-classes nil)

(defthm ex-scoped-key-affects-only-matching-key
  (implies (not (equal (oa-key s) (oa-key other)))
           (not (ex-snapshot-class other (list :db-leak (oa-key s) nil))))
  :hints (("Goal" :in-theory (enable oa-key)))
  :rule-classes nil)

; The legacy model receives its existing passive annotation. Its active
; decisions do not read disclosed material. A snapshot outside the subject
; becomes an existing unrelated annotation. Neither changes commit indices.
(defun ex-project-event (s e)
  (if (eq (car e) :db-leak)
      (if (ex-snapshot-class s e) (oa-exposure s) '(:unrelated))
    e))

(defun ex-project (s tr)
  (if (atom tr) tr
    (cons (ex-project-event s (car tr)) (ex-project s (cdr tr)))))

(local (in-theory (disable ex-snapshot-class oa-exposure)))

(defthm ex-project-at
  (equal (nthcdr j (ex-project s tr)) (ex-project s (nthcdr j tr)))
  :hints (("Goal" :induct (nthcdr j tr))))

(defthm ex-project-length
  (equal (len (ex-project s tr)) (len tr)))

(local
 (defthm ex-project-accepted-event
   (implies (oa-transition s e tr)
            (equal (ex-project-event s e) e))
   :hints (("Goal" :cases ((eq (car e) :db-leak))
            :in-theory (enable oa-transition)
            :use ex-snapshot-classes))))

(defthm ex-project-legacy
  (implies (oa-protocol-p s tr)
           (equal (ex-project s tr) tr))
  :hints (("Goal" :induct (ex-project s tr)
            :in-theory (e/d (oa-protocol-p) (oa-transition ex-project-event))))
  :rule-classes nil)

(defthm ex-passive-counters
  (implies (eq (car e) :db-leak)
           (let* ((past (ex-project s tr))
                  (next (ex-project s (cons e tr))))
             (and (equal (oa-count s next) (oa-count s past))
                  (equal (oa-history s next) (oa-history s past)))))
  :hints (("Goal" :in-theory
           (enable oa-exposure oa-count oa-i oa-h oa-charges oa-releases
                   oa-history oa-success oa-reserve oa-release oa-reopen)))
  :rule-classes nil)

(defthm ex-g5o-at
  (implies (oa-valid s (ex-project s tr) p)
           (let ((xs (ex-project s (nthcdr j tr))))
             (and (oa-injective s xs)
                  (<= (len (oa-releases s xs)) (len (oa-charges s xs)))
                  (<= (len (oa-charges s xs)) (po-b (oa-h xs) p)))))
  :hints (("Goal" :use ((:instance oa-g5o-at (tr (ex-project s tr))))
           :in-theory (disable ex-project oa-valid)))
  :rule-classes nil)
