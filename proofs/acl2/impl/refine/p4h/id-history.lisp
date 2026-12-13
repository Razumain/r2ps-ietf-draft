; PI-5 and G7: monotone reservation and uniqueness for actual handler histories.
(in-package "ACL2")
(include-book "id-receipts")

(defund p4h-id-read (st action)
  (let* ((wire (cadr action)) (now (caddr action)) (obs (cadddr action))
         (req (h-read st wire now obs)))
    (and (h-state-p st) (natp now) (consp req)
         (not (h-replay-error st req now)) req)))

(defund p4h-id-rx-plan (st action)
  (let ((req (p4h-id-read st action))
        (now (caddr action)) (obs (cadddr action)) (expected (car (cddddr action))))
    (and req (h-decide (h-stage st req now) req now obs expected))))

; Grant issuance is a trusted local input under A3b. The handler
; records the supplied scope and deadline for a separate commit-time check.
(defthm p4h-id-grant-field-frame
  (implies (not (equal field :grants))
           (equal (h-get field (h-grant st token client mech gen kind expiry))
                  (h-get field st)))
  :hints (("Goal" :in-theory (enable h-grant))))

(defthm p4h-id-grant-row-frame
  (implies (not (equal field :grants))
           (equal (h-row field key (h-grant st token client mech gen kind expiry))
                  (h-row field key st)))
  :hints (("Goal" :in-theory (enable h-row))))

(defthm p4h-id-grant-state
  (implies (h-state-p st)
           (h-state-p (h-grant st token client mech gen kind expiry)))
  :hints (("Goal" :in-theory (enable h-grant))))

(defun p4h-id-step (st action)
  (let ((x (cadr action)) (now (caddr action)) (permit (cadddr action)))
    (case (car action)
      (:rx (car (h-handle-as st x now permit (car (cddddr action)))))
      (:expire (h-expire st x now))
      (:cancel (h-cancel st x now permit))
      (:unlock (h-unlock st x now permit))
      (:revoke (h-revoke st x now permit))
      (:grant (h-grant st (cadr action) (caddr action) (cadddr action)
                       (car (cddddr action)) (cadr (cddddr action))
                       (caddr (cddddr action))))
      (:retire (h-retire st x now))
      (otherwise st))))

(defund p4h-id-step-issuance (st action field key)
  (and (eq (car action) :rx)
       (let ((plan (p4h-id-rx-plan st action)))
         (and (eq (h-get :op plan) :start)
              (p4h-id-issued field key (h-get :args plan))))))

(defthm p4h-id-step-reservation
  (implies (p4h-id-field-p field)
           (equal (h-row field key (p4h-id-step st action))
                  (if (p4h-id-step-issuance st action field key)
                      t
                    (h-row field key st))))
  :hints (("Goal" :in-theory (enable p4h-id-step-issuance p4h-id-rx-plan
                                    p4h-id-read h-handle-as h-process))))

(defthm p4h-id-issued-field
  (implies (p4h-id-issued field key run)
           (p4h-id-field-p field)))

(defthm p4h-id-step-fresh
  (implies (p4h-id-step-issuance st action field key)
           (not (h-row field key st)))
  :hints (("Goal" :in-theory (e/d (p4h-id-step-issuance p4h-id-rx-plan
                                  p4h-id-read)
                                 (p4h-id-issued p4h-id-field-p))
           :use ((:instance p4h-id-decide-start
                            (st (h-stage st (p4h-id-read st action) (caddr action)))
                            (req (p4h-id-read st action))
                            (now (caddr action))
                            (obs (cadddr action))
                            (expected (car (cddddr action))))
                 (:instance p4h-id-start-fresh
                            (st (h-stage st (p4h-id-read st action) (caddr action)))
                            (req (p4h-id-read st action))
                            (now (caddr action))
                            (obs (cadddr action)))))))

(defthm p4h-id-step-shape
  (implies (h-state-p st)
           (h-state-p (p4h-id-step st action)))
  :hints (("Goal" :use ((:instance h-handle-as-total
                            (wire (cadr action)) (now (caddr action))
                            (obs (cadddr action)) (expected (car (cddddr action)))))
           :in-theory (e/d (h-output-p) (h-handle-as-total)))))

; Like wc-last, these lists are newest first.
(defun p4h-id-history (initial actions)
  (if (atom actions) initial
    (p4h-id-step (p4h-id-history initial (cdr actions)) (car actions))))

(defun p4h-id-count (initial actions field key)
  (if (atom actions) 0
    (+ (if (p4h-id-step-issuance (p4h-id-history initial (cdr actions))
                                (car actions) field key)
           1 0)
       (p4h-id-count initial (cdr actions) field key))))

(defthm p4h-id-history-reservation
  (implies (p4h-id-field-p field)
           (equal (h-row field key (p4h-id-history initial actions))
                  (if (zp (p4h-id-count initial actions field key))
                      (h-row field key initial)
                    t)))
  :hints (("Goal" :induct (p4h-id-count initial actions field key)
           :in-theory (disable p4h-id-step p4h-id-field-p))))

(defthm p4h-id-history-unique-issuance
  (implies (p4h-id-field-p field)
           (<= (p4h-id-count initial actions field key)
               (if (h-row field key initial) 0 1)))
  :hints (("Goal" :induct (p4h-id-count initial actions field key)
           :in-theory (disable p4h-id-step p4h-id-field-p)
           :do-not '(generalize fertilize))
          ("Subgoal *1/2"
           :in-theory (disable p4h-id-step p4h-id-field-p p4h-id-step-fresh)
           :use ((:instance p4h-id-step-fresh
                            (st (p4h-id-history initial (cdr actions)))
                            (action (car actions))))))
  :rule-classes nil)

; There is no request slot, service, registration, or later-action
; restriction, so the result covers independent scopes of one state.
(defthm p4h-id-cross-slot-no-reissue
  (implies (and (p4h-id-field-p field)
                (< 0 (p4h-id-count initial actions field key)))
           (not (p4h-id-step-issuance (p4h-id-history initial actions)
                                     next field key)))
  :hints (("Goal" :in-theory (disable p4h-id-field-p p4h-id-history p4h-id-step-fresh)
           :use ((:instance p4h-id-step-fresh
                            (st (p4h-id-history initial actions)) (action next)))))
  :rule-classes nil)

; Context-scoped identity is distinct in disjoint contexts even if the
; local provider tokens coincide. A shared cryptographic key namespace
; across context states requires its own allocation contract.
(defthm p4h-id-distinct-context-labels
  (implies (not (equal (h-get :ctx st) (h-get :ctx other)))
           (not (equal (list (h-get :ctx st) id)
                       (list (h-get :ctx other) other-id))))
  :rule-classes nil)
