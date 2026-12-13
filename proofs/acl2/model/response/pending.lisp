; W5.3 / G4a. Newest commit first. Entry and occurrence identifiers
; are positions from the beginning of the history, stable under extension.
(in-package "ACL2")

(defun ra-at (i tr)
  (if (atom tr) nil
    (if (equal i (len (cdr tr))) (car tr) (ra-at i (cdr tr)))))

(defun ra-before (i tr)
  (if (atom tr) nil
    (if (equal i (len (cdr tr))) (cdr tr) (ra-before i (cdr tr)))))

(defthm ra-at-index
  (implies (ra-at i tr)
           (and (natp i) (< i (len tr)) (equal (len (ra-before i tr)) i)))
  :hints (("Goal" :induct (ra-at i tr)))
  :rule-classes nil)

(defthm ra-at-no-nil
  (not (ra-at nil tr))
  :hints (("Goal" :use (:instance ra-at-index (i nil)))))

(defthm ra-at-fresh
  (implies (<= (len tr) i) (not (ra-at i tr)))
  :hints (("Goal" :use ra-at-index)))

(defthm ra-at-preserved
  (implies (ra-at i tr)
           (equal (ra-at i (cons e tr)) (ra-at i tr)))
  :hints (("Goal" :use ra-at-index)))

(defthm ra-prior-at
  (implies (ra-at i (ra-before j tr))
           (equal (ra-at i tr) (ra-at i (ra-before j tr))))
  :hints (("Goal" :induct (ra-before j tr))
          (and stable-under-simplificationp
               '(:use ((:instance ra-at-index (tr (ra-before j tr)))))))
  :rule-classes nil)

; :send q local-deadline creates a pending entry at that same index.
; :accept rx entry response local-now consumes it. Local abandonment
; and state loss remove the entry too. Delivery by itself never does.
(defun ra-closed (i tr)
  (if (atom tr) nil
    (or (and (member-eq (caar tr) '(:accept :timeout :lost :transport))
             (equal (caddar tr) i))
        (ra-closed i (cdr tr)))))

(defun ra-scope (q) (list (car q) (cadr q)))
(defun ra-latest (k tr)
  (if (atom tr) nil
    (if (and (eq (caar tr) :send) (equal (ra-scope (cadar tr)) k))
        (len (cdr tr))
      (ra-latest k (cdr tr)))))

; Check on creation only. A retired nonce can be used again in the
; base model. The delayed-delivery uniqueness premise is separate.
(defun ra-vacant (k tr)
  (let ((id (ra-latest k tr)))
    (or (not id) (ra-closed id tr))))

(defun ra-disposition (e tr)
  (case (car e)
    (:send (ra-vacant (ra-scope (cadr e)) tr))
    ((:accept :timeout :lost :transport)
     (and (natp (caddr e)) (< (caddr e) (len tr))
          (eq (car (ra-at (caddr e) tr)) :send)
          (not (ra-closed (caddr e) tr))))
    (otherwise t)))

(defun ra-a7b (tr)
  (if (atom tr) (null tr)
    (and (ra-disposition (car tr) (cdr tr)) (ra-a7b (cdr tr)))))

(defun ra-pending (id tr)
  (and (eq (car (ra-at id tr)) :send) (not (ra-closed id tr))))

(defthm ra-retired
  (implies (ra-closed i tr) (ra-closed i (cons e tr))))

(defthm ra-consumed
  (implies (equal (car e) :accept)
           (and (ra-closed (caddr e) (cons e tr))
                (not (ra-pending (caddr e) (cons e tr))))))

(defthm ra-pending-index
  (implies (and (ra-a7b tr) (ra-pending id tr))
           (equal (ra-latest (ra-scope (cadr (ra-at id tr))) tr) id))
  :hints (("Goal" :induct (ra-a7b tr)
           :in-theory (disable ra-scope ra-at-preserved)))
  :rule-classes nil)

(defthm ra-pending-unique
  (implies (and (ra-a7b tr) (ra-pending i tr) (ra-pending j tr)
                (equal (ra-scope (cadr (ra-at i tr)))
                       (ra-scope (cadr (ra-at j tr)))))
           (equal i j))
  :hints (("Goal" :use ((:instance ra-pending-index (id i))
                         (:instance ra-pending-index (id j)))
           :in-theory (disable ra-a7b ra-pending ra-scope ra-latest)))
  :rule-classes nil)

(defthm ra-closed-occurrence
  (implies (equal (car (ra-at j tr)) :accept)
           (ra-closed (caddr (ra-at j tr)) tr))
  :hints (("Goal" :induct (ra-at j tr)
           :in-theory (disable ra-at-preserved)))
  :rule-classes nil)

(defthm ra-never-reconsume
  (implies (and (ra-disposition e tr) (eq (car e) :accept)
                (eq (car (ra-at j tr)) :accept))
           (not (equal (caddr e) (caddr (ra-at j tr)))))
  :hints (("Goal" :use ra-closed-occurrence))
  :rule-classes nil)
