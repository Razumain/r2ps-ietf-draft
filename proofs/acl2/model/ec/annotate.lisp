(in-package "ACL2")
(include-book "events")

; Old occurrence numbers are file positions. A receipt at or after the
; insertion moves, even when the commit index stays fixed.
(defun ec-rebase (xs cut delta)
  (if (atom xs) nil
    (let* ((e (car xs)) (args (nth 3 e)) (n (car args))
           (ref (member-equal (car e) '("ServerResponseSent" "ModeChecked" "Dispatch"
                   "SuiteChecked" "EnvelopeChecked" "Rejected" "ResponseAcceptedAndConsumed"))))
      (cons (if (and ref (natp n) (<= cut n))
                (update-nth 3 (cons (+ delta n) (cdr args)) e) e)
            (ec-rebase (cdr xs) cut delta)))))
(defun ec-request (rec rx at)
  (let* ((old (tx-request rec rx at)) (check (ec-checked rec rx at)))
    (if check (list* (car old) check (cdr old)) old)))
(defun ec-control ()
  (ec-request (w17-decision (w17-packet :public0 :public) "ES384") 1 1))
(defun ec-opq ()
  (let* ((rec (g9-receipt *g9-sign* *g9-mixed* *g9-dir*
                           (g9-sign-fixture "ES256" t) *g9-actual*))
         (tr (cddr (w17-wait t nil))) (pre (tx-start :opq :private))
         (pair (ec-send tr 6 (1+ (len pre)) nil nil)))
    ; The independent RA send is symbolic. The G9 receipt has its own bytes.
    (and pair (append pre pair (ec-request rec (+ 1 (len pre) (len pair)) 7)))))
(defun ec-loss ()
  (let* ((q (rw-request nil (rw-map :mixed)))
         (tr (list (list :send q 102) '(:tick 100)))
         (pair (ec-send tr 1 1 nil nil)))
    (and pair (append pair (cdr (tx-transport))))))
(defun ec-exchange (spec)
  (let* ((mode (tx-profile (nth 2 spec)))
         (suite (if (equal (nth 4 spec) "s384") :s384 :mixed))
         (kind (if (equal (nth 3 spec) "error") :error :success))
         (late (equal (cadr spec) "G4expired")) (id (list mode kind suite late))
         (tr (rw-prior id suite kind late)) (q (cadr (ra-at 1 tr)))
         (req (rw-server id suite q)) (wire (caddr req))
         (pre (append (tx-start mode id) (tx-setup-roles mode suite)))
         (i (+ (len pre) 3)) (n (len (tx-request req i 9)))
         (pair (ec-send (ra-before 3 tr) 8 (1+ (len pre)) (ec-header wire)
                        (r2ps-base64url-encode wire)))
         (after (+ i n)) (rest (nthcdr (1- after) (tx-exchange spec))))
    (and tr pair (nth 6 req)
         (append pre pair (ec-request req i 9) (ec-rebase rest after 1)))))

; Preserve the old source-to-receipt edges. Each earlier emission now
; contributes one additional internal row. Old receipt IDs are 3,5,7,...
(defun ec-flow-rows (xs id)
  (if (atom xs) nil
    (let* ((e (car xs)) (args (nth 3 e)) (r (car args))
           (send (if (equal (car e) "ServerResponseSent")
                     (update-nth 3 (cons (+ r (floor (1- r) 2)) (cdr args)) e)
                   e)))
      (append (ec-publish send id) (list (cadr xs))
              (ec-flow-rows (cddr xs) (+ 3 id))))))
(defun ec-flow (spec)
  (let ((xs (tx-flow spec)))
    (cons (car xs) (ec-flow-rows (cdr xs) 2))))

; Observing an arbitrary private insertion never adds a public token.
(defthm ec-frame-append
  (equal (tx-frame (append xs ys)) (append (tx-frame xs) (tx-frame ys))))
(defthm ec-frame-rebase
  (equal (tx-frame (ec-rebase xs cut delta)) (tx-frame xs))
  :hints (("Goal" :induct (ec-rebase xs cut delta))))
(defthm ec-frame-request
  (equal (tx-frame (ec-request rec rx at)) (tx-frame (tx-request rec rx at)))
  :hints (("Goal" :in-theory (disable tx-request ec-checked)
           :expand ((tx-frame (tx-request rec rx at))))))
(defthm ec-frame-flow-rows
  (equal (tx-frame (ec-flow-rows xs id)) (tx-frame xs))
  :hints (("Goal" :induct (ec-flow-rows xs id)
           :in-theory (disable ec-publish floor)
           :expand ((tx-frame xs) (tx-frame (cdr xs))))))
(defthm ec-frame-flow
  (equal (tx-frame (ec-flow spec)) (tx-frame (tx-flow spec)))
  :hints (("Goal" :in-theory (disable tx-flow) :expand ((tx-frame (tx-flow spec))))))
