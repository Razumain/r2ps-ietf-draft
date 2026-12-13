; W4.9 provisional defensive slice. GOALS b7ae03c G5o.
(in-package "ACL2")
(include-book "opa-domain")
(include-book "opa-cardinality")

; Newest event first. Closed rows are preserved by keeping the prefix
; before each successful KE3. Current lists count distinct ticket IDs.
(defun oa-charges (s tr)
  (if (or (atom tr) (oa-success (car tr))) nil
    (if (oa-reserve (car tr))
        (cons (oa-ticket s (car tr)) (oa-charges s (cdr tr)))
      (oa-charges s (cdr tr)))))
(defun oa-releases (s tr)
  (if (or (atom tr) (oa-success (car tr))) nil
    (if (oa-release (car tr))
        (cons (oa-ticket s (car tr)) (oa-releases s (cdr tr)))
      (oa-releases s (cdr tr)))))
(defun oa-history (s tr)
  (if (atom tr) nil
    (if (oa-release (car tr))
        (cons (oa-result (oa-ticket s (car tr))) (oa-history s (cdr tr)))
      (oa-history s (cdr tr)))))
(defun oa-i (tr)
  (if (atom tr) 0
    (+ (if (oa-success (car tr)) 1 0) (oa-i (cdr tr)))))
(defun oa-h (tr)
  (if (or (atom tr) (oa-success (car tr))) 0
    (+ (if (oa-reopen (car tr)) 1 0) (oa-h (cdr tr)))))
(defun oa-count (s tr)
  (list (oa-i tr) (len (oa-charges s tr)) (oa-h tr)
        (len (oa-releases s tr))))

; Each new reservation has a fresh source/run/epoch tuple for this
; generation. No second KE2 or covered output may use a spent ticket.
(defun oa-unused (s ticket tr)
  (if (atom tr) t
    (and (not (and (oa-reserve (car tr)) (equal (oa-ticket s (car tr)) ticket)))
         (oa-unused s ticket (cdr tr)))))
(defun oa-ledger-gate (s e tr)
  (let ((id (oa-ticket s e)))
    (cond ((oa-reserve e) (oa-unused s id tr))
          ((oa-release e)
           (and (member-equal id (oa-charges s tr))
                (not (member-equal id (oa-releases s tr)))))
          ((eq (car e) :redeliver) (member-equal (cadr e) (oa-history s tr)))
          (t t))))
(defun oa-ledger-p (s tr)
  (if (atom tr) t
    (and (oa-ledger-gate s (car tr) (cdr tr)) (oa-ledger-p s (cdr tr)))))

(defun oa-injective (s tr)
  (and (no-duplicatesp-equal (oa-charges s tr))
       (no-duplicatesp-equal (oa-releases s tr))
       (subsetp-equal (oa-releases s tr) (oa-charges s tr))))
(in-theory (disable oa-ticket oa-result oa-reserve oa-release oa-success))
(defthm oa-fresh-absent
  (implies (oa-unused s ticket tr)
           (not (member-equal ticket (oa-charges s tr))))
  :hints (("Goal" :induct (oa-unused s ticket tr))))
(defthm oa-different-events
  (implies (oa-reserve e) (not (oa-release e)))
  :hints (("Goal" :in-theory (enable oa-reserve oa-release))))
(defthm oa-injection
  (implies (oa-ledger-p s tr) (oa-injective s tr))
  :hints (("Goal" :induct (oa-ledger-p s tr))))
(defthm oa-release-count
  (implies (oa-ledger-p s tr)
           (<= (len (oa-releases s tr)) (len (oa-charges s tr))))
  :hints (("Goal" :use (oa-injection
                        (:instance oa-injection-count
                          (a (oa-releases s tr)) (b (oa-charges s tr))))
           :in-theory (disable oa-injection)))
  :rule-classes nil)

; Recover the actual reservation occurrence in the strict past.
(defun oa-find (s ticket tr)
  (if (or (atom tr) (oa-success (car tr))) nil
    (if (and (oa-reserve (car tr)) (equal (oa-ticket s (car tr)) ticket))
        tr (oa-find s ticket (cdr tr)))))
(defthm oa-find-reservation
  (implies (member-equal ticket (oa-charges s tr))
           (let ((past (oa-find s ticket tr)))
             (and (consp past) (oa-reserve (car past))
                  (equal (oa-ticket s (car past)) ticket)
                  (equal (oa-i (cdr past)) (oa-i tr))
                  (< (len (cdr past)) (len tr)))))
  :hints (("Goal" :induct (oa-find s ticket tr)))
  :rule-classes nil)
(defthm oa-prior-charge
  (implies (and (oa-release e) (oa-ledger-gate s e tr))
           (let* ((id (oa-ticket s e)) (past (oa-find s id tr)))
             (and (consp past) (oa-reserve (car past))
                  (equal (oa-ticket s (car past)) id)
                  (equal (oa-i (cdr past)) (oa-i tr))
                  (< (len (cdr past)) (len tr))
                  (not (member-equal id (oa-releases s tr))))))
  :hints (("Goal" :use ((:instance oa-find-reservation (ticket (oa-ticket s e))))
           :in-theory (enable oa-reserve oa-release)))
  :rule-classes nil)
(defthm oa-retransmission
  (implies (eq (car e) :redeliver)
           (and (equal (oa-count s (cons e tr)) (oa-count s tr))
                (equal (oa-history s (cons e tr)) (oa-history s tr))))
  :hints (("Goal" :in-theory (enable oa-reserve oa-release oa-success)))
  :rule-classes nil)
