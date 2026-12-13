; Composition of the five separately selected candidate transitions.
(in-package "ACL2")
(include-book "v-history")

(defun v-next (candidate q x now db)
  (case candidate
    (:auto (v-auto-next q x now db))
    (:down (v-down-next q x now db))
    (otherwise (v-other-next candidate q x now db))))

(defun v-exec (candidate xs db)
  (if (atom xs) db
    (v-exec candidate (cdr xs) (v-next candidate (caar xs) (cadar xs) (caddar xs) db))))

(local
 (defthm v-other-charged-candidate
   (implies (and (eq (caar x) :registration-evaluate)
                 (eq (v-other-tag candidate q x now db) :charged))
            (equal candidate :other-charged))
   :hints (("Goal" :in-theory (disable v-other-gate j-at j-s g7-work g7-budget
                                      g7-can-reserve g7-opaque g7-blocked po-c
                                      v-other-provider v-other-subject)))
   :rule-classes nil))

(defthm v-other-preserves
  (implies (j-pair serial (j-reg peer db))
           (j-pair serial (j-reg peer (v-other-next candidate q x now db))))
  :hints (("Goal" :cases ((equal peer (car q)))
           :use (v-other-charged-candidate v-other-charged-joint)
           :in-theory (disable j-pair j-reg j-next j-at j-s v-other-tag
                               g7-work g7-budget g7-close-attempt v-other-released)))
  :rule-classes nil)

(defthm v-step-preserves
  (implies (j-pair serial (j-reg peer db))
           (j-pair serial (j-reg peer (v-next candidate q x now db))))
  :hints (("Goal" :use (v-auto-preserves v-down-preserves v-other-preserves)
           :in-theory (disable j-pair j-reg v-auto-next v-down-next v-other-next))))

(defthm v-arbitrary-prefix-pair
  (implies (j-pair serial (j-reg peer db))
           (j-pair serial (j-reg peer (v-exec candidate xs db))))
  :hints (("Goal" :induct (v-exec candidate xs db)
           :in-theory (disable j-pair j-reg v-next))))

; The selected transition shares the same prestate as the unchanged
; clauses. AUTO additionally arms a timer on an admitted reservation.
(defun v-standard (candidate q x now db)
  (case candidate
    (:auto (and (not (eq (caar x) :unlock))
                (not (v-auto-due q x now db))
                (not (v-auto-arm q x now db))))
    (:down (not (v-down-veto q x now db)))
    (otherwise (not (eq (caar x) :registration-evaluate)))))

(defthm v-common-clauses-at-prefix
  (let ((pre (v-exec candidate xs db)))
    (implies (and (j-pair serial (j-reg (car q) db))
                  (v-standard candidate q x now pre))
             (and (equal (v-next candidate q x now pre) (j-next q x now pre))
                  (v-base serial q x now pre))))
  :hints (("Goal"
           :use ((:instance v-base-conforms (db (v-exec candidate xs db))))
           :in-theory (disable v-exec j-reg j-pair j-next v-auto-due v-auto-arm
                               v-down-veto j-at j-s g7-work g7-budget v-base)))
  :rule-classes nil)

(defthm v-auto-arm-projection
  (let* ((a (j-next q x now db)) (b (v-auto-next q x now db))
         (w (g7-work (j-s (j-at q a)))) (z (g7-work (j-s (j-at q b)))))
    (implies (and (not (eq (caar x) :unlock)) (not (v-auto-due q x now db))
                  (v-auto-arm q x now db))
             (and (equal (g7-at k z)
                         (if (eq k :timed-lock) (v-auto-lock q now w) (g7-at k w)))
                  (equal (cdr b) (cdr a))
                  (equal (j-gen q b) (j-gen q a))
                  (equal (g7-record (j-s (j-at q b))) (g7-record (j-s (j-at q a))))
                  (equal (j-other q (j-reg (car q) b)) (j-other q (j-reg (car q) a))))))
  :hints (("Goal" :in-theory (disable j-reg j-pair j-at j-s j-gen j-tag j-next
                                     v-auto-due v-auto-lock g7-work g7-g g7-record
                                     po-c nk-short g7-budget g7-opaque)))
  :rule-classes nil)

; DOWN bounds a selected slot over any history whose commands address
; that slot. The pair invariant above also covers other registrations.
(defun v-slot-inputs (q xs)
  (if (atom xs) t
    (and (equal q (caar xs)) (v-slot-inputs q (cdr xs)))))

(local
 (defthm v-down-step-bound
   (implies (and (j-pair serial (j-reg (car q) db)) (v-down-bound q db))
            (v-down-bound q (v-next :down q x now db)))
   :hints (("Goal" :use v-down-joint
            :in-theory (union-theories '(v-next) (theory 'minimal-theory))))))

(defthm v-down-arbitrary-prefix-bound
  (implies (and (j-pair serial (j-reg (car q) db)) (v-down-bound q db)
                (v-slot-inputs q xs))
           (v-down-bound q (v-exec :down xs db)))
  :hints (("Goal" :induct (v-exec :down xs db)
           :in-theory (disable j-pair j-reg v-down-bound v-next)))
  :rule-classes nil)

; The exceptional transitions are checked at the poststate of the same
; arbitrary execution used for the base obligations above.
(defthm v-auto-expiry-at-prefix
  (let* ((pre (v-exec :auto xs db))
         (post (v-next :auto q x now pre))
         (a (j-count (j-at q pre))) (b (j-count (j-at q post))))
    (implies (and (j-pair serial (j-reg (car q) db))
                  (v-auto-due q x now pre))
             (and (eq (v-auto-tag q x now pre) :reopen-auto)
                  (j-gate q x now *j-map* pre)
                  (equal (po-c b) (po-c a))
                  (equal (po-i b) (po-i a))
                  (equal (po-h b) (+ 1 (po-h a)))
                  (equal (j-gen q post) (j-gen q pre))
                  (equal (j-old q post) (j-old q pre))
                  (not (nth 7 x)))))
  :hints (("Goal"
           :use ((:instance v-auto-joint (db (v-exec :auto xs db)))
                 (:instance v-arbitrary-prefix-pair (candidate :auto) (peer (car q))))
           :in-theory (union-theories '(v-next j-count) (theory 'minimal-theory))))
  :rule-classes nil)

(defthm v-other-charged-at-prefix
  (let* ((pre (v-exec :other-charged xs db))
         (post (v-next :other-charged q x now pre))
         (a (j-count (j-at q pre))) (b (j-count (j-at q post)))
         (obs (v-other-observation :other-charged q x now pre)))
    (implies (and (j-pair serial (j-reg (car q) db))
                  (eq (caar x) :registration-evaluate)
                  (eq (v-other-tag :other-charged q x now pre) :charged))
             (and (eq (car obs) :charged) (cadddr obs) (equal (cadr obs) (caddr obs))
                  (eq (nk-phase (nth 4 obs)) :reserved)
                  (equal (po-c b) (+ 1 (po-c a))) (equal (po-i b) (po-i a))
                  (equal (po-h b) (po-h a)) (equal (j-gen q post) (j-gen q pre))
                  (equal (j-old q post) (j-old q pre))
                  (member-equal (j-key q x) (cdr post)))))
  :hints (("Goal"
           :use ((:instance v-other-charged-joint (db (v-exec :other-charged xs db)))
                 (:instance v-arbitrary-prefix-pair (candidate :other-charged) (peer (car q))))
           :in-theory (union-theories '(v-next j-count eq) (theory 'minimal-theory))))
  :rule-classes nil)

(defthm v-other-independent-at-prefix
  (let* ((pre (v-exec :other-independent xs db))
         (post (v-next :other-independent q x now pre))
         (obs (v-other-observation :other-independent q x now pre)))
    (implies (eq (car obs) :independent)
             (and (cadddr obs) (nth 5 obs) (not (equal (cadr obs) (caddr obs)))
                  (equal (car post) (car pre))
                  (member-equal (j-key q x) (cdr post)))))
  :hints (("Goal" :use ((:instance v-other-independent-conformance
                                   (db (v-exec :other-independent xs db))))
           :in-theory (union-theories '(v-next v-other-provider eq) (theory 'minimal-theory))))
  :rule-classes nil)

(defthm v-other-refused-at-prefix
  (let* ((pre (v-exec :other-refused xs db))
         (post (v-next :other-refused q x now pre))
         (obs (v-other-observation :other-refused q x now pre)))
    (implies (eq (caar x) :registration-evaluate)
             (and (eq (car obs) :refused) (not (cadddr obs))
                  (equal (car post) (car pre)))))
  :hints (("Goal" :use ((:instance v-other-refusal-conformance
                                   (db (v-exec :other-refused xs db))))
           :in-theory (union-theories '(v-next eq) (theory 'minimal-theory))))
  :rule-classes nil)

; The DOWN bound also survives commands on the sibling lane or a
; different registration. A registration-wide revoke resets both rows.
(local
 (defthm v-down-selected-slot-bound
   (implies (and (j-pair serial (j-reg (car z) db)) (v-down-bound z db))
            (v-down-bound z (v-next :down q x now db)))
   :hints (("Goal"
            :cases ((equal (car z) (car q)))
            :use (v-down-joint
                  (:instance j-counters (modes *j-map*))
                  (:instance j-other-frame (modes *j-map*) (peer (car z))))
            :in-theory (e/d (j-next j-exact j-at j-row j-other v-down-bound)
                             (j-current-frame j-other-frame j-write j-commit j-tag
                              j-reg j-s j-pair j-replay j-count j5-ok v-base
                              v-refuse v-down-veto v-down-tag po-i po-c po-h g7-opaque))))))

(defthm v-down-interleaved-prefix-bound
  (implies (and (j-pair serial (j-reg (car q) db)) (v-down-bound q db))
           (v-down-bound q (v-exec :down xs db)))
  :hints (("Goal" :induct (v-exec :down xs db)
           :in-theory (disable j-pair j-reg v-down-bound v-next)))
  :rule-classes nil)
