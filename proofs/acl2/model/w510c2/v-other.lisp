; OTHER uses an already occupied OPAQUE slot. This is a registration
; evaluation only. The authority to install remains with G7.
(in-package "ACL2")
(include-book "v-core")
(include-book "../opa-domain")

(defun v-other-subject (q s)
  (let ((record (g7-record s)))
    (list :oprf-seed (caar q) q (caddar q) (g7-g s) record (caadr record))))

(defun v-other-provider (s run)
  (list :provider-separation (oa-subject s) (oa-key s) (cadr (oa-reg-eval s run)) run))

(defun v-other-gate (q x now db)
  (let ((s (j-s (j-at q db))))
    (and (eq (caar x) :registration-evaluate)
         (g7-opaque q) (g7-current q (car x) s) (posp (g7-g s)) (g7-record s)
         (j-reg (car q) db) (not (j-dead (j-reg (car q) db)))
         (j-replay q x now db) (eq (cadr x) :1fa)
         (posp (car (cadddr (car x))))
         (equal (cadddr (car x))
                (list (car (cadddr (car x))) :ordinary (+ 10 now))))))

(defthm v-other-gate-scoped
  (implies (v-other-gate q x now db)
           (and (g7-opaque q) (j-replay q x now db)))
  :hints (("Goal" :in-theory (disable j-replay j-at j-s g7-work g7-opaque j-reg))))

(defun v-other-tag (candidate q x now db)
  (let* ((s (j-s (j-at q db))) (w (g7-work s))
         (r (cadddr (car x))) (subject (v-other-subject q s)))
    (if (eq (caar x) :registration-evaluate)
        (and (v-other-gate q x now db)
             (case candidate
               (:other-independent
                (and (equal (nth 8 x) (v-other-provider subject (car r))) :independent))
               (:other-charged
                (and (not (g7-blocked s))
                     ; Leave the last credential attempt available for login.
                     (< (+ 1 (po-c (g7-budget w))) 4)
                     (g7-can-reserve q r now w) :charged))
               (otherwise nil)))
      (j-tag q x now *j-map* db))))

(defun v-other-paid (q x db)
  (let* ((r (cadddr (car x))) (w (g7-work (j-s (j-at q db)))))
    (j5-paid r w)))

(defun v-other-released (q x db)
  (let* ((r (cadddr (car x))) (w (g7-work (j-s (j-at q db)))))
    (g7-reserve q r w)))

(defun v-other-next (candidate q x now db)
  (if (eq (caar x) :registration-evaluate)
      (let ((cache (v-refuse q x now db)))
        (if (eq (v-other-tag candidate q x now db) :charged)
            (v-work q (g7-close-attempt q (cadddr (car x)) (v-other-released q x db)) cache)
          cache))
    (j-next q x now db)))

(defun v-other-observation (candidate q x now db)
  (and (eq (caar x) :registration-evaluate)
       (let* ((s (j-s (j-at q db))) (w (g7-work s)) (b (g7-budget w))
              (r (cadddr (car x))) (subject (v-other-subject q s))
              (active (and (v-other-gate q x now db) (oa-key subject)))
              (tag (v-other-tag candidate q x now db)))
         (case tag
           (:independent
            (let ((out (oa-reg-eval subject (car r))))
              (list tag active (cadr out) out nil (nth 8 x))))
           (:charged
            (let* ((ticket (oa-ticket subject (list :release-other (car r) (nk-epoch b))))
                   (paid (v-other-paid q x db)))
              (list tag active active (oa-result ticket) paid nil)))
           (otherwise (list :refused active nil nil nil nil))))))

(defthm v-other-independent-conformance
  (let* ((obs (v-other-observation :other-independent q x now db))
         (post (v-other-next :other-independent q x now db)))
    (implies (eq (car obs) :independent)
             (and (v-other-gate q x now db)
                  (not (equal (cadr obs) (caddr obs)))
                  (equal (nth 5 obs)
                         (v-other-provider (v-other-subject q (j-s (j-at q db)))
                                           (car (cadddr (car x)))))
                  (cadddr obs) (not (nth 4 obs))
                  (equal (car post) (car db))
                  (member-equal (j-key q x) (cdr post)))))
  :hints (("Goal" :use ((:instance oa-registration-independent
                               (s (v-other-subject q (j-s (j-at q db))))
                               (run (car (cadddr (car x))))))
           :in-theory (disable oa-key oa-reg-eval v-other-provider v-other-subject
                               j-at j-key g7-g g7-record j-tag j-next g7-current
                               j-replay j-reg g7-opaque g7-slotp)))
  :rule-classes nil)

(defthm v-other-refusal-conformance
  (implies (eq (caar x) :registration-evaluate)
           (let* ((obs (v-other-observation :other-refused q x now db))
                  (post (v-other-next :other-refused q x now db)))
             (and (eq (car obs) :refused)
                  (not (caddr obs)) (not (cadddr obs)) (not (nth 4 obs))
                  (equal (car post) (car db))
                  (implies (j-replay q x now db) (member-equal (j-key q x) (cdr post))))))
  :hints (("Goal" :in-theory (disable v-other-gate j-replay oa-key v-other-subject
                                      j-tag j-next j-at j-key)))
  :rule-classes nil)

(defthm v-other-charge-work
  (let* ((before (g7-budget w)) (paid (j5-paid r w))
         (release (g7-reserve q r w)) (after-release (g7-budget release))
         (settled (g7-close-attempt q r release)) (after (g7-budget settled)))
    (implies (and (j5-ok w) (g7-opaque q) (g7-can-reserve q r now w)
                  (< (+ 1 (po-c before)) 4))
             (and (j5-payment r w release)
                  (j5-ok settled) (eq (nk-phase paid) :reserved)
                  (equal (po-c paid) (+ 1 (po-c before)))
                  (equal (po-c after) (po-c paid)) (equal (po-c after-release) (po-c paid))
                  (equal (po-h after) (po-h before)) (equal (po-i after) (po-i before))
                  (equal (g7-at :session settled) (g7-at :session w))
                  (not (g7-at :pending settled)) (not (g7-at :reservation settled)))))
  :hints (("Goal" :in-theory (enable g7-can-reserve g7-budget g7-pa nk-step nk-blocked nk-n nk-k po-shape)))
  :rule-classes nil)

(defthm v-other-charged-gate
  (implies (and (eq (caar x) :registration-evaluate)
                (eq (v-other-tag candidate q x now db) :charged))
           (let* ((w (g7-work (j-s (j-at q db))))
                  (r (cadddr (car x))))
             (and (g7-opaque q) (v-other-gate q x now db)
                  (g7-can-reserve q r now w) (< (+ 1 (po-c (g7-budget w))) 4))))
  :hints (("Goal" :in-theory (disable v-other-gate j-at j-s g7-work g7-budget
                                     g7-can-reserve g7-opaque g7-blocked po-c
                                     v-other-provider v-other-subject))))

(defthm v-other-charged-joint
  (implies (and (eq (caar x) :registration-evaluate)
                (eq (v-other-tag :other-charged q x now db) :charged)
                (j-pair serial (j-reg (car q) db)))
           (let* ((pre (j-at q db)) (w (g7-work (j-s pre)))
                  (post (v-other-next :other-charged q x now db))
                  (z (g7-work (j-s (j-at q post))))
                  (b (g7-budget z))
                  (obs (v-other-observation :other-charged q x now db)))
             (and (j-pair serial (j-reg (car q) post)) (v-other-gate q x now db)
                  (equal (car obs) :charged)
                  (equal (cadr obs) (caddr obs))
                  (cadddr obs)
                  (equal (nk-phase (nth 4 obs)) :reserved)
                  (equal (po-c b) (+ 1 (po-c (g7-budget w))))
                  (equal (po-i b) (po-i (g7-budget w)))
                  (equal (po-h b) (po-h (g7-budget w)))
                  (equal (j-gen q post) (j-gen q db))
                  (equal (g7-record (j-s (j-at q post))) (g7-record (j-s pre)))
                  (equal (j-old q post) (j-old q db))
                  (not (g7-at :pending z))
                  (member-equal (j-key q x) (cdr post)))))
  :hints (("Goal"
           :use (v-at-ok v-other-gate-scoped (:instance v-other-charge-work
                            (w (g7-work (j-s (j-at q db)))) (r (cadddr (car x))))
                 (:instance v-other-charged-gate (candidate :other-charged)))
           :in-theory (e/d (j-old j-session)
                           (j-pair v-other-tag v-other-gate v-work v-refuse
                            j-reg j-s j-fs j-at j-gen j-key j-replay j5-ok w5f-aligned
                            g7-work g7-budget g7-current g7-g g7-record g7-blocked g7-can-reserve
                            j5-payment j5-paid g7-reserve g7-close-attempt g7-opaque
                            oa-key oa-reg-eval oa-ticket oa-subject
                            po-c po-h po-i nk-phase v-other-subject)))
          (and stable-under-simplificationp
               ; Only unfold the remaining read projections. The frame
               ; lemmas already account for the replay-cache write.
               '(:in-theory (union-theories '(j-gen j-at j-row v-refuse-frame car-cons cdr-cons)
                                            (theory 'minimal-theory)))))
  :rule-classes nil)
