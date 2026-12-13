; Shared database operations for the separate W5.10c candidates.
(in-package "ACL2")
(include-book "../w510b/run")

(defun v-refuse (q x now db)
  (if (j-replay q x now db) (cons (car db) (cons (j-key q x) (cdr db))) db))

(defthm v-refuse-frame
  (and (equal (car (v-refuse q x now db)) (car db))
       (equal (j-reg peer (v-refuse q x now db)) (j-reg peer db))
       (implies (j-replay q x now db)
                (member-equal (j-key q x) (cdr (v-refuse q x now db)))))
  :hints (("Goal" :in-theory (disable j-replay j-key))))

(in-theory (disable v-refuse))

; An OPAQUE-local write shares the registration and replay prestate
; with the base commit and leaves the FIDO2 lane untouched.
(defun v-work (q w db)
  (let* ((a (j-reg (car q) db))
         (row (car a))
         (cell (cons (j-rework (j-s row) w) (cdar row)))
         (post (cons (cons cell (cdr row)) (cdr a))))
    (cons (acons (car q) post (car db)) (cdr db))))

(defthm v-work-projection
  (let ((a (j-reg (car q) db))
        (b (j-reg (car q) (v-work q w db))))
    (and (equal (cdr b) (cdr a))
         (equal (cdr (car b)) (cdr (car a)))
         (equal (cdar (car b)) (cdar (car a)))
         (equal (g7-work (j-s (car b))) w)
         (equal (g7-g (j-s (car b))) (g7-g (j-s (car a))))
         (equal (g7-record (j-s (car b))) (g7-record (j-s (car a))))
         (equal (g7-spent (j-s (car b))) (g7-spent (j-s (car a))))
         (equal (g7-revoked (j-s (car b))) (g7-revoked (j-s (car a))))
         (equal (cdr (v-work q w db)) (cdr db))))
  :hints (("Goal" :in-theory (enable g7-work g7-g g7-record g7-revoked g7-spent))))

(defthm v-work-foreign
  (implies (not (equal peer (car q)))
           (equal (j-reg peer (v-work q w db)) (j-reg peer db))))

(defthm v-work-pair
  (implies (and (j-pair serial (j-reg peer db)) (j5-ok w))
           (j-pair serial (j-reg peer (v-work q w db))))
  :hints (("Goal" :cases ((equal peer (car q)))
           :in-theory (disable j-rework g7-work j5-ok w5f-aligned))))

(defthm v-work-target
  (implies (g7-opaque q)
           (let ((a (j-at q db)) (b (j-at q (v-work q w db))))
             (and (equal (g7-work (j-s b)) w)
                  (equal (j-gen q (v-work q w db)) (j-gen q db))
                  (equal (g7-record (j-s b)) (g7-record (j-s a)))
                  (equal (j-fs b) (j-fs a))
                  (equal (j-ended b) (j-ended a))
                  (equal (j-other q (j-reg (car q) (v-work q w db)))
                         (j-other q (j-reg (car q) db))))))
  :hints (("Goal" :in-theory (disable v-work j-reg j-s g7-work g7-g g7-record))))

(defthm v-work-replay
  (equal (cdr (v-work q w db)) (cdr db)))

(in-theory (disable v-work))

(defthm v-at-ok
  (implies (j-pair serial (j-reg (car q) db))
           (j5-ok (g7-work (j-s (j-at q db)))))
  :hints (("Goal" :in-theory (disable j-reg j-s g7-work j5-ok w5f-aligned)))
  :rule-classes nil)

(defun v-base (serial q x now db)
  (let* ((tag (j-tag q x now *j-map* db))
         (reg (j-reg (car q) db))
         (a (j-row q reg))
         (b (j-at q (j-next q x now db))))
    (and (j-pair serial (j-reg (car q) (j-next q x now db)))
         (implies tag (and (j-gate q x now *j-map* db) (j-safe tag q x now reg)))
         (j-transition tag q x now a b)
         (implies (j-replay q x now db) (member-equal (j-key q x) (cdr (j-next q x now db))))
         (implies (not tag) (equal (car (j-next q x now db)) (car db)))
         (if (eq tag :revoke)
             (and (j-dead (j-reg (car q) (j-next q x now db)))
                  (j-removed a b)
                  (j-removed (j-other q reg) (j-other q (j-reg (car q) (j-next q x now db))))
                  (j-transition :revoke (j-peer-slot q) x now (j-other q reg)
                                (j-other q (j-reg (car q) (j-next q x now db)))))
           (equal (j-other q reg) (j-other q (j-reg (car q) (j-next q x now db)))))
         (implies (eq tag :unlock) (equal (nth 7 x) (j-lock q (j-s a))))
         (implies (j-admitp tag)
                  (and (j-compatible q x now reg)
                       (equal (j-old q (j-next q x now db)) (j-new q (car x) now (j-s a)))))
         (implies (j-close-id (j-old q db) (j-old q (j-next q x now db))) (j-erasure a b)))))

(defthm v-base-conforms
  (implies (j-pair serial (j-reg (car q) db)) (v-base serial q x now db))
  :hints (("Goal" :use ((:instance j-joint-conformance (xs nil)))
           :in-theory (union-theories '(v-base j-exec j-at)
                                     (theory 'minimal-theory))))
  :rule-classes nil)
