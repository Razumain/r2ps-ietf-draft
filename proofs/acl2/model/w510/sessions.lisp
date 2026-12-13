; PI-7/O2/O3, GOALS 294-298 and 357-377. Pointwise over all
; registrations, including later decisions on a deferred input.
(in-package "ACL2")
(include-book "guards")

(defun j-at (q db) (j-row q (j-reg (car q) db)))
(defun j-old (q db) (j-session (j-s (j-at q db))))
(defun j-past (q sid db) (member-equal sid (j-ended (j-at q db))))
(defun j-invalid (peer db) (j-dead (j-reg peer db)))
(defun j-exec (xs db)
  (if (atom xs) db
    (j-exec (cdr xs) (j-next (caar xs) (cadar xs) (caddar xs) db))))
(defun j-gone (row)
  (and (g7-revoked (j-s row)) (not (g7-work (j-s row))) (not (car (j-fs row)))))
(defun j-removed (row after)
  (and (j-gone after)
       (equal (g7-g (j-s row)) (g7-g (j-s after)))
       (equal (g7-record (j-s row)) (g7-record (j-s after)))
       (implies (j-session (j-s row))
                (and (j-erasure row after)
                     (member-equal (j-sid (j-session (j-s row))) (j-ended after))))))

(local (in-theory (disable j-gate j-reg j-commit j-tag j-choose j-replay j-mode
                           j-cell j-fnext j-fop j-s j-fs j-ended j-sid j-session
                           j-eligible j-compatible j-row j-other j-dead j-lane
                           j-target j-cmd j-write j-peer-slot j-retire
                           j-admitp j-finish j-btag j-new j5-step j5-enabled
                           g7-opaque g7-g g7-record g7-work g7-revoked)))
(local (defthm j-s-fields
  (and (equal (j-new q e now (caar row)) (j-new q e now (j-s row)))
       (equal (g7-work (caar row)) (g7-work (j-s row)))
       (equal (g7-g (caar row)) (g7-g (j-s row)))
       (equal (g7-record (caar row)) (g7-record (j-s row))))
  :hints (("Goal" :in-theory (enable j-s)))))
(local
 (defthm j-empty-session (not (g7-at :session nil))
   :hints (("Goal" :in-theory (enable g7-at)))))
(local
 (defthm j-invalid-fs
   (not (car (j-fnext :revoke q e now row)))
   :hints (("Goal" :in-theory (e/d (j-fnext j-fop)
                                    (fi-state w5f-matches))))))
(local
 (defthm j-no-session
   (not (j-session (car (j-cell :revoke q e id now st))))
   :hints (("Goal" :in-theory (enable j-session)))))
(local
 (defthm j-sid-nonempty
   (iff (j-sid a) a)
   :hints (("Goal" :in-theory (enable j-sid)))))
(defthm j-revoke-row
  (j-removed row (j-target :revoke q x now row))
  :hints (("Goal"
           :use ((:instance j-terminal (tag :revoke) (e (j-cmd :revoke (car x)))
                            (id (nth 8 x)) (old nil)))
           :in-theory (e/d (j-target) (j-erasure))))
  :rule-classes nil)
(defthm j-both
  (implies (eq (j-tag q x now modes db) :revoke)
           (let* ((a (j-reg (car q) db))
                  (b (j-reg (car q) (j-commit q x now modes db))))
             (and (j-dead b)
                  (j-removed (j-row q a) (j-row q b))
                  (j-removed (j-other q a) (j-other q b)))))
  :hints (("Goal" :in-theory (disable j-removed)
           :use ((:instance j-revoke-row (row (j-row q (j-reg (car q) db))))
                 (:instance j-revoke-row (q (j-peer-slot q))
                            (row (j-other q (j-reg (car q) db)))))))
  :rule-classes nil)

(defthm j-no-return
  (implies (j-invalid (car q) db) (not (j-tag q x now modes db)))
  :hints (("Goal" :use j-checked :in-theory (disable j-admin))))
(defthm j-invalid-step
  (implies (j-invalid peer db) (j-invalid peer (j-next q x now db)))
  :hints (("Goal" :cases ((equal peer (car q)))
           :use ((:instance j-no-return (modes *j-map*))))))
(defthm j-invalid-forever
  (implies (j-invalid peer db) (j-invalid peer (j-exec xs db)))
  :hints (("Goal" :induct (j-exec xs db) :in-theory (disable j-invalid j-next))))
(defthm j-revoked-rejects
  (implies (and (eq (j-tag q x now *j-map* db) :revoke)
                (equal (car z) (car q)))
           (not (j-tag z y later *j-map* (j-exec xs (j-next q x now db)))))
  :hints (("Goal"
           :use ((:instance j-both (modes *j-map*))
                 (:instance j-invalid-forever (peer (car q)) (db (j-next q x now db)))
                 (:instance j-no-return (q z) (x y) (now later) (modes *j-map*)
                            (db (j-exec xs (j-next q x now db)))))
           :in-theory (disable j-removed j-exec j-no-return j-invalid-forever)))
  :rule-classes nil)

(local
 (defthm j-retains
   (implies (member-equal sid (j-ended row))
            (member-equal sid (j-ended (j-target tag q x now row))))
   :hints (("Goal" :in-theory (enable j-target j-retire)))))
(local
 (defthm j-kept
   (implies (member-equal sid (j-ended (j-row z reg)))
            (member-equal sid (j-ended (j-row z (j-write tag q x now reg)))))
   :hints (("Goal" :in-theory (enable j-row j-write j-other)))))
(defthm j-end-step
  (implies (j-past z sid db) (j-past z sid (j-next q x now db)))
  :hints (("Goal" :cases ((equal (car z) (car q))))))
(defthm j-end-forever
  (implies (j-past z sid db) (j-past z sid (j-exec xs db)))
  :hints (("Goal" :induct (j-exec xs db) :in-theory (disable j-past j-next))))
(defthm j-end-commit
  (let* ((after (j-commit q x now modes db))
         (sid (j-close-id (j-old q db) (j-old q after))))
    (implies sid
             (and (j-past q sid after)
                  (equal (j-erasure (j-at q db) (j-at q after))
                         (list :server sid :session-material)))))
  :hints (("Goal" :in-theory (enable j-target j-retire)))
  :rule-classes nil)
(defthm j-deferred-rejected
  (let ((sid (j-sid (cadddr (car x)))))
    (implies (j-past q sid db)
             (not (eq (j-tag q x now modes db) :private))))
  :hints (("Goal" :use j-dispatch :in-theory (enable j-eligible)))
  :rule-classes nil)

; Only successful admission writes a new session. Independent expiry,
; failed update disposition and a permanent block are separate causes.
(local
 (defthm j-install-session
   (implies (j-admitp tag)
            (equal (j-session (j-s (j-lane tag q e id now row)))
                   (j-new q e now (j-s row))))
   :hints (("Goal" :in-theory (e/d (j-finish j-admitp j-session)
                                    (g7-end-work g7-start-work))))))
(local
 (defthm j-failed-session
   (implies (member-eq tag '(:fail :decline :f-decline))
            (equal (j-session (j-s (j-lane tag q e id now row)))
                   (j-session (j-s row))))
   :hints (("Goal" :use ((:instance j5-session-frame (tag :decline) (x e) (s (j-s row))))
            :in-theory (e/d (j-finish j-admitp j-btag j-session j5-step j5-enabled)
                            (j5-live j5-success g7-current nk-step g7-budget))))))
(defthm j-denied
  (let ((tag (j-tag q x now modes db)) (after (j-commit q x now modes db)))
    (implies (member-eq tag '(:fail :decline :f-decline))
             (and (not (j-ok tag))
                  (equal (j-old q after) (j-old q db))
                  (equal (j-other q (j-reg (car q) after))
                         (j-other q (j-reg (car q) db))))))
  :hints (("Goal" :in-theory (e/d (j-target) (j-lane-s))))
  :rule-classes nil)
(defthm j-displaces
  (let* ((tag (j-tag q x now modes db)) (after (j-commit q x now modes db))
         (b (j-old q after)))
    (implies (j-admitp tag)
             (and (j-compatible q x now (j-reg (car q) db))
                  (equal b (j-new q (car x) now (j-s (j-at q db))))
                  (equal (j-other q (j-reg (car q) after))
                         (j-other q (j-reg (car q) db))))))
  :hints (("Goal" :use j-checked
           :in-theory (e/d (j-safe j-auth-post j-target j-admitp j-cmd)
                           (j-new j-lane-s w5f-bound j5-success g7-live-service w5f-enabled
                            g7-begin ga-input g7-factor))))
  :rule-classes nil)
(defthm j-no-transfer
  (let* ((tag (j-tag q x now modes db)) (after (j-commit q x now modes db))
         (a (j-old q db)) (b (j-old q after)))
    (implies (and a (j-admitp tag))
             (and (eq (car a) :ordinary) (equal (cadr a) q)
                  (or (eq (car b) :2fa_update) (nth 6 x))
                  (not (equal (j-sid a) (j-sid b)))
                  (not (member-equal (j-sid b) (j-ended (j-at q db))))
                  (j-past q (j-sid a) after)
                  (j-erasure (j-at q db) (j-at q after)))))
  :hints (("Goal" :use (j-displaces j-end-commit)
           :in-theory (e/d (j-compatible) (j-new j-erasure))))
  :rule-classes nil)
