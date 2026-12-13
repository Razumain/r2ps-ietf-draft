;; Driver. One pending request can be held while other exchanges finish.
;; A send creates a local pending entry. The network gets the sealed term.
;; The interpreted command and iat are symbolic authenticated data.
(in-package "ACL2")
(include-book "commands")

(defun wb-send (seed i inst db)
  (let* ((q (car inst)) (op (cadr inst)) (now (nth 4 inst))
         (value (if (eq (cadddr inst) :fresh) (list seed :private i) (cadddr inst)))
         (e (wb-command q op (caddr inst) value now db))
         (m (wb-mode e op)) (a (j-old q db))
         (n (list seed :nonce i)) (epk (list seed :request i))
         (wire (wb-seal q a m :request n (list e now) epk)))
    (list (if (eq op :mismatch)
              (update-nth 2 (update-nth 2 :wrong (caddr wire)) wire) wire)
          i (+ now 2) a m n (list (wb-context q) (wb-client q)))))

;; X's authorization and admission controls come from the scenario.
;; Extract the operation and timestamp only from the opened input.
(defun wb-invoke (q op checked db)
  (let* ((body (caddr checked)) (e (car body)))
    (and checked (equal (cadr e) q)
         (wb-args q e (car checked) (cadr checked) (cadr body) t op db))))

(defun wb-answer (seed request q kind payload db late)
  (let* ((a (cadddr request)) (m (nth 4 request)) (n (nth 5 request))
         (wire (wb-seal q a m kind n payload (list seed :response (cadr request))))
         (now (if late (caddr request) (- (caddr request) 2)))
         (pending (and (< now (caddr request)) request))
         (rx (wb-receive (nth 6 request) wire))
         (opened (and pending (wb-check rx q a kind db))))
    (list wire rx now (and pending opened (equal (cadr opened) (nth 5 pending)) opened))))

(defun wb-step (seed i inst db held)
  (let* ((q (car inst)) (op (cadr inst)) (now (nth 4 inst))
         (how (nth 5 inst)) (admin (member-eq op '(:revoke :block :timeout :unlock)))
         (local (or admin (eq op :transport)))
         (request (and (not local) (if (member-eq how '(:deliver :deliver-error)) held (wb-send seed i inst db))))
         (rx (and request (not (eq how :hold)) (wb-receive (nth 6 request) (car request))))
         (check (and rx (wb-check rx q (j-old q db) :request db)))
         (x (cond ((and admin (eq how :saved-admin)) held)
                  (admin (wb-args q (wb-command q op (caddr inst) (cadddr inst) now db)
                         nil nil nil nil op db))
                  (t (wb-invoke q op check db))))
         (tag (and x (j-tag q x now *j-map* db)))
         (post (if x (j-next q x now db) db))
         (kind (if (member-eq how '(:error :deliver-error)) :error :success))
         (response (and rx (j-ok tag)
                        (wb-answer seed request q kind (list tag (if (eq (nth 6 inst) :fresh)
                                                           (list seed :private i) (nth 6 inst)))
                                   db (eq how :delay)))))
    (list inst i q x now db post tag request rx check response
          (case how
            (:hold request)
            (:save-admin (wb-args q (wb-command q :unlock nil nil now db)
                                  nil nil nil nil :unlock db))
            ((:deliver :deliver-error :saved-admin) nil)
            (otherwise held)))))

(defun wb-run (seed i todo db held)
  (if (atom todo) nil
    (let ((row (wb-step seed i (car todo) db held)))
      (cons row (wb-run seed (1+ (nfix i)) (cdr todo) (nth 6 row) (nth 12 row))))))

(defun wb-inputs (rows)
  (if (atom rows) nil
    (let ((r (car rows)))
      (if (cadddr r)
          (cons (list (caddr r) (cadddr r) (nth 4 r)) (wb-inputs (cdr rows)))
        (wb-inputs (cdr rows))))))

(defun wb-states (rows db)
  (if (atom rows) db (wb-states (cdr rows) (nth 6 (car rows)))))

(defthm wb-step-post
  (let ((r (wb-step seed i inst db held)))
    (equal (nth 6 r)
           (if (cadddr r) (j-next (caddr r) (cadddr r) (nth 4 r) db) db)))
  :hints (("Goal" :in-theory (disable j-next j-tag wb-args wb-invoke wb-send
                                      wb-command wb-answer wb-check j-ok j-old wb-receive))))
(in-theory (disable wb-step))

(defthm wb-exact-execution
  (let ((rows (wb-run seed i todo db held)))
    (equal (wb-states rows db) (j-exec (wb-inputs rows) db)))
  :hints (("Goal" :induct (wb-run seed i todo db held)
           :in-theory (disable j-next))))

(defthm wb-prefix
  (implies (j-pair serial (j-reg peer db))
           (j-pair serial (j-reg peer (wb-states (wb-run seed i todo db held) db))))
  :hints (("Goal" :in-theory (disable j-reg j-pair j-exec wb-inputs wb-run)))
  :rule-classes nil)

;; Check the actual state deltas on every prefix, including silent steps.
(defun wb-safe-row (r)
  (let* ((q (caddr r)) (x (cadddr r)) (now (nth 4 r)) (pre (nth 5 r))
         (post (nth 6 r)) (tag (nth 7 r)) (a (j-at q pre)) (b (j-at q post))
         (foreign (if (eq (caar q) :c1) *jf-peer* *jf-sentinel*)))
    (and (equal (j-reg foreign pre) (j-reg foreign post))
         (implies (j-close-id (j-old q pre) (j-old q post)) (j-erasure a b))
         (if x
             (and (j-transition tag q x now a b)
                  (implies tag (and (j-gate q x now *j-map* pre)
                                    (j-safe tag q x now (j-reg (car q) pre))))
                  (implies (j-replay q x now pre) (member-equal (j-key q x) (cdr post)))
                  (implies (not tag) (equal (car post) (car pre))))
           (equal pre post)))))
(defun wb-all-safe (rows)
  (if (atom rows) t
    (and (wb-safe-row (car rows)) (wb-all-safe (cdr rows)))))

(defun wb-tags (rows)
  (if (atom rows) nil (cons (nth 7 (car rows)) (wb-tags (cdr rows)))))

(defthm wb-service-control
  (let* ((q *jf-o*) (db (wb-init nil))
         (rows (wb-run :example 1
                   (list (list q :public 1 nil 100)
                         (list q :unknown 2 nil 100) (list q :wrong 3 nil 100)
                         (list q :mismatch 4 nil 100)) db nil)))
    (and (wb-all-safe rows) (equal (wb-tags rows) '(:public nil nil nil))
         (cadddr (nth 11 (car rows))) (nth 9 (cadddr rows))
         (not (nth 10 (cadddr rows)))))
  :rule-classes nil)
