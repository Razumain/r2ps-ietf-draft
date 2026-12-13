; LN4 event coverage. Only the private annotation changes.
(in-package "ACL2")
(include-book "../w59/export")
; Scope of a handle is one file and sort. The send transition is the
; pending insertion. Prior sends cannot be inferred from a delivery.
(defun ec-issued (c at id handle header wire facts pending)
  (list (tx-event "ClientSend" "client" c (list handle header wire)
                  facts "ok" nil at nil)
        (tx-event "PendingCreated" "client" c (list handle)
                  (list* "sent" id pending) "ok" nil at nil)))
(defun ec-send (tr at id header wire)
  (let* ((e (ra-at 1 tr)) (q (cadr e)))
    (and (ra-pending 1 tr)
         (ec-issued "c0" at id 1 header wire (list "iat" (nth 7 q))
                    (list "live" :true "expires" (caddr e))))))
(defthm ec-send-exact
  (let ((rows (ec-send tr at id header wire)) (e (ra-at 1 tr)))
    (and (iff (consp rows) (and (equal (car e) :send) (not (ra-closed 1 tr))))
         (implies rows
           (equal rows
             (list (tx-event "ClientSend" "client" "c0" (list 1 header wire)
                             (list "iat" (nth 7 (cadr e))) "ok" nil at nil)
                   (tx-event "PendingCreated" "client" "c0" '(1)
                             (list "sent" id "live" :true "expires" (caddr e))
                             "ok" nil at nil))))))
  :hints (("Goal" :in-theory (e/d (ra-pending) (ra-at ra-closed))))
  :rule-classes nil)
; A permitted receipt necessarily passed g9-outer-ok. Recover the actual
; ASCII protected segment before the first period, never reserialize JSON.
(defun ec-header (wire)
  (r2ps-base64url-encode (str::implode (cadr (r2ps-open-compact :jwe wire)))))
(defun ec-checked (rec rx at)
  (let* ((p (car rec)) (d (eq (caddr p) :2fa)))
    (and (nth 6 rec)
         (tx-note at "EnvelopeChecked" "server"
                  (list rx 1 1 (if d "2fa" "1fa") (and d 1)
                        (ec-header (caddr rec)) :true) nil))))
(defthm ec-dispatch-exact
  (let* ((r (g9-receipt p cfg outer inner rows)) (check (ec-checked r rx at)))
    (and (iff (consp check) (g9-dispatch p cfg outer inner rows))
         (implies check
           (and (g9-outer-ok outer p cfg)
                (equal check
                   (tx-event "EnvelopeChecked" "server" "c0"
                             (list rx 1 1 (if (eq (caddr p) :2fa) "2fa" "1fa")
                                   (and (eq (caddr p) :2fa) 1) (ec-header outer) :true)
                             nil "ok" nil at nil))))))
  :hints (("Goal" :use g9-no-downgrade
           :in-theory (disable ec-header g9-log g9-dispatch g9-outer-ok
                               g9-inner-ok g9-prepare g9-required)))
  :rule-classes nil)
; An Observation carries no additional publication. Keep the actual term
; in the logical event for proof, then tx-hide forces its slot to null.
(defun ec-observe (e id)
  (and (nth 8 e)
       (tx-event "Observation" "verifier" (caddr e)
                 (list "network" id (car (nth 8 e))) nil "ok" nil (nth 7 e) nil)))
(defthm ec-observe-exact
  (let ((row (ec-observe e id)))
    (and (iff (consp row) (nth 8 e))
         (not (nth 8 row))
         (implies row
           (and (equal (nth 3 row) (list "network" id (car (nth 8 e))))
                (equal (nth 7 row) (nth 7 e))
                (equal (tx-pairs '("observer" "source" "value") (nth 3 row))
                       (list (cons "observer" "network") (cons "source" id)
                             (cons "value" nil)))))))
  :rule-classes nil)
(defun ec-publish (e id)
  (if (nth 8 e) (list e (ec-observe e id)) (list e)))
(defthm ec-no-duplicate
  (equal (tx-frame (ec-publish e id)) (tx-frame (list e))))
(defthm ec-private-frame
  (equal (tx-frame (ec-issued c at id handle header wire facts pending)) nil))
(defthm ec-private-check (not (nth 8 (ec-checked r rx at))))
