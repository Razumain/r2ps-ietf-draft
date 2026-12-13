; B3. Extend the ordered field map without changing a legacy body.
(in-package "ACL2")
(include-book "../ec/export")

(defconst *ec12-new*
  '(("IndependentEvaluation" "slot" "run" "key" "source")
    ("Lock" "subject" "lock" "until")
    ("AdminUnlock" "subject" "lock" "authorization")
    ("LockExpired" "subject" "lock" "now")
    ("Block" "subject" "reason")
    ("ClientRevoked" "peer" "authorization")))
(defconst *ec12-fields* (append *tx-signatures* *ec12-new*))
(defthm ec12-disjoint
  (and (equal (len *ec12-fields*) 62)
       (no-duplicatesp-equal (strip-cars *ec12-fields*)))
  :rule-classes nil)

(defun ec12-body (e id)
  (if (assoc-equal (car e) *tx-signatures*) (tx-body e id)
    (str::cat "\"internal\":{\"at\":" (tx-scalar (nth 7 e))
              ",\"id\":" (tx-scalar id) ",\"event\":" (tx-quote (car e))
              ",\"actor\":" (tx-quote (cadr e)) ",\"ctx\":" (tx-quote (caddr e))
              ",\"outcome\":" (tx-quote (nth 5 e)) ",\"reason\":" (tx-scalar (nth 6 e))
              ",\"fields\":{" (tx-members (tx-pairs (cdr (assoc-equal (car e) *ec12-new*))
                                                   (nth 3 e)))
              "},\"facts\":{" (tx-members (tx-kv (nth 4 e))) "}}}")))
(defthm ec12-legacy-body
  (implies (assoc-equal (car e) *tx-signatures*)
           (equal (ec12-body e id) (tx-body e id)))
  :hints (("Goal" :in-theory (disable assoc-equal)))
  :rule-classes nil)
(in-theory (disable ec12-body))
(defun ec12-rows (events id)
  (if (atom events) nil
    (cons (cons (ec12-body (car events) (nfix id)) (nth 8 (car events)))
          (ec12-rows (cdr events) (1+ (nfix id))))))
(defun ec12-export (key events table)
  (cons (str::cat "{\"schema\":\"r2ps-trace-1.2\",\"layer\":\"L1\",\"case\":" (tx-quote key) "}")
        (tx-lines (ec12-rows events 1) table)))
(defthm ec12-row-count
  (equal (len (ec12-rows events id)) (len events)))
(defthm ec12-row-observations
  (equal (tx-observations (ec12-rows events id)) (tx-frame events)))
(defthm ec12-erases
  (equal (tx-public (cdr (ec12-export key events table)))
         (tx-ids (tx-frame events) table)))
(defthm ec12-observer
  (implies (equal (tx-frame xs) (tx-frame ys))
           (equal (tx-public (cdr (ec12-export key xs table)))
                  (tx-public (cdr (ec-export other ys table))))))
(defthm ec12-denotation
  (implies (subsetp-equal (tx-frame events) table)
           (equal (tx-symbols (tx-public (cdr (ec12-export key events table))) table)
                  (tx-frame events))))
