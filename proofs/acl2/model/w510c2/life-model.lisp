;; The W5.10a policy effects at the selected registration and slot.
(in-package "ACL2")
(include-book "../w510/sessions")

(local (in-theory (disable j-next j-commit j-tag j-choose j-gate j-reg
                           j-at j-row j-write j-other j-old j-past
                           j-lane j-cell j-fnext j-fs j-ended j-s j-retire
                           j5-step j5-enabled w5f-step g7-budget g7-work
                           g7-record g7-g g7-revoked j-erasure
                           j-session j-sid j-new j-compatible)))

(local
 (defthm c2-life-current-row
   (equal (j-at q (j-commit q x now modes db))
          (j-target (j-tag q x now modes db) q x now (j-at q db)))
   :hints (("Goal" :use (j-current-frame
                         (:instance j-write-row
                                    (tag (j-tag q x now modes db))
                                    (reg (j-reg (car q) db))))
            :in-theory (e/d (j-at) (j-current-frame j-write-row))))))

(local
 (defthm c2-life-controls-drop-session
   (implies (member-eq tag '(:end :block))
            (let* ((a (j-s row))
                   (b (j-s (j-lane tag q e id now row)))
                   (w (g7-work b)))
              (and (not (j-session b))
                   (not (g7-at :offers w))
                   (equal (g7-record b) (g7-record a))
                   (equal (g7-g b) (g7-g a))
                   (equal (g7-budget w) (g7-budget (g7-work a)))
                   (iff (g7-blocked b) (or (eq tag :block) (g7-blocked a))))))
   :hints (("Goal" :in-theory
            (enable j-s j-finish j-btag j-admitp j5-step j5-enabled j-session
                    g7-blocked g7-budget)))))

(defthm c2-life-model-control
  (let* ((tag (j-tag q x now *j-map* db))
         (post (j-next q x now db))
         (before (j-at q db))
         (after (j-at q post))
         (a (j-s before))
         (b (j-s after)))
    (implies (member-eq tag '(:end :block))
             (and (not (j-old q post))
                  (not (g7-at :offers (g7-work b)))
                  (equal (g7-record b) (g7-record a))
                  (equal (g7-g b) (g7-g a))
                  (equal (g7-budget (g7-work b)) (g7-budget (g7-work a)))
                  (iff (g7-blocked b) (or (eq tag :block) (g7-blocked a)))
                  (implies (j-old q db)
                           (and (j-past q (j-sid (j-old q db)) post)
                                (equal (j-erasure before after)
                                       (list :server (j-sid (j-old q db))
                                             :session-material)))))))
  :hints (("Goal" :use ((:instance j-end-commit (modes *j-map*))
                 (:instance c2-life-controls-drop-session
                            (tag (j-tag q x now *j-map* db))
                            (e (j-cmd (j-tag q x now *j-map* db) (car x)))
                            (id (nth 8 x)) (row (j-at q db))))
           :in-theory (e/d (j-next j-target j-old j-sid)
                           (j-cmd c2-life-controls-drop-session))))
  :rule-classes nil)

(defthm c2-life-model-block-choice
  (let* ((s (j-s (j-at q db)))
         (tag (j-tag q x now *j-map* db)))
    (implies (eq (caar x) :block)
             (iff (eq tag :block)
                  (and (g7-slotp q) (j-reg (car q) db)
                       (not (j-dead (j-reg (car q) db)))
                       (natp now) (g7-current q (car x) s)
                       (not (g7-opaque q)) (posp (g7-g s))
                       (equal (nth 7 x) (list :policy-block q (g7-g s)))))))
  :hints (("Goal" :in-theory
           (enable j-tag j-gate j-choose j-admin j-admin-ok j-at)))
  :rule-classes nil)

(defthm c2-life-model-end-choice
  (let* ((row (j-at q db))
         (s (j-s row))
         (tag (j-tag q x now *j-map* db)))
    (implies (eq (caar x) :end)
             (iff (eq tag :end)
                  (and (g7-slotp q) (j-reg (car q) db)
                       (not (j-dead (j-reg (car q) db)))
                       (natp now) (g7-current q (car x) s)
                       (j-replay q x now db) (eq (cadr x) :2fa)
                       (j-eligible (cadddr (car x)) now row)))))
  :hints (("Goal" :in-theory
           (e/d (j-tag j-gate j-choose j-admin j-mode j-required j-at)
                (j-replay j-eligible))))
  :rule-classes nil)

(defthm c2-life-model-block-cancels-ceremony
  (let* ((fs (j-fs (j-at q db)))
         (next (j-fs (j-at q (j-next q x now db))))
         (id (caadar fs)))
    (implies (eq (j-tag q x now *j-map* db) :block)
             (and (not (car next))
                  (implies (and (car fs) (eq (fi-state id (cdr fs)) :live))
                           (eq (fi-state id (cdr next)) :cancelled)))))
  :hints (("Goal" :use ((:instance w5f-conforms
                                    (op :invalidate) (authenticated t) (verified t)
                                    (scope (list q (g7-g (j-s (j-at q db)))))
                                    (run (cadddr (j-cmd :block (car x))))
                                    (fs (j-fs (j-at q db)))))
           :in-theory (e/d (j-next j-fnext j-fop j-target w5f-effect)
                           (j-cmd fi-state
                            w5f-enabled w5f-accept w5f-bound w5f-cancel w5f-expire))))
  :rule-classes nil)

;; Independent verified factor and admission inputs for a matched open.
(defund c2-life-model-open-ready (q x now db)
  (let* ((e (car x))
         (reg (j-reg (car q) db))
         (row (j-row q reg))
         (s (j-s row))
         (r (cadddr e))
         (g (g7-g s)))
    (and (eq (car e) :open)
         (j-gate q x now *j-map* db)
         (posp g) (not (g7-blocked s))
         (j-compatible q x now reg)
         (if (g7-opaque q)
             (j5-success q e now s)
           (and (equal (nth 4 e) (g7-factor q g (g7-record s) r))
                (w5f-bound :accept (list q g) r now t t (j-fs row)))))))

(defthm c2-life-model-open-choice
  (implies (c2-life-model-open-ready q x now db)
           (equal (j-tag q x now *j-map* db)
                  (if (g7-opaque q) :open :f-open)))
  :hints (("Goal" :in-theory
           (e/d (c2-life-model-open-ready j-tag j-choose j-finish-auth)
                (g7-factor j5-success w5f-bound g7-blocked g7-opaque))))
  :rule-classes nil)
