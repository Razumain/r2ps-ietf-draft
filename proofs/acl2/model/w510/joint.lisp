; W5.10a, GOALS 1368. One transition and one prestate. Invariant
; hypotheses are initialized and propagated, never conformance or Has.
(in-package "ACL2")
(include-book "view")
(include-book "response")
(include-book "fixtures")

(defun j-good (serial row)
  (and (j5-ok (g7-work (j-s row))) (w5f-aligned serial (j-fs row))))
(defun j-pair (serial reg)
  (and (j-good serial (car reg)) (j-good serial (cadr reg))))
(defthm j-initial
  (and (j-pair serial nil)
       (j-pair serial (j-init (g7-empty) (g7-empty))))
  :hints (("Goal" :in-theory (disable j5-ok w5f-aligned))))

(local (in-theory (disable j5-ok j5-step j5-effect j5-enabled w5f-effect w5f-step
                           w5f-aligned g7-work g7-budget g7-g g7-record g7-opaque
                           j-fnext j-s j-fs j-lane j-cell j-target j-tag j-commit
                           j-write j-row j-other j-reg j-cmd j-btag j-fop
                           j-choose j-gate j-admin-ok j-replay j-admitp j-erasure
                           j-removed j-mode j-eligible j5-success j-session j-ended
                           j-compatible j-close-id j-old j-at j-new)))
(local
 (defthm j-good-lane
   (implies (and (j-good serial row)
                 (implies (eq tag :install) (j-authorized q e id now (car row))))
            (j-good serial (j-lane tag q e id now row)))
   :hints (("Goal"
            :use (j-lane-conforms
                  (:instance w5f-maintains-alignment (id serial) (op (j-fop tag))
                             (scope (list q (g7-g (j-s row)))) (run (cadddr e))
                             (authenticated t) (verified (not (eq tag :fail)))
                             (fs (j-fs row))))
            :in-theory (enable j-effect j-fnext)))))
(local
 (defthm j-good-target
   (implies (and (j-good serial row)
                 (implies (eq tag :install)
                          (j-authorized q (car x) (nth 8 x) now (car row))))
            (j-good serial (j-target tag q x now row)))
   :hints (("Goal" :in-theory (e/d (j-target j-cmd) (j-good))))))
(local
 (defthm j-good-write
   (implies (and (j-pair serial reg)
                 (implies (eq tag :install)
                          (j-authorized q (car x) (nth 8 x) now (car (j-row q reg)))))
            (j-pair serial (j-write tag q x now reg)))
   :hints (("Goal" :in-theory (e/d (j-row j-other j-write) (j-good j-peer-slot))))))
(defthm j-joint-step
  (implies (j-pair serial (j-reg peer db))
           (j-pair serial (j-reg peer (j-next q x now db))))
  :hints (("Goal" :cases ((equal peer (car q)))
           :use ((:instance j-install-gate (modes *j-map*)))
           :in-theory (disable j-pair))))
(defthm j-all-prefixes
  (implies (j-pair serial (j-reg peer db))
           (j-pair serial (j-reg peer (j-exec xs db))))
  :hints (("Goal" :induct (j-exec xs db) :in-theory (disable j-next j-pair))))

; Compare actual post-state to each module. On a revoke the same prestate
; supplies the companion slot. Neither result assumes admission.
(defund j-transition (tag q x now row post)
  (if tag
      (let ((e (j-cmd tag (car x))) (id (nth 8 x)))
        (and (equal post (j-lane tag q e id now row))
             (j-effect tag q e id now row)))
    (equal post row)))
(local
 (defthm j-target-projection
   (implies (and (j5-ok (g7-work (j-s row)))
                 (implies (eq tag :install)
                          (j-authorized q (car x) (nth 8 x) now (car row))))
            (j-transition tag q x now row (j-target tag q x now row)))
   :hints (("Goal" :in-theory (enable j-transition j-target j-cmd)
            :use ((:instance j-lane-conforms (e (j-cmd tag (car x))) (id (nth 8 x))))))))
(defthm j-shared
  (let* ((tag (j-tag q x now modes db))
         (a (j-reg (car q) db))
         (b (j-reg (car q) (j-commit q x now modes db))))
    (implies (j-pair serial a)
             (and (j-transition tag q x now (j-row q a) (j-row q b))
                  (if (eq tag :revoke)
                      (j-transition :revoke (j-peer-slot q) x now
                                    (j-other q a) (j-other q b))
                    (equal (j-other q b) (j-other q a))))))
  :hints (("Goal" :use (j-install-gate
                        (:instance j-target-projection
                                   (tag (j-tag q x now modes db))
                                   (row (j-row q (j-reg (car q) db))))
                        (:instance j-target-projection (tag :revoke) (q (j-peer-slot q))
                                   (row (j-other q (j-reg (car q) db)))))
           :in-theory (disable j-target-projection))
          (and stable-under-simplificationp
               '(:in-theory (enable j-row j-other))))
  :rule-classes nil)

; Successful verification is never lost on the decline path. In
; particular the open version does not get vetoed by the update guard.
(defthm j-auth-commit
  (let* ((tag (j-tag q x now modes db)) (e (car x))
         (row (j-at q db)) (s (j-s row)))
    (and (implies (member-eq tag '(:open :decline))
                  (j5-enabled tag q e now s))
         (implies (member-eq tag '(:f-open :f-decline))
                  (w5f-accept :accept (list q (g7-g s)) (cadddr e) now t t (j-fs row)))
         (implies (eq tag :fail)
                  (w5f-bound :accept (list q (g7-g s)) (cadddr e) now t nil (j-fs row)))))
  :hints (("Goal" :use j-checked
           :in-theory (e/d (j-safe j-auth-post j-compatible j-admitp j-at j5-success
                             j5-enabled j-session)
                            (j5-live g7-factor g7-before g7-live-service w5f-matches
                             w5f-enabled ga-input g7-begin nk-admit g7-pa j-sid))))
  :rule-classes nil)

; The twelve policy obligations share the same position in an arbitrary
; sequence of serialized commits. The observer comparison is for the
; fixed private call at this very position and any common continuation.
(defthm j-joint-conformance
  (let* ((pre (j-exec xs db)) (m *j-map*) (peer (car q))
         (a (j-reg peer pre)) (tag (j-tag q x now m pre))
         (post (j-next q x now pre)) (b (j-reg peer post))
         (left-x (j-call q g session left nonce iat checks))
         (right-x (j-call q g session right nonce iat checks)))
    (implies (j-pair serial (j-reg peer db))
             (and (j-pair serial b)
                  (implies tag (and (j-gate q x now m pre) (j-safe tag q x now a)))
                  (implies (j-replay q x now pre) (member-equal (j-key q x) (cdr post)))
                  (implies (not tag) (equal (car post) (car pre)))
                  (j-transition tag q x now (j-row q a) (j-row q b))
                  (if (eq tag :revoke)
                      (and (j-dead b) (j-removed (j-row q a) (j-row q b))
                           (j-removed (j-other q a) (j-other q b))
                           (j-transition :revoke (j-peer-slot q) x now
                                         (j-other q a) (j-other q b)))
                    (equal (j-other q a) (j-other q b)))
                  (implies (eq tag :unlock)
                           (equal (nth 7 x) (j-lock q (j-s (j-row q a)))))
                  (implies (j-admitp tag)
                           (and (j-compatible q x now a)
                                (equal (j-old q post) (j-new q (car x) now (j-s (j-at q pre))))))
                  (implies (j-close-id (j-old q pre) (j-old q post))
                           (j-erasure (j-at q pre) (j-at q post)))
                  (equal (j-public-view q left-x now pre) (j-public-view q right-x now pre))
                  (equal (j-follow suffix (j-next q left-x now pre))
                         (j-follow suffix (j-next q right-x now pre))))))
  :hints (("Goal"
           :use ((:instance j-joint-step (db (j-exec xs db)) (peer (car q)))
                 (:instance j-all-prefixes (peer (car q)))
                 (:instance j-shared (db (j-exec xs db)) (modes *j-map*))
                 (:instance j-check-at-commit (db (j-exec xs db)) (modes *j-map*))
                 (:instance j-checked (db (j-exec xs db)) (modes *j-map*))
                 (:instance j-a2 (db (j-exec xs db)) (modes *j-map*) (k nil))
                 (:instance j-both (db (j-exec xs db)) (modes *j-map*))
                 (:instance j-authority (db (j-exec xs db)) (modes *j-map*))
                 (:instance j-displaces (db (j-exec xs db)) (modes *j-map*))
                 (:instance j-end-commit (db (j-exec xs db)) (modes *j-map*))
                 (:instance j-paired-view (db (j-exec xs db)) (a session) (xs suffix)))
           :in-theory (union-theories '(j-next) (theory 'minimal-theory))))
  :rule-classes nil)
