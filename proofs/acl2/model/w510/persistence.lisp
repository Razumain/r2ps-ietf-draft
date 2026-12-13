; Consequences for one arbitrarily selected slot, including changes
; made by commands on another slot or on another registration.
(in-package "ACL2")
(include-book "joint")

(defun j-gen (z db) (g7-g (j-s (j-at z db))))
(defun j-status (z challenge db) (fi-state challenge (cdr (j-fs (j-at z db)))))
(defun j-forward (challenge a b)
  (and (<= (g7-g (j-s a)) (g7-g (j-s b)))
       (implies (pf-terminal (fi-state challenge (cdr (j-fs a))))
                (equal (fi-state challenge (cdr (j-fs b)))
                       (fi-state challenge (cdr (j-fs a)))))))
(local (in-theory (disable j-s j-fs j-ended j-at j-reg j-write j-row j-other
                           j-admitp j-lane j-target j-commit j-tag j-choose
                           j-gate j-cell j-cmd j-fnext j-fop j-btag j5-step
                           j5-ok j5-effect j5-enabled w5f-effect w5f-step
                           j-session j-eligible j5-success j-good j-pair
                           g7-opaque g7-g g7-work g7-budget g7-record fi-state
                           pf-terminal j-peer-slot)))
(local
 (defthm j-forward-lane
   (implies (implies (eq tag :install) (j-authorized q e id now (car row)))
            (j-forward challenge row (j-lane tag q e id now row)))
   :hints (("Goal" :cases ((eq tag :install) (eq tag :revoke))
            :use ((:instance w5f-retains-terminal (id challenge)
                             (op (j-fop tag)) (scope (list q (g7-g (j-s row))))
                             (run (cadddr e)) (authenticated t)
                             (verified (not (eq tag :fail))) (fs (j-fs row))))
            :in-theory (enable j-fnext))
           (and stable-under-simplificationp '(:in-theory (enable j-s j-lane j-fnext))))))
(local
 (defthm j-forward-target
   (implies (implies (eq tag :install) (j-authorized q (car x) (nth 8 x) now (car row)))
            (j-forward challenge row (j-target tag q x now row)))
   :hints (("Goal" :in-theory (e/d (j-target j-cmd) (j-forward)))
           (and stable-under-simplificationp '(:in-theory (enable j-forward))))))
(local
 (defthm j-forward-write
   (implies (implies (eq tag :install)
                     (j-authorized q (car x) (nth 8 x) now (car (j-row q reg))))
            (j-forward challenge (j-row z reg) (j-row z (j-write tag q x now reg))))
   :hints (("Goal" :in-theory (e/d (j-row j-other j-write) (j-forward)))
           (and stable-under-simplificationp '(:in-theory (enable j-forward))))))
(defthm j-no-rollback
  (let* ((post (j-next q x now db)) (old (j-status z challenge db)))
    (and (<= (j-gen z db) (j-gen z post))
         (implies (pf-terminal old) (equal (j-status z challenge post) old))))
  :hints (("Goal" :cases ((equal (car z) (car q)))
           :use ((:instance j-install-gate (modes *j-map*))
                 (:instance j-forward-write (reg (j-reg (car q) db))
                            (tag (j-tag q x now *j-map* db))))
           :in-theory (e/d (j-at) (j-forward-write))))
  :rule-classes nil)
(defthm j-permanent
  (let* ((post (j-exec xs db)) (old (j-status z challenge db)))
    (and (<= (j-gen z db) (j-gen z post))
         (implies (pf-terminal old) (equal (j-status z challenge post) old))))
  :hints (("Goal" :induct (j-exec xs db) :in-theory (disable j-next j-gen j-status))
          (and stable-under-simplificationp
               '(:use ((:instance j-no-rollback (q (caar xs)) (x (cadar xs)) (now (caddar xs))))
                 :in-theory (disable j-next j-gen j-status j-exec))))
  :rule-classes nil)

; Count movements in the committed record itself, independently of
; the intermediate accounting state. Recovery/installation starts a
; different generation. Revocation retires the subject. Neither grants
; capacity to the predecessor. Prior snapshots live in the trace.
(defun j-count (row) (g7-budget (g7-work (j-s row))))
(defund j-exact (tag a b)
  (cond ((member-eq tag '(:install :revoke)) (equal b (po-init)))
        ((member-eq tag '(:open :decline))
         (and (equal (po-i b) (+ 1 (po-i a)))
              (equal (po-c b) 0) (equal (po-h b) 0)))
        (t (and (equal (po-i b) (po-i a))
                (equal (po-c b) (if (eq tag :reserve) (+ 1 (po-c a)) (po-c a)))
                (equal (po-h b) (if (eq tag :unlock) (+ 1 (po-h a)) (po-h a)))))))

(local
 (defthm j-movement
   (let ((w (g7-work s)) (z (j5-step tag q e now s)))
     (implies (and (not (member-eq tag '(:install :revoke))) (j5-effect tag q e now s)
                   (implies (member-eq tag '(:open :decline :reserve :unlock))
                            (j5-enabled tag q e now s)))
              (j-exact tag (g7-budget w) (g7-budget z))))
   :hints (("Goal" :in-theory (e/d (j-exact j5-effect)
                                    (j5-paid j5-live g7-unlock-ticket g7-blocked
                                     g7-revoked nk-phase nk-admit nk-serial nk-epoch
                                     nk-short nk-b po-c po-h po-i po-u g7-pa))
            :cases ((eq tag :install) (eq tag :revoke))))
   :rule-classes nil))


(local
 (defthm j-unchanged-budget
   (implies (not (member-eq tag '(:install :revoke)))
            (equal (member-eq (j-btag tag) '(:open :decline :reserve :unlock))
                   (member-eq tag '(:open :decline :reserve :unlock))))
   :hints (("Goal" :in-theory (enable j-btag)))))
(local
 (defthm j-actual-movement
   (implies (and (j-transition tag q x now row post)
                 (implies (member-eq tag '(:open :decline :reserve :unlock))
                          (j5-enabled tag q (car x) now (j-s row))))
            (j-exact tag (j-count row) (j-count post)))
   :hints (("Goal" :use ((:instance j-movement (tag (j-btag tag))
                                    (e (j-cmd tag (car x))) (s (j-s row))))
            :cases ((eq tag :install) (eq tag :revoke))
            :in-theory (e/d (j-transition j-effect j-btag j-exact j-cmd)
                            (j-unchanged-budget j-lane-s po-c po-h po-i po-init)))
           (and stable-under-simplificationp
                '(:in-theory (e/d (g7-budget) (po-init j-lane-s po-c po-h po-i)))))
   :rule-classes nil))

(defthm j-counters
  (let* ((tag (j-tag q x now modes db)) (pre (j-reg (car q) db))
         (post (j-reg (car q) (j-commit q x now modes db))))
    (implies (j-pair serial pre)
             (and (j-exact tag (j-count (j-row q pre)) (j-count (j-row q post)))
                  (j-exact (and (eq tag :revoke) :revoke)
                           (j-count (j-other q pre)) (j-count (j-other q post))))))
  :hints (("Goal"
           :use (j-shared j-auth-commit j-authority j-checked
                 (:instance j-actual-movement
                            (tag (j-tag q x now modes db)) (row (j-row q (j-reg (car q) db)))
                            (post (j-row q (j-reg (car q) (j-commit q x now modes db)))))
                 (:instance j-actual-movement (tag :revoke) (q (j-peer-slot q))
                            (row (j-other q (j-reg (car q) db)))
                            (post (j-other q (j-reg (car q) (j-commit q x now modes db))))))
           :in-theory (e/d (j-at j-safe) (j-count j-lock j-admin w5f-enabled
                               w5f-bound w5f-accept g7-live-service g7-begin ga-input
                               g7-revoke-p g7-blocked j-current-frame j-other-frame)))
          (and stable-under-simplificationp
               '(:in-theory (e/d (j-exact) (j-count j-current-frame po-c po-h po-i)))))
  :rule-classes nil)
