;; W7.3. Handler accounting and challenge consequences of the constraints.
;; Proofs use the logical functions, not evaluation of their attachments.
(in-package "ACL2")
(include-book "policy")

(local (in-theory (enable h-ledger-p h-nk-transition h-nk-apply h-nk-event
                          po-shape)))

(defthm h-ledger-initial
  (implies (h-params-p p) (h-ledger-p (h-initial) p)))

(defthm h-ledger-bounded
  (implies (h-ledger-p s p)
           (and (natp (po-c s)) (natp (po-h s))
                (<= (po-c s) (min (nk-k p) (* (nk-n p) (+ 1 (po-h s)))))))
  :rule-classes nil)


(local
 (defthm h-ledger-on-transition
   (implies (and (h-ledger-p s p) (h-nk-transition event s p))
            (h-ledger-p (h-nk-transition event s p) p))
   :hints (("Goal" :cases ((eq event :reserve) (eq event :success)
                            (eq event :failure) (eq event :expire)
                            (eq event :unlock))))))

(defthmd h-ledger-preserved
  (implies (h-budget event s p) (h-ledger-p (h-budget event s p) p))
  :hints (("Goal" :use h-budget-transition
           :in-theory (disable h-ledger-p h-nk-transition))))

; Charges are committed before release. Both steps use one epoch and
; run. The intermediate ticket is private to the atomic operation.
(defthm h-budget-charge-before-release
  (let* ((next (h-budget :reserve s p))
         (charge (h-nk-event :evaluate-request s))
         (ticket (nk-step charge s p))
         (release (h-nk-event :release ticket)))
    (implies next
             (and (nk-admit charge s p)
                  (equal (po-c ticket) (+ 1 (po-c s)))
                  (equal (po-u ticket) 1)
                  (equal (nk-phase ticket) :reserved)
                  (equal (cadr release) (cadr charge))
                  (equal (caddr release) (caddr charge))
                  (nk-admit release ticket p)
                  (equal next (nk-step release ticket p))
                  (equal (po-u next) 0)
                  (equal (nk-phase next) :released)
                  (not (nk-admit release next p)))))
  :hints (("Goal" :use (:instance h-budget-transition (event :reserve))))
  :rule-classes nil)

(local
 (defthm h-ledger-on-accounting
   (let ((next (h-nk-transition event s p)))
     (implies (and (h-ledger-p s p) next)
              (and (equal (po-i next) (+ (po-i s) (if (eq event :success) 1 0)))
                   (equal (po-c next) (if (eq event :success) 0
                                         (+ (po-c s) (if (eq event :reserve) 1 0))))
                   (equal (po-h next) (if (eq event :success) 0
                                         (+ (po-h s) (if (eq event :unlock) 1 0)))))))
   :hints (("Goal" :cases ((eq event :reserve) (eq event :success)
                            (eq event :failure) (eq event :expire)
                            (eq event :unlock))))))

(defthm h-budget-accounting
  (let ((next (h-budget event s p)))
    (implies next
             (and (equal (po-i next) (+ (po-i s) (if (eq event :success) 1 0)))
                  (equal (po-c next) (if (eq event :success) 0
                                        (+ (po-c s) (if (eq event :reserve) 1 0))))
                  (equal (po-h next) (if (eq event :success) 0
                                        (+ (po-h s) (if (eq event :unlock) 1 0)))))))
  :hints (("Goal" :use h-budget-transition
           :in-theory (disable h-ledger-p h-nk-transition po-i po-c po-h)))
  :rule-classes nil)

(defthm h-budget-success-once
  (let ((next (h-budget :success s p)))
    (implies next
             (and (equal (nk-phase s) :released)
                  (not (nk-phase next))
                  (not (h-budget :success next p)))))
  :hints (("Goal" :use ((:instance h-budget-transition (event :success))
                        (:instance h-budget-transition (event :success)
                                   (s (h-budget :success s p))))
           :in-theory (disable h-ledger-p)))
  :rule-classes nil)

(defthm h-budget-blocked-terminal
  (implies (h-blocked s p) (not (h-budget event s p)))
  :hints (("Goal" :use (h-blocked-definition h-budget-transition)
           :in-theory (disable h-ledger-p nk-admit nk-step nk-blocked)))
  :rule-classes nil)

; A ledger-only write cannot restore a session or change a generation.
; Actual state updates and session invalidation belong to the handler.
(defthm h-budget-write-frame
  (implies (not (equal field :policy))
           (equal (h-get field (h-store :policy id (h-budget event s p) st))
                  (h-get field st)))
  :rule-classes nil)

; Tie the observations back to the concrete PI-F1 transition. A caller
; must retain that transition's terminal state for this ceremony id.
(defthm h-challenge-projection
  (let* ((e (list (if (eq valid t) :accept :fail-bound)
                  (if (eq matched t) :this :other) nil))
         (out (pf-open-step :this :live e))
         (decision (h-challenge matched valid)))
    (and (iff (eq decision :consumed) (car out))
         (equal (cdr out) (if (eq decision :failed) :invalid decision))
         (iff (pf-terminal (cdr out)) (eq matched t))))
  :hints (("Goal" :use h-challenge-decision))
  :rule-classes nil)

(defthm h-challenge-terminal-no-reuse
  (let ((decision (h-challenge t valid)))
    (equal (pf-open-count id (if (eq decision :failed) :invalid decision) events) 0))
  :hints (("Goal" :use (:instance h-challenge-decision (matched t))))
  :rule-classes nil)

(defthm h-budget-other-slot
  (implies (not (equal id other))
           (equal (h-row :policy other (h-store :policy id (h-budget event s p) st))
                  (h-row :policy other st)))
  :rule-classes nil)

; One fixed parameter pair and one credential generation. Any refusal
; keeps the previous ledger, including the permanent-block state. This
; projection bounds the cumulative count at every prefix.
(defund h-budget-prefix (events s p)
  (declare (xargs :guard t))
  (if (consp events)
      (let ((next (h-budget (car events) s p)))
        (h-budget-prefix (cdr events) (or next s) p))
    s))

(local (in-theory (disable h-ledger-p h-nk-transition po-h po-c)))
(local
 (defthm h-prefix-invariant
   (implies (h-ledger-p s p) (h-ledger-p (h-budget-prefix events s p) p))
   :hints (("Goal" :induct (h-budget-prefix events s p)
            :in-theory (enable h-budget-prefix h-ledger-preserved)))))

(defthm h-budget-every-prefix
  (let ((s (h-budget-prefix events (h-initial) p)))
    (implies (h-params-p p)
             (and (natp (po-c s)) (natp (po-h s))
                  (<= (po-c s) (min (nk-k p) (* (nk-n p) (+ 1 (po-h s))))))))
  :hints (("Goal" :use (h-ledger-initial
                        (:instance h-prefix-invariant (s (h-initial)))
                        (:instance h-ledger-bounded
                         (s (h-budget-prefix events (h-initial) p))))))
  :rule-classes nil)
