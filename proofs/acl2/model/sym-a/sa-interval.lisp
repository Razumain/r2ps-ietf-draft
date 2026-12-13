;; Subject and generation are fixed by the OA adapter. A row is one
;; atomic commit (newest first). Project only counter-changing commits.
(in-package "ACL2")
(include-book "../opa-witness")
(include-book "../../impl/refine/reopen/counters")

(defun sa-ops (tr)
  (if (atom tr) nil
    (let ((e (car tr)) (prior (sa-ops (cdr tr))))
      (cond ((oa-success e) (cons :success prior))
            ((oa-reserve e) (cons :reserve prior))
            ((oa-reopen e) (cons :unlock prior))
            (t prior)))))

;; Drop neutral observations from the physical operator sequence too.
(defun sa-core (ops)
  (if (atom ops) nil
    (if (member-eq (car ops) '(:reserve :unlock :success))
        (cons (car ops) (sa-core (cdr ops)))
      (sa-core (cdr ops)))))
(defthm sa-core-neutral
  (equal (wc-public (sa-core ops)) (wc-public ops))
  :hints (("Goal" :induct (sa-core ops))))

(defun sa-tally (s tr)
  (list (oa-i tr) (oa-h tr) (len (oa-charges s tr))))
(local (in-theory (enable oa-i oa-h oa-charges oa-success oa-reserve oa-reopen)))
(defthm sa-interval-fold
  (equal (wc-public (sa-ops tr)) (sa-tally s tr))
  :hints (("Goal" :induct (sa-ops tr)
           :in-theory (disable oa-ticket)))
  :rule-classes nil)

;; The relation compares ordered commits, never the states being proved equal.
(defun sa-aligned (initial client xs tr)
  (equal (sa-core (wc-ops initial client xs)) (sa-ops tr)))

(defthm sa-reopen-correspondence
  (let* ((ys (nthcdr i xs)) (pre (nthcdr j tr))
         (physical (wc-book client (wc-last initial client ys))))
    (implies (and (wc-nk initial client clock xs)
                  (sa-aligned initial client ys pre))
             (equal (wc-tally physical) (sa-tally s pre))))
  :hints (("Goal" :use (wc-correspondence
                (:instance sa-core-neutral (ops (wc-ops initial client (nthcdr i xs))))
                (:instance sa-interval-fold (tr (nthcdr j tr))))
           :in-theory (theory 'minimal-theory)
           :expand ((sa-aligned initial client (nthcdr i xs) (nthcdr j tr)))))
  :rule-classes nil)

(defthm sa-prefix-accounting
  (let* ((pre (nthcdr j tr))
         (tally (wc-public (sa-ops pre))))
    (implies (oa-valid s tr p)
             (and (equal (car tally) (oa-i pre))
                  (equal (cadr tally) (oa-h pre))
                  (equal (caddr tally) (len (oa-charges s pre)))
                  (oa-injective s pre)
                  (<= (len (oa-releases s pre)) (caddr tally))
                  (<= (caddr tally) (po-b (cadr tally) p)))))
  :hints (("Goal" :use (oa-g5o-at (:instance sa-interval-fold (tr (nthcdr j tr))))
           :in-theory (enable sa-tally)
           :do-not-induct t))
  :rule-classes nil)

(defthm sa-reopened-witness
  (and (equal (sa-ops *oa-before-success*) '(:reserve :unlock :reserve :reserve))
       (equal (wc-public (sa-ops *oa-before-success*)) (wc-public *wc-paid*))
       (equal (wc-public (sa-ops *oa-success*)) (wc-public *wc-complete*))
       (equal (wc-public (sa-ops *oa-account*)) '(1 0 1)))
  :rule-classes nil)
