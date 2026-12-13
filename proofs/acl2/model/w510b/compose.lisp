;; Connect every generated prefix to the single candidate's preservation
;; theorem. No reachability or goal predicate is a hypothesis.
(in-package "ACL2")
(include-book "export")

(defthm wb-empty-pair
  (j-pair serial (j-reg peer *wb-empty*))
  :hints (("Goal" :use (j-initial)
           :in-theory (disable j-pair))))

(defthm wb-provision-pair
  (implies (j-pair serial (j-reg peer db))
           (j-pair serial (j-reg peer (wb-provision slots skip db))))
  :hints (("Goal" :induct (wb-provision slots skip db)
           :in-theory (disable j-reg j-pair j-next jf-begin jf-final))))

(defthm wb-starts-valid
  (j-pair serial (j-reg peer (wb-init skip)))
  :hints (("Goal" :use ((:instance wb-provision-pair (db *wb-empty*) (slots *wb-slots*)))
           :in-theory (disable j-reg j-pair wb-provision))))

(defun wb-after (seed skip todo)
  (let ((db (wb-init skip)))
    (wb-states (wb-run seed 1 todo db nil) db)))

(defthm wb-reachable-prefix
  (j-pair serial (j-reg peer (wb-after seed skip todo)))
  :hints (("Goal" :use ((:instance wb-prefix (i 1) (db (wb-init skip)) (held nil)))
           :in-theory (disable wb-init wb-run wb-exact-execution j-reg j-pair))))

(defthm wb-no-rollback
  (let* ((db (wb-init skip)) (post (wb-after seed skip todo))
         (prior (j-status q id db)))
    (and (<= (j-gen q db) (j-gen q post))
         (implies (pf-terminal prior) (equal (j-status q id post) prior))))
  :hints (("Goal" :use ((:instance j-permanent (db (wb-init skip)) (challenge id)
                            (z q) (xs (wb-inputs (wb-run seed 1 todo (wb-init skip) nil)))))
           :in-theory (disable j-gen j-status wb-run wb-init wb-inputs j-exec)))
  :rule-classes nil)

;; The command projection is an actual J-EXEC prefix. Apply policy safety
;; to an arbitrary next operation, including either completion race order.
(defthm wb-next-policy
  (let* ((db (wb-after seed skip todo)) (reg (j-reg (car q) db))
         (tag (j-tag q x now *j-map* db)) (post (j-next q x now db)))
    (and (implies tag (and (j-gate q x now *j-map* db) (j-safe tag q x now reg)))
         (implies (j-replay q x now db) (member-equal (j-key q x) (cdr post)))
         (implies (not tag) (equal (car post) (car db)))
         (j-transition tag q x now (j-row q reg) (j-row q (j-reg (car q) post)))))
  :hints (("Goal" :use ((:instance j-joint-conformance
                            (serial 0) (db (wb-init skip))
                            (xs (wb-inputs (wb-run seed 1 todo (wb-init skip) nil))))
                         (:instance wb-starts-valid (peer (car q)) (serial 0)))
           :in-theory (union-theories '(wb-after wb-exact-execution)
                                      (theory 'minimal-theory))))
  :rule-classes nil)
