; W5.10 G7. The private parameters below have no axioms about their
; outputs. The proofs work for every fixed parameter object, epoch
; projection and post-close freeze decision, even a non-Boolean one.
; These are proof variables, not additions to the policy contract.
(in-package "ACL2")
(include-book "../g7-domain")
(include-book "../../spike/policy")

(defstub gg-params () => *)
(defstub gg-epoch (*) => *)
(defstub gg-freeze (* *) => *)

; The core filter gets the command and its local decision context.
; It can veto an operation. It cannot issue evidence, replace the
; protocol checks, or write a slot. The existing :permit is still required.
(defund gg-authorized (q e now s)
  (and (sp-filter e (list q now s) (gg-params))
       (g7-authorized q e now s)))

; Keep the original abstract run and evidence format. Policy owns
; only the opaque budget field. PI-2..4 are provided by package 9.
(defun gg-budget (w) (or (g7-at :budget w) (po-init)))
(defun gg-pa (tag r w)
  (list tag (gg-epoch (gg-budget w)) (car r) t))
(defun gg-unlock-ticket (q g w)
  (list :admin-authorized q g (gg-epoch (gg-budget w))))
; The decision is shared by every mechanism of the same registration.
(defun gg-revoke-p (q e)
  (and (sp-filter e (list (car q)) (gg-params))
       (eq (car e) :revoke) (equal (cadr e) (car q))
       (equal (caddr e) (list :revocation-authorized (car q)))))
(defun gg-factor (q g rec r)
  (list (if (g7-opaque q) :ke3-ok :assertion-ok) q g rec r))
; R = (fresh-serial purpose deadline). Reservation and release form
; one atomic abstract step. A separate verified completion admits
; the corresponding session under the same credential and deadline.
(defun gg-can-reserve (q r now w)
  (and (sp-filter (list :reserve q r now) (list w) (gg-params))
       (posp (car r)) (member-eq (cadr r) '(:ordinary :2fa_update))
       (g7-before now (caddr r)) (not (g7-at :pending w))
       (not (member-equal (car r) (g7-at :issued w)))
       (or (not (g7-opaque q))
           (po-admit (gg-pa :evaluate-request r w) (gg-budget w) (gg-params)))))
(defun gg-reserve (q r w)
  (let* ((a (po-step (gg-pa :evaluate-request r w) (gg-budget w) (gg-params)))
         (b (po-step (gg-pa :release r w) a (gg-params))))
    (g7-put :issued (cons (car r) (g7-at :issued w))
      (g7-put :pending r
        (g7-put :challenge (and (not (g7-opaque q)) (list :challenge q r))
          (g7-put :reservation (and (g7-opaque q) r)
            (g7-put :budget (if (g7-opaque q) b (gg-budget w)) w)))))))
(defun gg-clear-attempt (budget w)
  (g7-put :budget budget (g7-put :challenge nil
    (g7-put :reservation nil (g7-put :pending nil w)))))
(defun gg-frozen (budget)
  (g7-put :blocked t (g7-put :budget budget nil)))
(defun gg-close-attempt (q r w)
  (let ((b (if (g7-opaque q)
               (po-step (gg-pa :cancel r w) (gg-budget w) (gg-params))
             (gg-budget w))))
    (if (and (g7-opaque q) (gg-freeze b (gg-params)))
        (gg-frozen b)
      (gg-clear-attempt b w))))
(defun gg-may-open (q r now e s)
  (let ((w (g7-work s)))
    (and (sp-filter e (list q now s) (gg-params))
         r (equal r (g7-at :pending w))
         (g7-before now (caddr r))
         (not (eq (car (g7-at :session w)) :2fa_update))
         (equal (nth 4 e) (gg-factor q (g7-g s) (g7-record s) r))
         (if (g7-opaque q)
             (and (equal (g7-at :reservation w) r)
                  (po-admit (gg-pa :success r w) (gg-budget w) (gg-params)))
           (equal (g7-at :challenge w) (list :challenge q r))))))
(defun gg-open (q r s)
  (let* ((w (g7-work s))
         (b (if (g7-opaque q)
                (po-step (gg-pa :success r w) (gg-budget w) (gg-params))
              (gg-budget w)))
         (session (list (cadr r) q (g7-g s) (g7-record s) (car r) (caddr r))))
    (g7-put :session session (gg-clear-attempt b w))))
(defun gg-may-unlock (q e s)
  (let ((w (g7-work s)))
    (and (sp-filter e (list q s) (gg-params))
         (g7-opaque q) (posp (g7-g s)) (not (g7-blocked s))
         (equal (cadddr e) (gg-unlock-ticket q (g7-g s) w))
         (po-admit (gg-pa :reopen-admin nil w) (gg-budget w) (gg-params)))))
(defun gg-unlock (ticket w)
  (g7-put :audit ticket
    (gg-clear-attempt
      (po-step (gg-pa :reopen-admin nil w) (gg-budget w) (gg-params)) w)))

; Recheck the first protected round at commit. A cancellation or a
; concluded failure retires the run. The same run cannot start again.
(defun gg-start-work (p a w)
  (g7-put :seen (cons (g7-run p) (g7-at :seen w))
    (g7-put :offers (cons (list (g7-offer p) a) (g7-at :offers w)) w)))
(defun gg-end-work (p a w)
  (let ((update (eq (car p) :update)))
    (g7-put :closed (list :change-closed p :no-install)
      (g7-put :offers (remove-equal (list (g7-offer p) (and update a))
                                    (g7-at :offers w))
        (if update (g7-put :session nil w) w)))))
(defun gg-endable (p a now s)
  (and (g7-has-round p a s)
       (or (not (eq (car p) :update)) (g7-valid-task (g7-target p) a now s))))
(defun gg-live-service (q e now s)
  (let ((a (cadddr e)))
    (and (eq (car a) :ordinary) (equal (g7-at :session (g7-work s)) a)
         (g7-before now (nth 5 a))
         (equal a (list :ordinary q (g7-g s) (g7-record s) (nth 4 a) (nth 5 a))))))

; Except for installation and revocation, every effect is confined
; to the current work area. NIL denotes no accepted local operation.
(defund gg-progress (q e now s)
  (let* ((w (g7-work s)) (x (cadddr e)) (a (g7-authority e))
         (active (and (posp (g7-g s)) (not (g7-blocked s)))))
    (case (car e)
      (:begin (and (g7-begin q e now s) (gg-start-work x a w)))
      ((:cancel :finalize)
       (and (gg-endable x a now s) (gg-end-work x a w)))
      (:reserve (and active (gg-can-reserve q x now w) (gg-reserve q x w)))
      (:close (and active x (equal x (g7-at :pending w)) (gg-close-attempt q x w)))
      (:open (and active (gg-may-open q x now e s) (gg-open q x s)))
      (:service (and active (gg-live-service q e now s) (g7-put :accepted x w)))
      (:expire (and active x (equal x (g7-at :session w))
                    (natp now) (natp (nth 5 x)) (<= (nth 5 x) now)
                    (g7-put :offers nil (g7-put :session nil w))))
      (:unlock (and (gg-may-unlock q e s) (gg-unlock x w)))
      (:block (and active (not (g7-opaque q))
                   (equal x (list :policy-block q (g7-g s)))
                   (gg-frozen (gg-budget w))))
      (:policy (g7-put :filter-log x w))
      (otherwise nil))))

; The server projects the same chronological history onto each slot.
; A revocation selects the registration, not just one mechanism.
(defund gg-step (q e now s)
  (cond ((g7-revoked s) s)
        ((gg-revoke-p q e)
         (g7-state (g7-g s) (g7-record s) (g7-spent s) t nil))
        ((not (g7-current q e s)) s)
        ((gg-authorized q e now s)
         (g7-state (+ 1 (g7-g s)) (g7-content e)
                   (cons (g7-token (g7-authority e)) (g7-spent s)) nil nil))
        (t (let ((w (gg-progress q e now s)))
             (if w (g7-state (g7-g s) (g7-record s) (g7-spent s) nil w) s)))))
(defun gg-exec (q history now s)
  (if (atom history) s
    (gg-exec q (cdr history) (+ 1 now) (gg-step q (car history) now s))))

; Event observation takes record contents from the validation result.
; Store installation above takes them independently from the receipt.
(defun gg-change (q e now s)
  (and (gg-authorized q e now s)
       (let ((p (cadddr e)))
         (list :generation-change (g7-target p) (car p) (g7-run p)
               (g7-old p) (+ 1 (g7-old p)) (caddr (nth 6 e)) (g7-authority e)))))
(defun gg-write (q s after)
  (and (not (equal (g7-g s) (g7-g after)))
       (list q (g7-g s) (g7-g after) (g7-record after))))
(defun gg-observed-write (event)
  (and event (list (cadr event) (nth 4 event) (nth 5 event) (nth 6 event))))
