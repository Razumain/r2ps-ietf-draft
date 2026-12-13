;; W7.3. PI-2/3/4 at the handler boundary, one generation with fixed p.
;; The counters are pkg9's public projection. The opaque data tail, cap,
;; authorized reopening strategy and conditions for refusing a reservation
;; belong to the instance. N/K enters only as a witness and attachment.
(in-package "ACL2")
(include-book "policy-proof")

; The checked input :success denotes an authenticated completion of the
; current run, independently of admission. Only :reserve emits an output
; credit. A ticket is the internal state after charging but before release.
; This constraint observes neither the algorithm nor the policy data.
(defund h-account-effect (event s next before after ticket)
  (declare (xargs :guard t))
  (and (natp (ec-call (po-i s))) (natp (ec-call (po-h s))) (natp (ec-call (po-c s)))
       (equal (ec-call (po-i next)) (+ (ec-call (po-i s)) (if (eq event :success) 1 0)))
       (equal (ec-call (po-h next)) (if (eq event :success) 0
                            (+ (ec-call (po-h s)) (if (eq event :unlock) 1 0))))
       (equal (ec-call (po-c next)) (if (eq event :success) 0
                            (+ (ec-call (po-c s)) (if (eq event :reserve) 1 0))))
       (case event
         (:reserve
          (and (not before) after
               (equal (ec-call (po-i ticket)) (ec-call (po-i s)))
               (equal (ec-call (po-h ticket)) (ec-call (po-h s)))
               (equal (ec-call (po-c ticket)) (+ 1 (ec-call (po-c s))))
               (equal (ec-call (po-u ticket)) 1)
               (equal (ec-call (po-c next)) (ec-call (po-c ticket)))
               (equal (ec-call (po-u next)) 0)))
         ((:failure :expire :success) (and before (not after)))
         (:unlock (or (not after) before))
         (otherwise nil))))

; Adapters for the existing N/K policy.
(defun h-cap-nk (h p)
  (declare (xargs :guard t))
  (ec-call (nk-b h p)))

(defun h-open-nk (s)
  (declare (xargs :guard t))
  (eq (ec-call (nk-phase s)) :released))

(defun h-ticket-nk (s p)
  (declare (xargs :guard t))
  (and (h-ledger-p s p) (h-nk-apply :evaluate-request s p)))

; Establish the concrete obligations before attaching. The preservation
; proof is reused from policy-proof. The phase and ticket facts project
; the same concrete pair of admitted pkg9 steps.
(local
 (defthm h-nk-account-preserves
   (implies (h-budget-nk event s p)
            (h-ledger-p (h-budget-nk event s p) p))
   :hints (("Goal" :use (h-budget-transition h-ledger-preserved)))))

(local
 (defthm h-nk-account-unlocked
   (implies (h-budget-nk event s p)
            (and (h-ledger-p s p) (not (h-blocked-nk s p))))
   :hints (("Goal" :use (h-budget-transition h-blocked-definition
                         h-budget-blocked-terminal)))))

(local
 (defthm h-nk-account-effect
   (let ((next (h-budget-nk event s p)))
     (implies next
              (h-account-effect event s next (h-open-nk s)
                                (h-open-nk next) (h-ticket-nk s p))))
   :hints (("Goal" :cases ((eq event :reserve) (eq event :success)
                            (eq event :failure) (eq event :expire)
                            (eq event :unlock))
            :in-theory (enable h-account-effect h-ledger-p h-nk-transition
                               h-nk-apply h-nk-event po-shape)))))

(local
 (defthm h-nk-valid-shape
   (implies (h-ledger-p s p)
            (and (h-params-p p) (po-shape s) (equal (po-u s) 0)
                 (<= (po-c s) (h-cap-nk (po-h s) p))))
   :hints (("Goal" :in-theory (enable h-ledger-p)))))

(local
 (defthm h-nk-settle
   (implies (and (h-ledger-p s p) (h-open-nk s)
                 (member-eq event '(:success :failure :expire)))
            (h-budget-nk event s p))
   :hints (("Goal" :in-theory (enable h-nk-transition h-nk-apply h-nk-event)))))

(local
 (defthm h-nk-account-initial
   (implies (h-params-p p) (h-ledger-p '(0 0 0 0 (0 0 0 nil)) p))
   :hints (("Goal" :use h-ledger-initial))))

(local
 (defthm h-nk-account-finite
   (natp (h-cap-nk h p)) :rule-classes :type-prescription))

(local
 (in-theory (disable h-cap-nk h-budget-nk h-blocked-nk h-ticket-nk h-open-nk
                     po-i po-c po-h po-u)))

(encapsulate
 (((h-account * * *) => * :formals (event s p) :guard t)
  ((h-locked * *) => * :formals (s p) :guard t)
  ((h-cap * *) => * :formals (h p) :guard t)
  ((h-valid-ledger * *) => * :formals (s p) :guard t)
  ((h-account-params *) => * :formals (p) :guard t)
  ((h-account-open *) => * :formals (s) :guard t)
  ((h-charge-ticket * *) => * :formals (s p) :guard t)
  ((h-zero) => * :formals () :guard t))

 (local (defun h-account (event s p)
          (declare (xargs :guard t)) (h-budget-nk event s p)))
 (local (defun h-locked (s p)
          (declare (xargs :guard t)) (h-blocked-nk s p)))
 (local (defun h-cap (h p)
          (declare (xargs :guard t)) (h-cap-nk h p)))
 (local (defun h-valid-ledger (s p)
          (declare (xargs :guard t)) (h-ledger-p s p)))
 (local (defun h-account-params (p)
          (declare (xargs :guard t)) (h-params-p p)))
 (local (defun h-account-open (s)
          (declare (xargs :guard t)) (h-open-nk s)))
 (local (defun h-charge-ticket (s p)
          (declare (xargs :guard t)) (h-ticket-nk s p)))
 (local (defun h-zero ()
          (declare (xargs :guard t)) (h-initial)))

 (defthm h-account-predicates
   (and (booleanp (h-locked s p)) (booleanp (h-valid-ledger s p))
        (booleanp (h-account-open s)) (booleanp (h-account-params p)))
   :rule-classes nil)

 (defthm h-account-cap-finite
   (natp (h-cap h p)) :rule-classes :type-prescription)

 (defthm h-account-initial
   (implies (h-account-params p)
            (and (h-valid-ledger (h-zero) p)
                 (equal (po-i (h-zero)) 0) (equal (po-c (h-zero)) 0)
                 (equal (po-h (h-zero)) 0) (not (h-account-open (h-zero)))))
   :rule-classes nil)

 (defthm h-account-bounded
   (implies (h-valid-ledger s p)
            (and (h-account-params p) (po-shape s) (equal (po-u s) 0)
                 (<= (po-c s) (h-cap (po-h s) p))))
   :rule-classes nil)

 (defthm h-account-transition
   (let ((next (h-account event s p)))
     (implies next
              (and (h-valid-ledger s p)
                   (not (h-locked s p))
                   (h-valid-ledger next p)
                   (h-account-effect event s next (h-account-open s)
                                     (h-account-open next) (h-charge-ticket s p)))))
   :rule-classes nil)

 (defthm h-account-settle
   (implies (and (h-valid-ledger s p) (h-account-open s)
                 (member-eq event '(:success :failure :expire)))
            (h-account event s p))
   :rule-classes nil))

(defattach (h-account h-budget-nk) (h-locked h-blocked-nk)
           (h-cap h-cap-nk) (h-valid-ledger h-ledger-p)
           (h-account-params h-params-p) (h-account-open h-open-nk)
           (h-charge-ticket h-ticket-nk) (h-zero h-initial))

; Consequences of the constraints alone. Neither h-cap nor any
; admission predicate is defined in terms of N and K here.
(defthmd h-account-preserved
  (implies (h-account event s p)
           (h-valid-ledger (h-account event s p) p))
  :hints (("Goal" :use h-account-transition)))

(defthm h-account-blocked-terminal
  (implies (h-locked s p) (not (h-account event s p)))
  :hints (("Goal" :use h-account-transition))
  :rule-classes nil)

(defthm h-account-charge-before-release
  (let ((next (h-account :reserve s p))
        (ticket (h-charge-ticket s p)))
    (implies next
             (and (not (h-account-open s)) (h-account-open next)
                  (< (po-c s) (h-cap (po-h s) p))
                  (equal (po-c ticket) (+ 1 (po-c s)))
                  (equal (po-u ticket) 1)
                  (equal (po-c next) (po-c ticket))
                  (equal (po-u next) 0))))
  :hints (("Goal" :use ((:instance h-account-transition (event :reserve))
                        (:instance h-account-bounded (s (h-account :reserve s p))))
           :in-theory (enable h-account-effect)))
  :rule-classes nil)

(defthm h-account-no-unpaid-release
  (not (h-account :release s p))
  :hints (("Goal" :use (:instance h-account-transition (event :release))
           :in-theory (enable h-account-effect)))
  :rule-classes nil)

(defthm h-account-unlock-fits
  (let ((next (h-account :unlock s p)))
    (implies next
             (and (equal (po-i next) (po-i s))
                  (equal (po-h next) (+ 1 (po-h s)))
                  (equal (po-c next) (po-c s))
                  (<= (po-c s) (h-cap (+ 1 (po-h s)) p)))))
  :hints (("Goal" :use ((:instance h-account-transition (event :unlock))
                        (:instance h-account-bounded (s (h-account :unlock s p))))
           :in-theory (enable h-account-effect)))
  :rule-classes nil)

(defthm h-account-no-refund
  (let ((next (h-account event s p)))
    (implies (and next (not (eq event :success)))
             (and (equal (po-i next) (po-i s))
                  (equal (po-c next) (+ (po-c s) (if (eq event :reserve) 1 0)))
                  (equal (po-h next) (+ (po-h s) (if (eq event :unlock) 1 0))))))
  :hints (("Goal" :use h-account-transition :in-theory (enable h-account-effect)))
  :rule-classes nil)

(defthm h-account-success-once
  (let ((next (h-account :success s p)))
    (implies next
             (and (h-account-open s) (not (h-account-open next))
                  (equal (po-i next) (+ 1 (po-i s)))
                  (equal (po-c next) 0) (equal (po-h next) 0)
                  (not (h-account :success next p)))))
  :hints (("Goal"
           :use ((:instance h-account-transition (event :success))
                 (:instance h-account-transition (event :success)
                            (s (h-account :success s p))))
           :in-theory (enable h-account-effect)))
  :rule-classes nil)

; A refused command is a stutter. Quantify over arbitrary prefixes
; without assuming monotonicity of the policy's reopening bound.
(defund h-account-prefix (events s p)
  (declare (xargs :guard t))
  (if (consp events)
      (let ((next (h-account (car events) s p)))
        (h-account-prefix (cdr events) (or next s) p))
    s))

(local
 (defthm h-account-prefix-invariant
   (implies (h-valid-ledger s p) (h-valid-ledger (h-account-prefix events s p) p))
   :hints (("Goal" :induct (h-account-prefix events s p)
            :in-theory (enable h-account-prefix h-account-preserved)))))

(defthm h-account-every-prefix
  (let ((s (h-account-prefix events (h-zero) p)))
    (implies (h-account-params p)
             (and (h-valid-ledger s p)
                  (natp (po-c s)) (natp (po-h s))
                  (<= (po-c s) (h-cap (po-h s) p)))))
  :hints (("Goal" :use (h-account-initial
                        (:instance h-account-prefix-invariant (s (h-zero)))
                        (:instance h-account-bounded
                                   (s (h-account-prefix events (h-zero) p))))
           :in-theory (enable po-shape)))
  :rule-classes nil)

; Exercise the actual simultaneous attachments, including receipt of
; the last charge and both possible terminal outcomes at the cap.
(assert-event
 (let* ((p '(1 . 2)) (start (h-zero))
        (ticket (h-charge-ticket start p))
        (last (h-account-prefix '(:reserve :failure :unlock :reserve) start p))
        (expired (h-account :expire last p))
        (reset (h-account :success last p)))
   (and (equal start (h-initial)) (h-account-params p)
        (equal (h-cap 0 p) 1) (equal (h-cap 1 p) 2)
        (equal ticket '(0 0 1 1 (1 0 1 :reserved)))
        (equal last '(0 1 2 0 (1 1 2 :released)))
        (h-valid-ledger last p) (h-account-open last)
        (not (h-account :release last p))
        (equal expired '(0 1 2 0 (1 1 2 nil))) (h-locked expired p)
        (not (h-account :unlock expired p))
        (equal reset '(1 0 0 0 (0 1 2 nil)))
        (not (h-account :success reset p)))))
