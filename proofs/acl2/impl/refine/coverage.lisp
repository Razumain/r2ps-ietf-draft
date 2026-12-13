;; G5o. Inspect every receipt in the byte history. Charge at the W7.3
;; release boundary, even if constructing the response failed. Never
;; take an evaluation list, payment bit or counter from the network.
(in-package "ACL2")
(include-book "ledger-slice")
(include-book "simulation")

(defun rc-release (row)
  (let ((req (h-get :req row)))
    (and (eq (h-get :op row) :start) (h-login req) (h-opaque req)
         (equal (h-get :phase req) "evaluate"))))

(defun rc-payment (row)
  (let* ((st (h-get :before row)) (req (h-get :req row))
         (p (h-get :params st)) (s (h-ledger st req))
         (next (h-ledger (h-get :post row) req))
         (ticket (h-charge-ticket s p)))
    (and (equal (po-u ticket) 1) (equal (po-u next) 0)
         (equal (po-c ticket) (+ 1 (po-c s)))
         (equal (po-c next) (po-c ticket))
         (h-valid-ledger next p)
         (<= (po-c next) (h-cap (po-h next) p)))))

(local (in-theory (disable r-real po-c po-u po-h h-ledger h-login h-opaque)))
(defthm rc-accounted
  (implies (and (r-real row) (rc-release row))
           (and (r5-evaluation row) (rc-payment row)))
  :hints (("Goal" :use (r5-actual
                  (:instance h-account-charge-before-release
                        (s (h-ledger (h-get :before row) (h-get :req row)))
                        (p (h-get :params (h-get :before row))))
                  (:instance h-account-transition (event :reserve)
                        (s (h-ledger (h-get :before row) (h-get :req row)))
                        (p (h-get :params (h-get :before row))))
                  (:instance h-account-bounded
                        (s (h-ledger (h-get :post row) (h-get :req row)))
                        (p (h-get :params (h-get :before row)))))
           :in-theory (e/d (r5-evaluation) (h-account-effect po-shape h-pending))))
  :rule-classes nil)

;; The occurrence index distinguishes two equal-looking outputs.
(defun rc-events (xs)
  (if (atom xs) nil
    (let* ((row (cadar xs)) (tail (rc-events (cdr xs))))
      (if (and (eq (caar xs) :rx) (rc-release row))
          (cons (list (len (cdr xs)) row) tail)
        tail))))

(defun rc-paid (events)
  (if (atom events) t
    (and (r5-evaluation (cadar events)) (rc-payment (cadar events))
         (rc-paid (cdr events)))))

(defthm rc-all-releases-paid
  (implies (r-concrete initial xs) (rc-paid (rc-events xs)))
  :hints (("Goal" :induct (rc-events xs) :in-theory (disable r-last-state rc-release rc-payment))
          ("Subgoal *1/2" :use ((:instance rc-accounted (row (cadar xs))))))
  :rule-classes nil)

(defun rc-select (s seed ordinal events)
  (if (atom events) nil
    (let ((tail (rc-select s seed ordinal (cdr events))))
      (if (equal s (r5-subject (cadar events) seed ordinal))
          (cons (cadar events) tail)
        tail))))

(defun rc-project (xs s seed ordinal outcomes)
  (r5-project (rc-select s seed ordinal (rc-events xs)) outcomes s))

(defthm rc-occurrences
  (let ((tr (rc-project xs s seed ordinal outcomes)))
    (and (equal (len (oa-history s tr))
                (len (rc-select s seed ordinal (rc-events xs))))
         (equal (len (oa-charges s tr)) (len (oa-history s tr)))))
  :hints (("Goal" :in-theory (disable oa-charges oa-history rc-select r5-project)))
  :rule-classes nil)

(defthm rc-linked-interval
  (let* ((rows (rc-select s seed ordinal (rc-events xs)))
         (tr (rc-project xs s seed ordinal outcomes)))
    (implies (r5-slice rows outcomes s seed ordinal p)
             (and (r5-all s tr p) (no-duplicatesp-equal (oa-history s tr))
                  (equal (len rows) (len (oa-charges s tr)))
                  (<= (len rows) (h-cap (po-h (r5-last rows)) p)))))
  :hints (("Goal" :use ((:instance r5-slice-bound
                       (rows (rc-select s seed ordinal (rc-events xs)))))
           :in-theory (disable r5-project rc-select r5-slice r5-all oa-history oa-charges)))
  :rule-classes nil)
