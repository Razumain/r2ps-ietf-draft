; W5.10a  GOALS L302-330, L349-355, L1266, L1347, L1370.
; Installed OPAQUE slot. All uses of its key go through :reserve.
; The protocol supplies checked commands at the serialization point.
; The A3 verifier additionally authenticates the current lock identity.
(in-package "ACL2")
(include-book "../g7-lifecycle")

; H is an experiment parameter, never a gate on unlock or reservation.
(defconst *j5-horizon* 1)
(defun j5-valid (b)
  (and (po-shape b) (nk-aux-ok b *g7-limits*)
       (<= (po-c b) (nk-b (po-h b) *g7-limits*))
       (natp (nk-epoch b)) (natp (nk-serial b))
       (equal (po-u b) 0)
       (or (not (nk-phase b)) (eq (nk-phase b) :released))))

(defun j5-ok (w)
  (let ((b (g7-budget w)) (r (g7-at :pending w)))
    (and (j5-valid b)
         (equal r (g7-at :reservation w))
         (if r (and (eq (nk-phase b) :released)
                    (equal (car r) (nk-serial b)))
           (not (nk-phase b))))))

(defthm j5-frame
  (implies (and (j5-ok w) (equal (g7-budget z) (g7-budget w))
                (equal (g7-at :pending z) (g7-at :pending w))
                (equal (g7-at :reservation z) (g7-at :reservation w)))
           (j5-ok z))
  :hints (("Goal" :in-theory (disable j5-valid g7-budget nk-serial nk-phase)))
  :rule-classes nil)

(defthm j5-ok-nil (j5-ok nil))

(defthm j5-budget
  (implies (j5-valid b)
           (and (<= (po-c b) (min 4 (* 2 (+ 1 (po-h b)))))
                (implies (<= (po-h b) *j5-horizon*)
                         (<= (po-c b) (nk-b *j5-horizon* *g7-limits*)))))
  :hints (("Goal" :in-theory (enable po-shape nk-n nk-k)))
  :rule-classes nil)

; Split the existing verified :open into independent authentication and
; session admission. :decline is a local disposition, never a wire event.
(defun j5-live (q x s)
  (and (g7-current q x s) (g7-opaque q)
       (posp (g7-g s)) (not (g7-blocked s))))
(defun j5-success (q x now s)
  (let ((r (cadddr x)) (w (g7-work s)))
    (and (j5-live q x s) (eq (car x) :open)
         r (equal r (g7-at :pending w))
         (equal r (g7-at :reservation w))
         (g7-before now (caddr r))
         (equal (nth 4 x) (g7-factor q (g7-g s) (g7-record s) r))
         (nk-admit (g7-pa :success r w) (g7-budget w) *g7-limits*))))
(defun j5-enabled (tag q x now s)
  (let ((r (cadddr x)) (w (g7-work s)))
    (and (j5-live q x s)
         (eq (car x) (if (eq tag :decline) :open tag))
         (case tag
           (:reserve (g7-can-reserve q r now w))
           (:close (and r (equal r (g7-at :pending w))))
           (:unlock (g7-may-unlock q x s))
           (:open (and (j5-success q x now s)
                       (not (eq (car (g7-at :session w)) :2fa_update))))
           (:decline (j5-success q x now s))
           (otherwise nil)))))
(defun j5-step (tag q x now s)
  (let ((r (cadddr x)) (w (g7-work s)))
    (if (not (j5-enabled tag q x now s)) w
      (case tag
        (:reserve (g7-reserve q r w))
        (:close (g7-close-attempt q r w))
        (:unlock (g7-unlock r w))
        (:open (g7-open q r s))
        (:decline (g7-clear-attempt
                   (nk-step (g7-pa :success r w) (g7-budget w) *g7-limits*) w))
        (otherwise w)))))

; Inspect the two ordered writes within G7-RESERVE. Admission checks
; short and overall counters, independently of the B(h) conclusion.
(defun j5-paid (r w)
  (nk-step (g7-pa :evaluate-request r w) (g7-budget w) *g7-limits*))
(defun j5-payment (r w z)
  (let ((a (g7-budget w)) (paid (j5-paid r w)) (b (g7-budget z)))
    (and (not (g7-at :pending w))
         (equal (po-c paid) (+ 1 (po-c a)))
         (equal (po-u paid) 1) (eq (nk-phase paid) :reserved)
         (equal (nk-serial paid) (car r))
         (nk-admit (g7-pa :release r w) paid *g7-limits*)
         (equal (po-c b) (po-c paid)) (equal (po-u b) 0)
         (equal (po-i b) (po-i a)) (equal (po-h b) (po-h a))
         (equal (nk-short b) (+ 1 (nk-short a)))
         (equal (nk-epoch b) (nk-epoch a))
         (< (nk-serial a) (nk-serial b))
         (eq (nk-phase b) :released)
         (equal (g7-at :pending z) r)
         (not (nk-admit (g7-pa :release r w) b *g7-limits*)))))
(defun j5-no-refund (a b)
  (and (equal (po-c b) (po-c a)) (equal (po-i b) (po-i a))))
(defun j5-closure (w z)
  (let ((a (g7-budget w)) (b (g7-budget z)))
    (and (j5-no-refund a b)
         (equal (po-h b) (po-h a))
         (equal (nk-short b) (nk-short a))
         (equal (nk-epoch b) (nk-epoch a))
         (not (g7-at :pending z))
         (implies (<= 4 (po-c a))
                  (and (g7-at :blocked z) (not (g7-at :session z)))))))
(defun j5-lift (q s z)
  (let* ((w (g7-work s)) (a (g7-budget w)) (b (g7-budget z)))
    (and (not (g7-revoked s)) (not (g7-blocked s))
         (equal (g7-at :audit z) (g7-unlock-ticket q (g7-g s) w))
         (< (po-c a) 4) (equal (nk-short a) 2)
         (j5-no-refund a b)
         (<= (po-c a) (nk-b (+ 1 (po-h a)) *g7-limits*))
         (equal (po-h b) (+ 1 (po-h a)))
         (equal (nk-epoch b) (+ 1 (nk-epoch a)))
         (equal (nk-short b) 0)
         (not (g7-at :pending z))
         (equal (g7-at :session z) (g7-at :session w)))))
(defun j5-reset (w z)
  (let ((a (g7-budget w)) (b (g7-budget z)))
    (and (equal (po-i b) (+ 1 (po-i a)))
         (equal (po-c b) 0) (equal (po-h b) 0)
         (equal (nk-short b) 0)
         (not (g7-at :pending z)))))
(defun j5-effect (tag q x now s)
  (let* ((w (g7-work s)) (z (j5-step tag q x now s)))
    (if (not (j5-enabled tag q x now s)) (equal z w)
      (and (j5-live q x s)
           (case tag
             (:reserve (j5-payment (cadddr x) w z))
             (:close (j5-closure w z))
             (:unlock (and (equal (cadddr x) (g7-at :audit z))
                           (j5-lift q s z)))
             ((:open :decline)
              (and (j5-success q x now s) (j5-reset w z)
                   (implies (eq tag :decline)
                            (equal (g7-at :session z) (g7-at :session w)))))
             (otherwise nil))))))

; Reduce branch proofs to the actual numeric transition at the leaf.
(local (in-theory (enable nk-n nk-k po-shape)))
(local (in-theory (disable g7-current g7-g g7-before g7-factor
                           g7-record g7-revoked g7-work g7-blocked g7-opaque
                           nk-permanent-block nk-stale-epoch-rejected)))

(local
 (defthm j5-charge-branch
   (implies (and (j5-ok w) (g7-opaque q) (g7-can-reserve q r now w))
            (let ((z (g7-reserve q r w)))
              (and (j5-ok z) (j5-payment r w z))))
   :rule-classes nil))

(local
 (defthm j5-close-branch
   (implies (and (j5-ok w) (g7-opaque q) r (equal r (g7-at :pending w)))
            (let ((z (g7-close-attempt q r w)))
              (and (j5-ok z) (j5-closure w z))))
   :rule-classes nil))

(local
 (defthm j5-unlock-branch
   (implies (and (j5-ok (g7-work s)) (j5-live q x s) (g7-may-unlock q x s))
            (let ((z (g7-unlock (cadddr x) (g7-work s))))
              (and (j5-ok z) (j5-lift q s z)
                   (equal (cadddr x) (g7-at :audit z)))))
   :hints (("Goal" :in-theory (enable g7-current)))
   :rule-classes nil))

(local
 (defthm j5-success-branch
   (implies (and (j5-ok (g7-work s)) (j5-success q x now s))
            (let* ((w (g7-work s))
                   (z (g7-open q (cadddr x) s))
                   (z2 (g7-clear-attempt
                        (nk-step (g7-pa :success (cadddr x) w)
                                 (g7-budget w) *g7-limits*) w)))
              (and (j5-ok z) (j5-ok z2)
                   (j5-reset w z) (j5-reset w z2)
                   (equal (g7-at :session z2) (g7-at :session w)))))
   :rule-classes nil))

(local (in-theory (disable j5-ok j5-payment j5-closure j5-lift
                           j5-reset j5-success g7-may-unlock g7-can-reserve
                           g7-open g7-unlock g7-close-attempt g7-reserve
                           g7-clear-attempt g7-budget g7-pa nk-step)))
(local
 (defthm j5-combined
   (implies (j5-ok (g7-work s))
            (and (j5-ok (j5-step tag q x now s))
                 (j5-effect tag q x now s)))
   :hints (("Goal"
            :use ((:instance j5-charge-branch (w (g7-work s)) (r (cadddr x)))
                  (:instance j5-close-branch (w (g7-work s)) (r (cadddr x)))
                  j5-unlock-branch j5-success-branch)))
   :rule-classes nil))
(defthm j5-preserves
  (implies (j5-ok (g7-work s)) (j5-ok (j5-step tag q x now s)))
  :hints (("Goal" :use j5-combined :in-theory (disable j5-step j5-effect))))
(defthm j5-conformance
  (implies (j5-ok (g7-work s)) (j5-effect tag q x now s))
  :hints (("Goal" :use j5-combined :in-theory (disable j5-step j5-effect)))
  :rule-classes nil)

(defthm j5-session-frame
  (let ((z (j5-step tag q x now s)))
    (implies (or (member-eq tag '(:decline :unlock :reserve))
                 (and (eq tag :close) (not (g7-at :blocked z))))
             (equal (g7-at :session z) (g7-at :session (g7-work s)))))
  :hints (("Goal" :in-theory
           (e/d (g7-reserve g7-unlock g7-close-attempt g7-clear-attempt)
                (nk-blocked j5-enabled))))
  :rule-classes nil)

; A successful reservation strictly advances the serial in this
; generation. No other disposition, even a reset, rewinds it.
(defthm j5-serial-monotone
  (implies (j5-ok (g7-work s))
           (let ((a (nk-serial (g7-budget (g7-work s))))
                 (b (nk-serial (g7-budget (j5-step tag q x now s)))))
             (if (and (eq tag :reserve) (j5-enabled tag q x now s))
                 (< a b) (equal a b))))
  :hints (("Goal"
           :in-theory (e/d (g7-reserve g7-unlock g7-close-attempt g7-open
                             g7-clear-attempt g7-can-reserve g7-budget g7-pa nk-step)
                           (nk-blocked))))
  :rule-classes nil)

; Extra statement-sensitivity checks. Start with one installed generation
; and no outstanding attempt. No W1.8 event or case is added here.
(defconst *j5-q* '((:c0 :client0 :registration :principal) :opaque))
(defconst *j5-record* (list (g7-id *j5-q* 1) '(:run0 :credential)))
(defun j5-sample (w) (g7-state 1 *j5-record* nil nil w))
(defun j5-command (tag serial w)
  (let ((r (list serial :ordinary 110)))
    (case tag
      (:decline (list :open *j5-q* 1 r (g7-factor *j5-q* 1 *j5-record* r)))
      (:unlock (list :unlock *j5-q* 1 (g7-unlock-ticket *j5-q* 1 w)))
      (otherwise (list tag *j5-q* 1 r)))))
(defun j5-do (tag serial now w)
  (j5-step tag *j5-q* (j5-command tag serial w) now (j5-sample w)))
(defun j5-can (tag serial now w)
  (j5-enabled tag *j5-q* (j5-command tag serial w) now (j5-sample w)))
(defun j5-view (w)
  (let ((b (g7-budget w))) (list (po-i b) (po-c b) (po-h b))))

(defthm j5-free-control
  (let* ((busy (j5-do :reserve 1 100 nil))
         (free (j5-do :close 1 100 busy)))
    (and (j5-can :reserve 1 100 nil)
         (j5-payment '(1 :ordinary 110) nil busy)
         (equal (j5-view busy) '(0 1 0))
         (equal (g7-at :pending busy) '(1 :ordinary 110))
         (not (j5-can :reserve 2 100 busy))
         (j5-can :close 1 100 busy)
         (equal (j5-view free) '(0 1 0))
         (equal (nk-short (g7-budget free)) 1)
         (not (g7-at :pending free)) (not (g7-at :reservation free))
         (not (g7-at :audit free))
         (not (j5-can :close 1 100 free))
         (not (j5-can :unlock 0 100 free))
         (j5-can :reserve 2 100 free)))
  :rule-classes nil)

; P3. At N below K, order a current lift and a completion both ways.
(defconst *j5-free* (j5-do :close 1 100 (j5-do :reserve 1 100 nil)))
(defconst *j5-freeze* (j5-do :reserve 2 100 *j5-free*))
(defthm j5-cancel-or-finish
  (let* ((w *j5-freeze*)
         (lift (j5-do :unlock 0 100 w))
         (done (j5-do :decline 2 100 w)))
    (and (equal (j5-view w) '(0 2 0))
         (j5-can :unlock 0 100 w) (j5-can :decline 2 100 w)
         (equal (j5-view lift) '(0 2 1))
         (equal (nk-short (g7-budget lift)) 0)
         (not (g7-at :pending lift))
         (not (j5-can :decline 2 100 lift))
         (equal (j5-do :decline 2 100 lift) lift)
         (equal (j5-view done) '(1 0 0))
         (not (g7-at :session done))
         (not (j5-can :unlock 0 100 done))
         (equal (j5-do :unlock 0 100 done) done)))
  :rule-classes nil)

; P2. At K, the last run may finish before, never at, its deadline.
(defthm j5-final-choice
  (let* ((locked (j5-do :close 2 100 *j5-freeze*))
         (lift (j5-do :unlock 0 100 locked))
         (third (j5-do :close 3 100 (j5-do :reserve 3 100 lift)))
         (w (j5-do :reserve 4 100 third))
         (done (j5-do :decline 4 100 w))
         (blocked (j5-do :close 4 110 w)))
    (and (equal (j5-view w) '(0 4 1))
         (not (j5-can :reserve 5 100 w)) (not (j5-can :unlock 0 100 w))
         (j5-can :decline 4 100 w) (not (j5-can :decline 4 110 w))
         (equal (j5-view done) '(1 0 0))
         (not (j5-can :decline 4 100 done))
         (j5-can :close 4 110 w)
         (equal (j5-view blocked) '(0 4 1))
         (g7-at :blocked blocked)
         (not (j5-can :reserve 5 110 blocked))
         (not (j5-can :unlock 0 110 blocked))))
  :rule-classes nil)
