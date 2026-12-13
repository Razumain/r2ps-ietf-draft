;; W7.3. WSCA policy projections. A gate may narrow a decision only.
;; The caller owns authenticated routing, status, run matching and time.
;; Neither gate takes a writable state or returns a credential or session.
(in-package "ACL2")
(include-book "base")
(include-book "../../policy/pkg9/opaque")
(include-book "../../policy/pkg10/challenge")

(defun h-policy-ready (obs)
  (declare (xargs :guard t))
  (and (eq (h-get :allow obs) t) (eq (h-get :compliance-ok obs) t)))

(defun h-policy-nk (svc mech phase slot obs)
  (declare (ignore svc mech phase slot) (xargs :guard t))
  (h-policy-ready obs))

(encapsulate
 (((h-policy * * * * *) => * :formals (svc mech phase slot obs) :guard t))
 (local (defun h-policy (svc mech phase slot obs)
          (declare (ignore svc mech phase slot obs) (xargs :guard t))
          nil))
 (defthm h-policy-boolean
   (booleanp (h-policy svc mech phase slot obs))
   :rule-classes :type-prescription)
 (defthm h-policy-filter
   (implies (h-policy svc mech phase slot obs)
            (h-policy-ready obs))
   :rule-classes nil))

(defattach h-policy h-policy-nk)

; PI-1/5/6/7. Session admission is a separate check at commit time.
; The input flags denote independently verified observations. The
; absence of a session transition here leaves expiry and irreversible
; retirement with the handler, including on deferred work.
(defun h-admit-nk (slot obs)
  (declare (ignore slot) (xargs :guard t))
  (and (h-policy-ready obs) (eq (h-get :admit obs) t)))

(encapsulate
 (((h-admit * *) => * :formals (slot obs) :guard t))
 (local (defun h-admit (slot obs)
          (declare (ignore slot obs) (xargs :guard t))
          nil))
 (defthm h-admit-boolean
   (booleanp (h-admit slot obs))
   :rule-classes :type-prescription)
 (defthm h-admit-filter
   (implies (h-admit slot obs)
            (and (h-policy-ready obs) (equal (h-get :admit obs) t)))
   :rule-classes nil))

(defattach h-admit h-admit-nk)

; A filtered operation still needs all independent checks and current
; authority at its linearization point. No stale approval is cached.
(defund h-policy-commit (checked current svc mech phase slot obs)
  (declare (xargs :guard t))
  (and (eq checked t) (eq current t) (h-policy svc mech phase slot obs)))

(defthm h-policy-commit-requires-checks
  (implies (h-policy-commit checked current svc mech phase slot obs)
           (and (equal checked t) (equal current t)
                (equal (h-get :allow obs) t)
                (equal (h-get :compliance-ok obs) t)))
  :hints (("Goal" :use h-policy-filter :in-theory (enable h-policy-commit)))
  :rule-classes nil)

; PI-F1, projecting a single currently live ceremony. The caller first
; resolves identity, verifies the outer message and checks liveness and
; deadline. Only a matched assertion reaches the acceptance/failure branch.
; The observation :failed denotes pkg10's terminal state :invalid.
(defun h-challenge-nk (matched valid)
  (declare (xargs :guard t))
  (let* ((e (list (if (eq valid t) :accept :fail-bound)
                  (if (eq matched t) :this :other) nil))
         (result (ec-call (pf-open-step :this :live e))))
    (if (eq (ec-call (cdr result)) :invalid) :failed (ec-call (cdr result)))))

(encapsulate
 (((h-challenge * *) => * :formals (matched valid) :guard t))
 (local (defun h-challenge (matched valid)
          (declare (xargs :guard t))
          (h-challenge-nk matched valid)))
 (defthm h-challenge-decision
   (equal (h-challenge matched valid)
          (cond ((not (eq matched t)) :live)
                ((eq valid t) :consumed)
                (t :failed)))
   :rule-classes nil))

(defattach h-challenge h-challenge-nk)

; PI-2/3/4. The ledger belongs to a single slot generation. Parameters
; are fixed positive (N . K) throughout that generation. Reinstallation
; uses a new ledger, never an unlock of an existing permanent block.
(defun h-initial ()
  (declare (xargs :guard t))
  (ec-call (po-init)))

(defun h-params-p (p)
  (declare (xargs :guard t))
  (and (consp p) (posp (car p)) (posp (cdr p))))

; Validate the public ledger boundary. No partially reserved ticket can
; cross it. In particular a released charge has no unspent credit.
(defund h-ledger-p (s p)
  (declare (xargs :guard t))
  (and (h-params-p p)
       (true-listp s) (equal (len s) 5)
       (true-listp (ec-call (po-data s))) (equal (len (ec-call (po-data s))) 4)
       (ec-call (po-shape s)) (ec-call (nk-aux-ok s p))
       (natp (ec-call (po-c s))) (natp (ec-call (nk-short s)))
       (natp (ec-call (nk-epoch s))) (natp (ec-call (nk-serial s)))
       (equal (ec-call (po-u s)) 0)
       (<= (ec-call (po-c s)) (ec-call (nk-b (ec-call (po-h s)) p)))
       (<= (ec-call (nk-short s)) (ec-call (po-c s)))
       (or (not (ec-call (nk-phase s)))
           (and (eq (ec-call (nk-phase s)) :released)
                (posp (ec-call (nk-short s)))
                (posp (ec-call (nk-serial s)))))))

(defun h-blocked-nk (s p)
  (declare (xargs :guard t))
  (or (not (h-ledger-p s p)) (ec-call (nk-blocked s p))))

(encapsulate
 (((h-blocked * *) => * :formals (s p) :guard t))
 (local (defun h-blocked (s p)
          (declare (xargs :guard t))
          (h-blocked-nk s p)))
 (defthm h-blocked-definition
   (equal (h-blocked s p) (or (not (h-ledger-p s p)) (nk-blocked s p)))
   :rule-classes nil))

(defattach h-blocked h-blocked-nk)

; Checked event inputs stand for the handler's prior decisions at commit:
; :success is verified KE3 for the live run, :unlock is authenticated
; administration. The run serial increases only on a fresh reservation.
(defund h-nk-event (kind s)
  (declare (xargs :guard t))
  (list kind (ec-call (nk-epoch s))
        (if (eq kind :evaluate-request) (1+ (nfix (ec-call (nk-serial s))))
          (ec-call (nk-serial s))) t))

(defund h-nk-apply (kind s p)
  (declare (xargs :guard t))
  (let ((e (h-nk-event kind s)))
    (and (ec-call (nk-admit e s p)) (ec-call (nk-step e s p)))))

(defund h-nk-transition (event s p)
  (declare (xargs :guard t))
  (case event
    (:reserve (let ((charged (h-nk-apply :evaluate-request s p)))
                (and charged (h-nk-apply :release charged p))))
    (:success (h-nk-apply :success s p))
    (:failure (h-nk-apply :fail s p))
    (:expire (h-nk-apply :expire s p))
    (:unlock (h-nk-apply :reopen-admin s p))
    (otherwise nil)))

(defun h-budget-nk (event s p)
  (declare (xargs :guard t))
  (and (h-ledger-p s p) (h-nk-transition event s p)))

(encapsulate
 (((h-budget * * *) => * :formals (event s p) :guard t))
 (local (defun h-budget (event s p)
          (declare (xargs :guard t))
          (h-budget-nk event s p)))
 (defthm h-budget-transition
   (equal (h-budget event s p)
          (and (h-ledger-p s p) (h-nk-transition event s p)))
   :rule-classes nil))

(defattach h-budget h-budget-nk)
