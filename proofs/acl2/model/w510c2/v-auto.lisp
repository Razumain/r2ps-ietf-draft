; AUTO is the expiry-only PI-O1 candidate. The existing timer input
; names the active lock rather than a run or session. The deadline is
; armed by the actual reservation that reaches N below K.
(in-package "ACL2")
(include-book "v-core")

(defun v-auto-lock (q now w)
  (let ((b (g7-budget w)))
    (list :lock q (po-i b) (nk-epoch b) (+ 2 (nfix now)))))

(defund v-auto-due (q x now db)
  (let* ((reg (j-reg (car q) db))
         (s (j-s (j-row q reg))) (w (g7-work s))
         (b (g7-budget w)) (timer (g7-at :timed-lock w)))
    (and (eq (caar x) :timeout) (g7-opaque q)
         (j-gate q x now *j-map* db) (posp (g7-g s)) (not (g7-blocked s))
         (null (nth 7 x)) timer
         (equal (cadddr (car x)) timer)
         (equal (take 4 timer) (list :lock q (po-i b) (nk-epoch b)))
         (natp (nth 4 timer)) (<= (nth 4 timer) now)
         (equal (nk-short b) 2) (< (po-c b) 4)
         (<= (po-c b) (nk-b (+ 1 (po-h b)) *g7-limits*)))))

(defthm v-auto-due-input
  (implies (v-auto-due q x now db)
           (let ((b (j-count (j-at q db))))
             (and (eq (caar x) :timeout) (g7-opaque q)
                  (j-gate q x now *j-map* db) (not (nth 7 x))
                  (equal (nk-short b) 2) (< (po-c b) 4))))
  :hints (("Goal" :in-theory (e/d (v-auto-due j-at j-count)
                                 (j-gate j-reg j-row j-s g7-work g7-budget g7-current
                                  g7-g g7-blocked g7-opaque po-c po-h nk-b nk-short nk-epoch)))))

(defun v-auto-lift (w)
  (let* ((b (g7-budget w))
         (data (list 0 (+ 1 (nk-epoch b)) (nk-serial b) nil)))
    (g7-put :timed-lock nil (g7-clear-attempt (po-move '(:reopen-auto) b data) w))))

(defun v-auto-arm (q x now db)
  (let* ((w (g7-work (j-s (j-at q db))))
         (b (g7-budget w)))
    (and (g7-opaque q) (eq (j-tag q x now *j-map* db) :reserve)
         (equal (nk-short b) 1) (< (+ 1 (po-c b)) 4))))

(defun v-auto-tag (q x now db)
  (cond ((eq (caar x) :unlock) nil)
        ((v-auto-due q x now db) :reopen-auto)
        (t (j-tag q x now *j-map* db))))

(defun v-auto-next (q x now db)
  (cond ((eq (caar x) :unlock) (v-refuse q x now db))
        ((v-auto-due q x now db)
         (v-work q (v-auto-lift (g7-work (j-s (j-at q db)))) db))
        (t
         (let* ((post (j-next q x now db))
                (w (g7-work (j-s (j-at q post)))))
           (if (v-auto-arm q x now db)
               (v-work q (g7-put :timed-lock (v-auto-lock q now w) w) post)
             post)))))

(defthm v-auto-arm-frame
  (implies (j5-ok w) (j5-ok (g7-put :timed-lock timer w)))
  :hints (("Goal" :use ((:instance j5-frame (z (g7-put :timed-lock timer w))))
           :in-theory (e/d (g7-budget) (j5-ok)))))

(defthm v-auto-lift-budget
  (let ((a (g7-budget w)))
    (equal (g7-budget (v-auto-lift w))
           (list (po-i a) (+ 1 (po-h a)) (po-c a) (po-u a)
                 (list 0 (+ 1 (nk-epoch a)) (nk-serial a) nil))))
  :hints (("Goal" :in-theory (enable g7-budget))))

(local
 (defthm v-auto-budget-valid
   (implies (and (j5-valid a) (equal (nk-short a) 2) (< (po-c a) 4))
            (j5-valid (list (po-i a) (+ 1 (po-h a)) (po-c a) (po-u a)
                            (list 0 (+ 1 (nk-epoch a)) (nk-serial a) nil))))
   :hints (("Goal" :in-theory (enable nk-n nk-k po-shape)))))

(local
 (defthm v-auto-lift-reads
   (equal (g7-at k (v-auto-lift w))
          (case k
            (:budget (g7-budget (v-auto-lift w)))
            ((:timed-lock :challenge :pending :reservation) nil)
            (otherwise (g7-at k w))))
   :hints (("Goal" :in-theory (e/d (g7-budget) (v-auto-lift-budget))))))

(defthm v-auto-lift-effect
  (let* ((a (g7-budget w)) (z (v-auto-lift w)) (b (g7-budget z)))
    (implies (and (j5-ok w) (equal (nk-short a) 2) (< (po-c a) 4))
             (and (j5-ok z) (equal (po-c b) (po-c a)) (equal (po-i b) (po-i a))
                  (equal (po-h b) (+ 1 (po-h a))) (equal (nk-epoch b) (+ 1 (nk-epoch a)))
                  (equal (nk-short b) 0) (equal (nk-serial b) (nk-serial a))
                  (equal (g7-at :session z) (g7-at :session w))
                  (equal (g7-at :audit z) (g7-at :audit w))
                  (not (g7-at :pending z)) (not (g7-at :reservation z))
                  (not (g7-at :timed-lock z)))))
  :hints (("Goal" :use ((:instance v-auto-budget-valid (a (g7-budget w))))
           :in-theory (disable v-auto-lift j5-valid g7-budget)))
  :rule-classes nil)

(defthm v-auto-joint
  (implies (and (j-pair serial (j-reg (car q) db)) (v-auto-due q x now db))
           (let* ((a (j-at q db)) (w (g7-work (j-s a)))
                  (post (v-auto-next q x now db)) (b (j-at q post))
                  (z (g7-work (j-s b))))
             (and (j-pair serial (j-reg (car q) post)) (j-gate q x now *j-map* db)
                  (equal (v-auto-tag q x now db) :reopen-auto)
                  (not (nth 7 x)) (equal (g7-at :audit z) (g7-at :audit w))
                  (equal (j-gen q post) (j-gen q db))
                  (equal (g7-record (j-s b)) (g7-record (j-s a)))
                  (equal (j-old q post) (j-old q db)) (equal (cdr post) (cdr db))
                  (equal (j-other q (j-reg (car q) post)) (j-other q (j-reg (car q) db)))
                  (equal (po-c (g7-budget z)) (po-c (g7-budget w)))
                  (equal (po-i (g7-budget z)) (po-i (g7-budget w)))
                  (equal (po-h (g7-budget z)) (+ 1 (po-h (g7-budget w))))
                  (equal (nk-epoch (g7-budget z)) (+ 1 (nk-epoch (g7-budget w))))
                  (equal (nk-short (g7-budget z)) 0)
                  (not (g7-at :pending z)))))
  :hints (("Goal" :use ((:instance v-auto-lift-effect (w (g7-work (j-s (j-at q db)))))
                         v-auto-due-input v-at-ok)
           :in-theory (e/d (j-old j-session j-count)
                         (v-work j-reg j-s j-fs j-at j-gen j-rework j5-ok j-gate w5f-aligned
                          j-next j-tag v-auto-arm v-refuse g7-opaque
                          g7-work g7-budget g7-slotp g7-current g7-g g7-record g7-blocked
                          po-c po-h po-i nk-b nk-short nk-epoch v-auto-lift
                          v-auto-lift-budget))))
  :rule-classes nil)

(defthm v-auto-preserves
  (implies (j-pair serial (j-reg peer db))
           (j-pair serial (j-reg peer (v-auto-next q x now db))))
  :hints (("Goal" :cases ((equal peer (car q)))
           :use ((:instance v-auto-lift-effect (w (g7-work (j-s (j-at q db)))))
                 v-auto-due-input v-at-ok
                 (:instance v-at-ok (db (j-next q x now db)))
                 (:instance j-joint-step)
                 (:instance v-work-pair (w (v-auto-lift (g7-work (j-s (j-at q db)))))))
           :in-theory (e/d (j-count)
                        (v-work j-reg j-s j-fs j-at j5-ok j-next j-tag j-gate w5f-aligned
                         v-auto-arm v-auto-lift v-auto-lift-budget j-replay g7-opaque
                         g7-work g7-budget g7-slotp g7-current g7-g g7-record g7-blocked
                         po-c po-h po-i nk-b nk-short nk-epoch))))
  :rule-classes nil)
