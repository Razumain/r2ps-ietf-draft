; Trace 1.2 projection for the five additional histories. No operation
; here is service dispatch. Provider outputs stay symbolic.
(in-package "ACL2")
(include-book "v-history")
(include-book "../w510b/events")

(defun v-counter-facts (row)
  (let* ((q (caddr row)) (pre (nth 5 row)) (post (nth 6 row))
         (w (g7-work (j-s (j-at q post)))) (b (g7-budget w))
         (timer (g7-at :timed-lock w)))
    (list "interval" (po-i b) "charged" (po-c b) "lifts" (po-h b)
          "short" (nk-short b) "epoch" (nk-epoch b) "busy" (tx-bool (g7-at :pending w))
          "now" (nth 4 row) "expires" (nfix (nth 4 timer))
          "beforeGeneration" (j-gen q pre) "generation" (j-gen q post)
          "sameRecord" (tx-bool (equal (g7-record (j-s (j-at q pre)))
                                      (g7-record (j-s (j-at q post)))))
          "otherStable" (tx-bool (equal (j-other q (j-reg (car q) pre))
                                      (j-other q (j-reg (car q) post)))))))

(defun v-effects (row)
  (let* ((tag (nth 7 row)) (x (cadddr row))
         (q (caddr row)) (index (cadr row)) (r (cadddr (car x))) (serial (car r))
         (pre (g7-work (j-s (j-at q (nth 5 row)))))
         (post (g7-work (j-s (j-at q (nth 6 row)))))
         (timer (g7-at :timed-lock post))
         (budget (g7-budget post))
         (obs (nth 13 row)) (facts (v-counter-facts row)))
    (case tag
      (:reserve
       (append
        (and (j5-payment r pre post)
             (list (wb-event row "AttemptReserved" (list serial (1- index) index) facts)
                   (wb-event row "EvaluationReleased" (list serial nil) facts)))
        (and (equal (nk-short budget) 2)
             (list (wb-event row "Lock" (list 1 (1+ (nk-epoch budget)) (nth 4 timer)) nil)))))
      (:close
       (list (wb-event row "AttemptSettled" (list serial "cancel" (1- index) index) facts)))
      (:reopen-auto
       (append (and (g7-at :pending pre)
                    (not (g7-at :pending post))
                    (list (wb-event row "AttemptSettled"
                                    (list (car (g7-at :pending pre)) "cancel" (1- index) index) facts)))
               (list (wb-event row "LockExpired" (list 1 (1+ (nfix (nth 3 r))) (nth 4 row)) nil)
                     (wb-event row "BudgetReopened" (list 1 "auto" (1- index) index) facts))))
      (:independent
       (and (cadddr obs)
            (list (wb-event row "IndependentEvaluation" (list 1 serial 2 "registration")
                            (list "distinct" (tx-bool (not (equal (cadr obs) (caddr obs))))
                                  "next" (tx-bool (equal (cadr (cadddr obs)) (caddr obs)))
                                  "charged" (po-c budget))))))
      (:charged
       (and (cadddr obs) (nth 4 obs) (eq (nk-phase (nth 4 obs)) :reserved)
            (list (wb-event row "AttemptReserved" (list serial (1- index) index) facts)
                  (wb-event row "EvaluationReleased" (list serial nil) facts)
                  (wb-event row "AttemptSettled" (list serial "cancel" (1- index) index) facts)))))))

(defun v-server (row rx)
  (let* ((x (cadddr row)) (q (caddr row)) (tag (nth 7 row))
         (pre (nth 5 row)) (post (nth 6 row)) (now (nth 4 row))
         (index (cadr row)) (ctx (wb-context q))
         (m (cadr x)) (e (car x)) (obs (nth 13 row))
         (want (if obs :1fa (j-required e *j-map*))))
    (append
     (and (nth 9 row) (list (wb-event row "RequestReceived" (list "server0" ctx nil) nil)))
     (and (nth 10 row) x
          (list (wb-event row "EnvelopeChecked" (list rx 1 1 (wb-mode-label m) nil nil :true) nil)
                (wb-event row "SigVerified" (list rx 1 "CSK" 1 nil :true) nil)
                (wb-event row "ModeChecked" (list rx ctx 1 (symbol-name (car e))
                                                (wb-mode-label want) (wb-mode-label m)
                                                (tx-bool (eq m want))) nil)))
     (and (nth 9 row) x (j-replay q x now pre) (member-equal (j-key q x) (cdr post))
          (list (wb-event row "ReplayRecorded" (list rx ctx (wb-client q) index (nth 3 x) now) nil)))
     (v-effects row)
     (and (nth 9 row) (not tag) (list (wb-rejected row rx "server" "refused")))
     (and (or x (nth 9 row))
          (list (wb-event row "TrustChecked"
                          (list "server0" (if obs "provider" "joint") index index (tx-bool tag))
                          (append (list "operation" (symbol-name (cadr (car row)))
                                        "class" (symbol-name (or (car obs) tag :refused))
                                        "sameBudget" (tx-bool (equal (g7-budget (jf-work pre))
                                                                    (g7-budget (jf-work post))))
                                        "released" (if (cadddr obs) 1 0)
                                        "verified" (tx-bool (nth 5 obs)))
                                  (v-counter-facts row))))))))

(defun v-events (rows start)
  (if (atom rows) nil
    (let* ((r (car rows)) (send (wb-outbound r start)) (rx (+ start (len send)))
           (server (v-server r rx)) (reply (wb-reply r rx (+ rx (len server))))
           (step (append send server reply)))
      (append step (v-events (cdr rows) (+ start (len step)))))))

(defun v-file (key)
  (let* ((rows (v-by-key key)) (events (v-events rows 1)))
    (and rows (ec12-export key events (tx-frame events)))))

(defun v-effect-tags (rows)
  (if (atom rows) nil
    (cons (strip-cars (v-effects (car rows))) (v-effect-tags (cdr rows)))))

(defthm v-export-generated
  (and (equal (v-effect-tags (v-auto-history))
              '(("AttemptReserved" "EvaluationReleased") ("AttemptSettled")
                ("AttemptReserved" "EvaluationReleased" "Lock") ("AttemptSettled")
                nil ("LockExpired" "BudgetReopened") nil))
       (equal (v-effect-tags (v-down-history))
              '(("AttemptReserved" "EvaluationReleased") ("AttemptSettled")
                ("AttemptReserved" "EvaluationReleased" "Lock") ("AttemptSettled") nil))
       (equal (v-effect-tags (v-other-independent-history)) '(("IndependentEvaluation")))
       (equal (v-effect-tags (v-other-charged-history))
              '(("AttemptReserved" "EvaluationReleased" "AttemptSettled")))
       (equal (v-effect-tags (v-other-refused-history)) '(nil))
       (not (member-equal "ServiceAccepted" (strip-cars (v-events (v-auto-history) 1))))
       (not (member-equal "ServiceAccepted" (strip-cars (v-events (v-down-history) 1))))
       (not (member-equal "ServiceAccepted" (strip-cars (v-events (v-other-independent-history) 1))))
       (not (member-equal "ServiceAccepted" (strip-cars (v-events (v-other-charged-history) 1))))
       (equal (strip-cars (v-events (v-other-refused-history) 1))
              '("ClientSend" "PendingCreated" "Observation" "RequestReceived" "EnvelopeChecked"
                "SigVerified" "ModeChecked" "ReplayRecorded" "Rejected" "TrustChecked")))
  :rule-classes nil)
