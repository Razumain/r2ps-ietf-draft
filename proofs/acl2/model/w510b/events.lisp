;; Trace 1.2 projection. No witness key or expected outcome is an argument
;; to an event emitter. Numbers for fresh messages follow send allocation.
(in-package "ACL2")
(include-book "suite")
(include-book "../ec12/render")

(defun wb-event (r name args facts)
  (tx-event name "server" (wb-context (caddr r)) args facts "ok" nil (cadr r) nil))
(defun wb-facts (r)
  (let* ((q (caddr r)) (pre (nth 5 r)) (db (nth 6 r)) (s (jf-state q db))
         (w (g7-work s)) (c (j5-view w)) (b (g7-budget w)))
    (list "beforeGeneration" (j-gen q pre) "generation" (j-gen q db)
          "sameRecord" (tx-bool (equal (g7-record (jf-state q pre)) (g7-record s)))
          "interval" (car c) "charged" (cadr c) "lifts" (caddr c)
          "short" (nk-short b) "epoch" (nk-epoch b)
          "busy" (tx-bool (g7-at :pending w)) "blocked" (tx-bool (g7-blocked s))
          "otherStable" (tx-bool (wb-safe-row r)) "now" (nth 4 r))))

(defun wb-life (r rx)
  (let* ((q (caddr r)) (e (car (cadddr r))) (a (cadddr e))
         (tag (nth 7 r)) (i (cadr r)) (serial (caddr (car r)))
         (pre (nth 5 r)) (post (nth 6 r)) (old (j-old q pre)) (new (j-old q post))
         (facts (wb-facts r)) (g (j-gen q pre)) (h (j-gen q post))
         (op (and (member-eq tag '(:begin :install :abort)) (symbol-name (car a))))
         (prev (and (posp g) g)) (id (if (g7-opaque q) 1 2)))
    (append
     (and (j-close-id old new)
          (list (wb-event r "SessionEnded" (list (nth 4 old) "ended" (nth 4 r)) nil)
                (wb-event r "Erase" (list 1 (nth 4 old) 1 (nth 4 old)) nil)))
     (case tag
       (:reserve
        (and (j5-payment a (g7-work (jf-state q pre)) (g7-work (jf-state q post)))
             (list (wb-event r "AttemptReserved" (list serial (1- i) i) facts)
                   (wb-event r "EvaluationReleased" (list serial nil) facts))))
       (:close
        (list (wb-event r "AttemptSettled"
                        (list serial (if (eq (car e) :timeout) "expiry" "cancel") (1- i) i)
                        facts)))
       (:unlock
        (append (and (g7-at :pending (g7-work (jf-state q pre)))
                     (list (wb-event r "AttemptSettled" (list serial "cancel" (1- i) i) facts)))
                (list (wb-event r "AdminUnlock" (list id 1 i) (list "authorized" (tx-bool (nth 7 (cadddr r)))))
                      (wb-event r "BudgetReopened" (list id "admin" (1- i) i) facts))))
       (:issue (list (wb-event r "ChallengeIssued" (list id serial serial serial (caddr a)) nil)))
       (:f-expire (list (wb-event r "ChallengeInvalidated" (list serial "expiry") nil)))
       ((:open :decline :f-open :f-decline)
        (append (if (g7-opaque q)
                    (list (wb-event r "KE3Checked" (list id serial :true) nil)
                          (wb-event r "AttemptSettled" (list serial "success" (1- i) i) facts))
                  (list (wb-event r "AssertionAccepted" (list rx id serial serial 1 1 1 :true :true) nil)))
                (list (wb-event r "FactorCompleted" (list id serial serial i) nil))
                (and (j-admitp tag) new
                     (list (wb-event r "SessionCreated" (list (nth 4 new) serial)
                                     (list "expires" (nth 5 new)))))))
       (:begin (list (wb-event r "ChangeStarted" (list 1 id serial op prev
                                                        (and (g7-authority e) serial)) nil)))
       (:install (and (< g h)
                      (list (wb-event r "GenerationChange" (list 1 id serial op prev h i serial) facts))))
       (:abort (list (wb-event r "ChangeClosed" (list 1 id serial op "cancel") facts)))
       (:revoke (and (j-dead (j-reg (car q) post)) (list (wb-event r "ClientRevoked" (list 1 i) nil)))))
     (and (not (g7-blocked (jf-state q pre))) (g7-blocked (jf-state q post))
          (list (wb-event r "Block" (list id "blocked") nil)))
     (and (eq tag :reserve) (equal (nk-short (g7-budget (g7-work (jf-state q post)))) 2)
          (not (g7-blocked (jf-state q post)))
          (list (wb-event r "Lock" (list id (1+ (nk-epoch (g7-budget (g7-work (jf-state q post))))) nil)
                          nil))))))

(defun wb-published (r name actor args wire)
  (tx-event name actor (wb-context (caddr r)) args nil "ok" nil (cadr r) (list wire)))
(defun wb-rejected (r rx actor why)
  (tx-event "Rejected" actor (wb-context (caddr r)) (list rx "decision" why)
            nil "rejected" why (cadr r) nil))
(defun wb-mode-label (m) (case m (:1fa "1fa") (:2fa "2fa")))

(defun wb-outbound (r start)
  (let* ((p (nth 8 r)) (k (cadr p)) (c (wb-context (caddr r))))
    (and p (not (member-eq (nth 5 (car r)) '(:deliver :deliver-error)))
         (list (wb-published r "ClientSend" "client" (list k nil nil) (car p))
               (tx-event "PendingCreated" "client" c (list k)
                         (list "sent" start "live" :true "expires" (caddr p))
                         "ok" nil (cadr r) nil)
               (tx-event "Observation" "client" c (list "network" start nil)
                         nil "ok" nil (cadr r) nil)))))

;; WB-CHECK checks a symbolic CX envelope. Compare the delivered signer
;; label to CX's independently provisioned role even on the failure path.
;; This observer does not claim that CX ran the full G9 wire decoder.
(defun wb-signer-failure (r rx)
  (let* ((receipt (nth 9 r)) (inner (caddr (cdr receipt)))
         (actual (caddr inner)) (expected (cx-role-suite :csk)))
    (and receipt (not (nth 10 r)) (symbolp actual) actual
         (not (eq actual expected))
         (list (wb-event r "SuiteChecked"
                  (list rx 1 "CSK" (symbol-name actual) (symbol-name expected) :false)
                  (list "operation" "VERIFY"
                        "bound" (tx-bool (equal (cadr inner)
                            (cx-signing t (wb-context (caddr r)) (wb-client (caddr r)))))))))))

(defun wb-server (r rx)
  (let* ((q (caddr r)) (x (cadddr r)) (e (car x)) (m (cadr x)) (s (j-required e *j-map*))
         (peer (if (equal (car q) *wb-peer2*) 2 1))
         (id (cadr (nth 8 r))) (ctx (wb-context q)) (tag (nth 7 r))
         (service (eq (car e) :service)) (req (nth 9 r)) (i (cadr r)))
    (append
     (and req (list (wb-event r "RequestReceived" (list "server0" ctx nil) nil)))
     (wb-signer-failure r rx)
     (and req x
          (list (wb-event r "EnvelopeChecked" (list rx 1 peer (wb-mode-label m)
                                       (and (eq m :2fa) (nth 4 (j-old q (nth 5 r)))) nil :true) nil)
                (wb-event r "SigVerified" (list rx peer "CSK" peer nil :true) nil)
                (wb-event r "ModeChecked" (list rx ctx 1 (symbol-name (if service (nth 4 e) (car e)))
                                (wb-mode-label s) (wb-mode-label m) (tx-bool (j-mode e m *j-map*))) nil)))
     (and req x (j-replay q x (nth 4 r) (nth 5 r))
          (member-equal (j-key q x) (cdr (nth 6 r)))
          (list (wb-event r "ReplayRecorded" (list rx ctx (wb-client q) id (nth 3 x) (nth 4 r)) nil)))
     (and x (wb-life r rx))
     (and req (if (j-ok tag)
                  (and service
                       (list (wb-event r "Dispatch" (list rx ctx (symbol-name tag)) nil)
                             (wb-event r "ServiceAccepted"
                                       (list rx id (and (eq m :2fa) 1) (nth 4 r)) nil)))
                (list (wb-rejected r rx "server"
                       (cond ((not x) "protection") ((not s) "unknown")
                             ((not (eq m s)) "wrong-mode") (t "refused"))))))
     (and (or x req)
          (list (wb-event r "TrustChecked" (list "server0" "joint" i i (tx-bool (wb-safe-row r)))
                          (append (list "operation" (if tag (symbol-name tag) "NONE"))
                                  (wb-facts r))))))))

(defun wb-reply (r rx start)
  (let* ((a (nth 11 r)) (id (cadr (nth 8 r))) (q (caddr r))
         (ctx (wb-context q)) (i (cadr r)) (ok (cadddr a))
         (rid (+ 2 start (if ok 0 1))))
    (and a
      (append
       (list (wb-published r "ServerResponseSent" "server" (list rx id nil nil) (car a))
             (tx-event "Observation" "server" ctx (list "network" start nil) nil "ok" nil i nil))
       (and (not ok)
            (list (tx-event "TrustChecked" "client" ctx (list (wb-client q) "deadline" id id :false)
                            (list "now" (caddr a) "expires" (caddr (nth 8 r))) "local" "timeout" i nil)))
       (list (tx-event "ResponseReceived" "client" ctx (list (wb-client q) ctx nil) nil "ok" nil i nil)
             (if ok (tx-event "ResponseAcceptedAndConsumed" "client" ctx
                              (list rid id id (caddr a)) (list "class" (symbol-name (nth 4 (caddar a))))
                              "ok" nil i nil)
               (wb-rejected r rid "client" "expired")))))))

(defun wb-events (rows start)
  (if (atom rows) nil
    (let* ((r (car rows)) (send (wb-outbound r start)) (rx (+ start (len send)))
           (server (wb-server r rx)) (reply (wb-reply r rx (+ rx (len server))))
           (step (append send server reply)))
      (append step (wb-events (cdr rows) (+ start (len step)))))))
