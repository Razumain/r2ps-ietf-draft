;; Insert actual role observations at each receipt. The two insertions
;; move later occurrence numbers, so allocate the server send afterwards.
(in-package "ACL2")
(include-book "channel")

(defun du-log-events (rx at rows cfg outer inner)
  (if (atom rows) nil
    (let* ((e (car rows)) (slot (car e)) (op (car slot)) (role (cadr slot))
           (k (nth 6 e)) (u (nth 5 e)) (target (g9-selected role cfg))
           (detail (nth 10 e)) (ka (member-eq op '(:transport-ka :factor-ka))))
      (cons (tx-event "SuiteChecked" "verifier" "c0"
              (list rx 1 (symbol-name role) (symbol-name u) (symbol-name target)
                    (tx-bool (eq u target)))
              (list "operation" (symbol-name op)
                    "bound" (tx-bool (equal k (g9-key role cfg)))
                    "matches" (tx-bool (or (not ka) (equal (cadr detail)
                                                          (g9-key (g9-peer role) cfg))))
                    "verified" (tx-bool (or (not ka) (member-eq :point-validated (cddr detail))))
                    "ready" (tx-bool outer) "selected" (tx-bool inner))
              "ok" nil at nil)
            (du-log-events rx at (cdr rows) cfg outer inner)))))

(defun du-record (rx at obs)
  (let* ((p (car obs)) (c (cadr obs)) (o (caddr obs)) (j (cadddr obs))
         (log (cadddr (wc-terminal obs))))
    (du-log-events rx at log c (g9-outer-ok o p c) (g9-inner-ok j p c))))

(defun du-client-checks (r rid)
  (let* ((p (nth 8 r)) (m (nth 4 p)) (a (nth 11 r)) (i (cadr r)))
    (and (cadddr a)
         (list (tx-event "EnvelopeChecked" "client" "c0"
                         (list rid 1 1 (wb-mode-label m)
                               (and (eq m :2fa) (nth 4 (cadddr p))) nil :true)
                         nil "ok" nil i nil)
               (tx-event "SigVerified" "client" "c0"
                         (list rid 1 "SSK" 2 nil :true) nil "ok" nil i nil)))))

;; WB-REPLY reads the class from the fixed CX layout. In this packet
;; it is the authenticated kind of the signed inner term.
(defun du-consume (r rid)
  (let* ((a (nth 11 r)) (id (cadr (nth 8 r))) (term (cadddr (car a)))
         (kind (nth 5 term)))
    (tx-event "ResponseAcceptedAndConsumed" "client" "c0"
              (list rid id id (caddr a)) (list "class" (symbol-name kind))
              "ok" nil (cadr r) nil)))

(defun du-events (runs start)
  (if (atom runs) nil
    (let* ((z (car runs)) (r (car z)) (at (cadr r))
           (send (wb-outbound r start)) (rx (+ start (len send)))
           (server (wb-server r rx))
           (ins (du-record rx at (cadr z)))
           (out (+ rx (len server) (len ins)))
           (reply (wb-reply r rx out)) (rid (+ 2 out))
           (step (append send (take 1 server) ins (cdr server)
                         (take 3 reply) (du-record rid at (caddr z))
                         (du-client-checks r rid) (list (du-consume r rid)))))
      (append step (du-events (cdr runs) (+ start (len step)))))))

(defun du-file (key)
  (let* ((mixed (if (member-equal key *du-mixed*) t nil))
         (runs (du-case key mixed)))
    (and (or mixed (member-equal key *du-s384*))
         (du-agrees runs (wb-by-key key))
         (let ((events (du-events runs 1)))
           (ec12-export key events (tx-frame events))))))

(defthm du-export-inventory
  (let ((keys (append *du-s384* *du-mixed*)))
    (and (equal (len keys) 22) (no-duplicatesp-equal keys)
         (equal (len (wb-named "SuiteChecked" (du-events (du-case "G9envelope/one/success/mixed" t) 1))) 8)))
  :rule-classes nil)
