;; Input-only variants not implemented by J-NEXT have no exported file.
(in-package "ACL2")
(include-book "events")

(defun wb-local-transport ()
  (let* ((q (rw-request nil (rw-map :mixed)))
         (tr (list (list :send q 102) '(:tick 100)))
         (post (cons '(:transport 100 1) tr)))
    (and (rb-valid t nil post) (ra-pending 1 tr) (ra-closed 1 post)
         (not (ra-pending 1 post)) (ec-loss))))

(defun wb-observe (spec rows)
  (let ((key (car spec)))
    (cond ((equal key "G4transport/one") (wb-local-transport))
          ((member-equal key '("G6a/opq" "G6b/opq"))
           ;; The existing device model supplies a separate projection.
           ;; Installation alone cannot establish the joint device binding.
           (and (g7-record (jf-state *jf-o* (wb-init nil)))
                (tx-snapshot (equal key "G6b/opq"))))
          (t (wb-events rows 1)))))

(defun wb-file (spec)
  (let* ((rows (wb-case spec)) (events (wb-observe spec rows)))
    (and events (wb-all-safe rows)
         (ec12-export (car spec) events (tx-frame events)))))

(defun wb-export-count (todo)
  (if (atom todo) 0
    (+ (if (wb-file (car todo)) 1 0) (wb-export-count (cdr todo)))))

(defthm wb-export-inventory
  (equal (wb-export-count *wb-cases*) 173)
  :rule-classes nil)

;; Closed regression checks use the actual joint state after each command.
(defun wb-by-key (key) (wb-case (assoc-equal key *wb-cases*)))
(defun wb-budget-at (i rows) (jf-account (nth 6 (nth (1- i) rows))))

(defthm wb-races
  (let* ((cancel (wb-by-key "G5cancel/opq")) (finish (wb-by-key "G5finish/opq"))
         (lost (nth 4 finish)) (late (nth 4 cancel)))
    (and (equal (wb-budget-at 3 finish) '(0 2 0))
         (equal (wb-budget-at 3 cancel) '(0 2 0))
         (equal (wb-budget-at 4 finish) '(1 0 0))
         (equal (wb-budget-at 4 cancel) '(0 2 1))
         (equal (cadddr lost) (cadddr (nth 3 cancel)))
         (not (nth 9 lost)) (not (nth 7 lost)) (equal (nth 5 lost) (nth 6 lost))
         (nth 9 late) (nth 10 late) (not (nth 7 late))
         (equal (wb-budget-at 5 cancel) '(0 2 1))))
  :rule-classes nil)

(defthm wb-limits
  (let* ((account (wb-by-key "G5o/opq")) (blocked (wb-by-key "G5block/opq"))
         (last-ok (wb-by-key "G5last/opq")) (free (wb-by-key "G5free/opq")))
    (and (equal (wb-budget-at 1 free) '(0 1 0)) (equal (wb-budget-at 2 free) '(0 1 0))
         (not (g7-at :pending (jf-work (nth 6 (cadr free)))))
         (equal (wb-budget-at 6 account) '(0 3 1)) (equal (wb-budget-at 7 account) '(1 0 0))
         (equal (wb-budget-at 9 account) '(1 1 0))
         (equal (wb-budget-at 8 blocked) '(0 4 1))
         (equal (wb-budget-at 9 blocked) '(0 4 1))
         (g7-blocked (jf-state *jf-o* (nth 6 (nth 8 blocked))))
         (equal (wb-budget-at 8 last-ok) '(0 4 1))
         (equal (wb-budget-at 9 last-ok) '(1 0 0))))
  :rule-classes nil)

(defthm wb-reverse
  (let* ((rows (wb-by-key "G1a/opq")) (held (nth 2 rows))
         (sentinel (nth 3 rows)) (early (nth 4 rows)) (late (nth 5 rows)))
    (and (equal (wb-tags rows) '(:reserve :open nil :public :private :private))
         (not (nth 9 held)) (equal (nth 8 held) (nth 8 late))
         (equal (cadr (nth 8 early)) 5) (equal (cadr (nth 8 late)) 3)
         (equal (car (caddr sentinel)) *wb-peer2*)
         (equal (cadddr (nth 8 early)) (cadddr (nth 8 late)))
         (not (equal (j-key *jf-o* (cadddr early)) (j-key *jf-o* (cadddr late))))
         (cadddr (nth 11 early)) (cadddr (nth 11 late))))
  :rule-classes nil)

;; Check a selected field on the actual emitted envelope. Each paired
;; experiment uses a shared draw namespace and independent executions.
(defun wb-selected-fields (rows)
  (if (atom rows) nil
    (let* ((r (car rows)) (request (car (nth 8 r))) (reply (car (nth 11 r)))
           (body (nth 6 (caddr request))) (response (nth 6 (caddr reply)))
           (left (nth 5 (car body))) (right (cadr response)))
      (append (and (stringp left) (list (list (cadr r) :request left)))
              (and (stringp right) (list (list (cadr r) :response right)))
              (wb-selected-fields (cdr rows))))))

(defun wb-pair-ok (left right)
  (let* ((a (wb-case left)) (b (wb-case right))
         (l (wb-selected-fields a)) (r (wb-selected-fields b)))
    (and (equal (nth 4 left) (nth 4 right))
         (equal (len l) 1) (equal (len r) 1)
         (equal (caar l) (caar r)) (equal (cadar l) (cadar r))
         (equal (caddar l) "A") (equal (caddar r) "B")
         (equal (wb-states a nil) (wb-states b nil))
         (equal (cdr (wb-file left)) (cdr (wb-file right))))))

(defun wb-paired-cases (pairs)
  (if (atom pairs) t
    (and (wb-pair-ok (assoc-equal (caar pairs) *wb-cases*)
                     (assoc-equal (cadar pairs) *wb-cases*))
         (wb-paired-cases (cdr pairs)))))

(defthm wb-two-worlds
  (and (equal (len *wb-pairs*) 14) (wb-paired-cases *wb-pairs*))
  :rule-classes nil)
