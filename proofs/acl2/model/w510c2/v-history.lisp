; Executable variant histories. Rows 0-12 match W5.10b. Row 13 is the
; registration provider observation, if one was made.
(in-package "ACL2")
(include-book "v-auto")
(include-book "v-down")
(include-book "v-other")

(defun v-step (candidate seed i inst db held)
  (let* ((q (car inst)) (op (cadr inst)) (now (nth 4 inst))
         (s (j-s (j-at q db)))
         (timer (and (eq op :timer)
                     (list (list :timeout q (g7-g s)
                                 (if (eq (nth 5 inst) :repeat) held
                                   (g7-at :timed-lock (g7-work s)))))))
         (request
          (and (eq op :registration-evaluate)
               (let* ((r (list (caddr inst) :ordinary (+ 10 now)))
                      (e (list op q (g7-g s) r))
                      (a (j-old q db)) (nonce (list seed :nonce i)))
                 (list (wb-seal q a :1fa :request nonce (list e now)
                                (list seed :request i))
                       i (+ now 2) a :1fa nonce (list (wb-context q) (wb-client q))))))
         (receipt (and request (wb-receive (nth 6 request) (car request))))
         (checked (and receipt (wb-check receipt q (j-old q db) :request db)))
         (cmd (car (caddr checked)))
         (provider (and checked (eq candidate :other-independent)
                        (v-other-provider (v-other-subject q s) (car (cadddr cmd)))))
         (other-x (and checked (equal (cadr cmd) q)
                       (list cmd (car checked) (cadr checked) (cadr (caddr checked))
                             t nil nil nil provider)))
         (base (and (not (or timer request)) (wb-step seed i inst db held)))
         (x (or timer other-x (cadddr base)))
         (tag (and x (case candidate
                       (:auto (v-auto-tag q x now db))
                       (:down (v-down-tag q x now db))
                       (otherwise (v-other-tag candidate q x now db)))))
         (post (if (not x) db
                 (case candidate
                   (:auto (v-auto-next q x now db))
                   (:down (v-down-next q x now db))
                   (otherwise (v-other-next candidate q x now db)))))
         (observation (and request x (v-other-observation candidate q x now db)))
         (reply (if request
                    (and (cadddr observation)
                         (wb-answer seed request q :success (cadddr observation) db nil))
                  (and (equal tag (nth 7 base)) (nth 11 base)))))
    (list inst i q x now db post tag (or request (nth 8 base))
          (or receipt (nth 9 base)) (or checked (nth 10 base)) reply
          (if timer (cadddr (car x)) (nth 12 base)) observation)))

(defun v-run (candidate seed i todo db held)
  (if (atom todo) nil
    (let ((row (v-step candidate seed i (car todo) db held)))
      (cons row (v-run candidate seed (+ 1 (nfix i)) (cdr todo)
                       (nth 6 row) (nth 12 row))))))

(defconst *v-two-closes*
  (list (list *jf-o* :reserve 1 nil 100)
        (list *jf-o* :close 1 nil 100)
        (list *jf-o* :reserve 2 nil 100)
        (list *jf-o* :close 2 nil 100)))

(defun v-auto-history ()
  (v-run :auto :auto 1
         (append *v-two-closes*
                 (list (list *jf-o* :timer nil nil 101)
                       (list *jf-o* :timer nil nil 102)
                       (list *jf-o* :timer nil nil 102 :repeat)))
         (wb-init nil) nil))

(defun v-down-history ()
  (v-run :down :down 1
         (append *v-two-closes* (list (list *jf-o* :unlock nil nil 100)))
         (wb-init nil) nil))

(defun v-other-independent-history ()
  (v-run :other-independent :other-independent 1
         (list (list *jf-o* :registration-evaluate 1 nil 100)) (wb-init nil) nil))

(defun v-other-charged-history ()
  (v-run :other-charged :other-charged 1
         (list (list *jf-o* :registration-evaluate 1 nil 100)) (wb-init nil) nil))

(defun v-other-refused-history ()
  (v-run :other-refused :other-refused 1
         (list (list *jf-o* :registration-evaluate 1 nil 100)) (wb-init nil) nil))

(defun v-by-key (key)
  (cond ((equal key "G5auto/opq") (v-auto-history))
        ((equal key "G5down/opq") (v-down-history))
        ((equal key "G5other/opq/independent") (v-other-independent-history))
        ((equal key "G5other/opq/charged") (v-other-charged-history))
        ((equal key "G5other/opq/refused") (v-other-refused-history))))

(defun v-row-budget (row)
  (jf-account (nth 6 row)))

(defthm v-auto-generated
  (let* ((rows (v-auto-history)) (arm (nth 2 rows))
         (closed (nth 3 rows)) (early (nth 4 rows))
         (lift (nth 5 rows)) (repeat (nth 6 rows))
         (pre (nth 5 lift)) (post (nth 6 lift)) (w (jf-work pre))
         (b (g7-budget w)))
    (and (equal (wb-tags rows) '(:reserve :close :reserve :close nil :reopen-auto nil))
         (equal (g7-at :timed-lock (jf-work (nth 6 arm)))
                (list :lock *jf-o* 0 0 102))
         (equal (v-row-budget closed) '(0 2 0))
         (equal (nth 6 early) (nth 5 early))
         (equal (nth 6 repeat) (nth 5 repeat))
         (equal (cadddr (car (cadddr lift))) (cadddr (car (cadddr repeat))))
         (not (nth 7 (cadddr lift)))
         (not (g7-at :audit (jf-work post)))
         (equal post (v-work *jf-o*
                             (g7-put :timed-lock nil
                                      (g7-clear-attempt
                                       (list 0 1 2 0 (list 0 1 (nk-serial b) nil)) w))
                             pre))
         (equal (v-row-budget lift) '(0 2 1))))
  :rule-classes nil)

(defthm v-down-generated
  (let* ((rows (v-down-history)) (row (nth 4 rows))
         (pre (nth 5 row)) (x (cadddr row)))
    (and (equal (wb-tags rows) '(:reserve :close :reserve :close nil))
         (equal (v-down-budget 0) 2) (equal (v-down-budget 1) 1)
         (equal (j-tag *jf-o* x 100 *j-map* pre) :unlock)
         (equal (nth 6 row) pre) (equal (v-row-budget row) '(0 2 0))))
  :rule-classes nil)

(defthm v-other-generated
  (let* ((i (car (v-other-independent-history)))
         (c (car (v-other-charged-history)))
         (r (car (v-other-refused-history)))
         (is (nth 13 i)) (cs (nth 13 c)) (rs (nth 13 r))
         (cp (nth 5 c)) (cx (cadddr c))
         (run (cadddr (car cx)))
         (released (g7-reserve *jf-o* run (jf-work cp))))
    (and (nth 10 i) (nth 10 c) (nth 10 r)
         (equal (nth 7 i) :independent) (equal (nth 7 c) :charged) (not (nth 7 r))
         (not (equal (cadr is) (caddr is))) (nth 5 is) (cadddr is)
         (equal (cadr cs) (caddr cs)) (cadddr cs) (equal (po-c (nth 4 cs)) 1)
         (equal (nk-phase (nth 4 cs)) :reserved)
         (equal (cadddr rs) nil) (not (nth 11 r))
         (cadddr (nth 11 i)) (cadddr (nth 11 c))
         (equal (nth 6 i) (cons (car (nth 5 i)) (cons (j-key *jf-o* (cadddr i)) (cdr (nth 5 i)))))
         (equal (nth 6 r) (cons (car (nth 5 r)) (cons (j-key *jf-o* (cadddr r)) (cdr (nth 5 r)))))
         (equal (nth 6 c)
                (v-work *jf-o* (g7-close-attempt *jf-o* run released)
                        (cons (car cp) (cons (j-key *jf-o* cx) (cdr cp)))))
         (equal (v-row-budget i) '(0 0 0))
         (equal (v-row-budget c) '(0 1 0))
         (equal (v-row-budget r) '(0 0 0))))
  :rule-classes nil)
