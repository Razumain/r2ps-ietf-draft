; W4.2 G7. One serialized input, one local post-state.
(in-package "ACL2")
(include-book "g7-lifecycle")

; Recheck the first protected round at commit. A cancellation or a
; concluded failure retires the run. The same run cannot start again.
(defun g7-start-work (p a w)
  (g7-put :seen (cons (g7-run p) (g7-at :seen w))
    (g7-put :offers (cons (list (g7-offer p) a) (g7-at :offers w)) w)))
(defun g7-end-work (p a w)
  (let ((update (eq (car p) :update)))
    (g7-put :closed (list :change-closed p :no-install)
      (g7-put :offers (remove-equal (list (g7-offer p) (and update a))
                                    (g7-at :offers w))
        (if update (g7-put :session nil w) w)))))
(defun g7-endable (p a now s)
  (and (g7-has-round p a s)
       (or (not (eq (car p) :update)) (g7-valid-task (g7-target p) a now s))))
(defun g7-live-service (q e now s)
  (let ((a (cadddr e)))
    (and (eq (car a) :ordinary) (equal (g7-at :session (g7-work s)) a)
         (g7-before now (nth 5 a))
         (equal a (list :ordinary q (g7-g s) (g7-record s) (nth 4 a) (nth 5 a))))))

; Except for installation and revocation, every effect is confined
; to the current work area. NIL denotes no accepted local operation.
(defund g7-progress (q e now s)
  (let* ((w (g7-work s)) (x (cadddr e)) (a (g7-authority e))
         (active (and (posp (g7-g s)) (not (g7-blocked s)))))
    (case (car e)
      (:begin (and (g7-begin q e now s) (g7-start-work x a w)))
      ((:cancel :finalize)
       (and (g7-endable x a now s) (g7-end-work x a w)))
      (:reserve (and active (g7-can-reserve q x now w) (g7-reserve q x w)))
      (:close (and active x (equal x (g7-at :pending w)) (g7-close-attempt q x w)))
      (:open (and active (g7-may-open q x now e s) (g7-open q x s)))
      (:service (and active (g7-live-service q e now s) (g7-put :accepted x w)))
      (:expire (and active x (equal x (g7-at :session w))
                    (natp now) (natp (nth 5 x)) (<= (nth 5 x) now)
                    (g7-put :offers nil (g7-put :session nil w))))
      (:unlock (and (g7-may-unlock q e s) (g7-unlock x w)))
      (:block (and active (not (g7-opaque q))
                   (equal x (list :policy-block q (g7-g s)))
                   (g7-frozen (g7-budget w))))
      (:policy (g7-put :filter-log x w))
      (otherwise nil))))

; The server projects the same chronological history onto each slot.
; A revocation selects the registration, not just one mechanism.
(defund g7-step (q e now s)
  (cond ((g7-revoked s) s)
        ((g7-revoke-p q e)
         (g7-state (g7-g s) (g7-record s) (g7-spent s) t nil))
        ((not (g7-current q e s)) s)
        ((g7-authorized q e now s)
         (g7-state (+ 1 (g7-g s)) (g7-content e)
                   (cons (g7-token (g7-authority e)) (g7-spent s)) nil nil))
        (t (let ((w (g7-progress q e now s)))
             (if w (g7-state (g7-g s) (g7-record s) (g7-spent s) nil w) s)))))
(defund g7-request-ok (q e now s)
  (and (g7-current q e s)
       (or (g7-authorized q e now s)
           (and (not (eq (car e) :finalize)) (g7-progress q e now s)))))
(defun g7-exec (q history now s)
  (if (atom history) s
    (g7-exec q (cdr history) (+ 1 now) (g7-step q (car history) now s))))

; Event observation takes record contents from the validation result.
; Store installation above takes them independently from the receipt.
(defun g7-change (q e now s)
  (and (g7-authorized q e now s)
       (let ((p (cadddr e)))
         (list :generation-change (g7-target p) (car p) (g7-run p)
               (g7-old p) (+ 1 (g7-old p)) (caddr (nth 6 e)) (g7-authority e)))))
(defun g7-write (q s after)
  (and (not (equal (g7-g s) (g7-g after)))
       (list q (g7-g s) (g7-g after) (g7-record after))))
(defun g7-observed-write (event)
  (and event (list (cadr event) (nth 4 event) (nth 5 event) (nth 6 event))))

; The update's one protected final response is constructed in the
; same step. No old session is retained as request authority. Delivery
; is an independent observation, with no server transition to undo.
(defun g7-output (q e now s)
  (and (g7-authorized q e now s) (eq (car (cadddr e)) :update)
       (list :one-final-response (g7-authority e) (g7-run (cadddr e)) :committed)))
(defun g7-client (outcome delivery)
  (if (and outcome (eq delivery :authenticated)) :confirmed :indeterminate))
(defun g7-finish (q e now s delivery)
  (list (g7-step q e now s) (g7-client (g7-output q e now s) delivery)))
