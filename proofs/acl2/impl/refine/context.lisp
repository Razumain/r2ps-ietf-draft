;; W7.4. Context-local state is one atomic cell in the L1 database.
;; This is a proof history, not a physical store retaining old keys.
(in-package "ACL2")
(include-book "rows")
(include-book "../../model/ctx-state")

(local
 (defthm r8-fixed-stage
   (equal (h-get :ctx (h-stage st req now)) (h-get :ctx st))
   :hints (("Goal" :in-theory (enable h-stage h-expire h-finish h-delete)))))

(local
 (defthm r8-fixed-commit
   (equal (h-get :ctx (h-commit st req plan)) (h-get :ctx st))
   :hints (("Goal" :in-theory (enable h-commit h-finish h-delete
                                       h-save h-swap h-evict)))))

(local
 (defthm r8-handle-context
   (equal (h-get :ctx (wp-at 0 (h-handle st wire now obs))) (h-get :ctx st))
   :hints (("Goal" :in-theory (enable wp-at h-handle h-handle-as h-process)))
   :rule-classes nil))

(defthm r8-real-context
  (implies (r-real row)
           (equal (h-get :ctx (h-get :post row))
                  (h-get :ctx (h-get :pre row))))
  :hints (("Goal" :use (r-real-projections
                 (:instance r8-handle-context
                            (st (h-get :pre row)) (wire (h-get :wire row))
                            (now (h-get :now row)) (obs (h-get :obs row))))))
  :rule-classes nil)

;; The trusted receiver fixes c. Read the actual committed state,
;; including replay, ledger and all authorization history, in that c.
(defund r8-state (c db) (cx-read c :state db))

(defund r8-sourced (row db)
  (let ((st (h-get :pre row)))
    (and (r-real row) (h-state-p st)
         (equal st (r8-state (h-get :ctx st) db)))))

(defund r8-writes (row)
  (list (cons :state (h-get :post row))))

(defund r8-put (row db)
  (cx-commit (h-get :ctx (h-get :pre row)) (r8-writes row) db))

(defthm r8-stores-post
  (let* ((ctx (h-get :ctx (h-get :pre row)))
         (post (r8-state ctx (r8-put row db))))
    (implies (r8-sourced row db)
             (and (equal post (wp-at 0 (h-handle (r8-state ctx db)
                                                  (h-get :wire row) (h-get :now row)
                                                  (h-get :obs row))))
                  (equal (h-get :ctx post) ctx))))
  :hints (("Goal" :in-theory (enable r8-state r8-sourced r8-put r8-writes cx-read)
           :use (r-real-projections r8-real-context)))
  :rule-classes nil)

(defthm r8-other-context
  (let ((after (r8-put row db)))
    (implies (and (r8-sourced row db)
                  (not (equal d (h-get :ctx (h-get :pre row)))))
             (and (equal (cx-project d after) (cx-project d db))
                  (equal (cx-read d cell after) (cx-read d cell db))
                  (equal (r-step (r8-state d after) next-wire now obs)
                         (r-step (r8-state d db) next-wire now obs)))))
  :hints (("Goal" :in-theory (e/d (r8-state r8-put)
                                  (cx-commit cx-commit-view))
           :use ((:instance cx-g8b
                            (c (h-get :ctx (h-get :pre row)))
                            (writes (r8-writes row)))
                 (:instance cx-g8b (cell :state)
                            (c (h-get :ctx (h-get :pre row)))
                            (writes (r8-writes row))))))
  :rule-classes nil)

(defun r8-batch (rows)
  (if (atom rows) nil
    (cons (cons (h-get :ctx (h-get :pre (car rows))) (r8-writes (car rows)))
          (r8-batch (cdr rows)))))

(defun r8-run (rows db)
  (if (atom rows) db
    (r8-run (cdr rows) (r8-put (car rows) db))))

(defun r8-serial (rows db)
  (if (atom rows) (not rows)
    (and (r8-sourced (car rows) db)
         (r8-serial (cdr rows) (r8-put (car rows) db)))))

(local
 (defthm r8-run-is-batch
   (equal (r8-run rows db) (cx-apply (r8-batch rows) db))
   :hints (("Goal" :induct (r8-run rows db)
            :in-theory (enable r8-put)))))

;; Deleting other contexts' recorded writes preserves the next whole
;; decision for fixed local inputs. External observations remain inputs.
(defthm r8-interleaved
  (let* ((all (r8-run rows db))
         (own (cx-apply (cx-keep c (r8-batch rows)) db)))
    (implies (r8-serial rows db)
             (and (equal (r8-state c all) (r8-state c own))
                  (equal (r-step (r8-state c all) wire now obs)
                         (r-step (r8-state c own) wire now obs)))))
  :hints (("Goal" :in-theory (e/d (r8-state cx-read) (cx-project-apply))
           :use ((:instance cx-interleave (batch (r8-batch rows)) (d c)))))
  :rule-classes nil)
