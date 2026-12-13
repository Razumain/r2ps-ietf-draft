; W4.6b suite variant of response/trace.lisp at 71c830d. Reuses RA pending and history.
; W5.3. Service-level trace. Independent witnesses at server and client.
(in-package "ACL2")
(include-book "schema")
(include-book "source")

; A3a. Each (server signing authority, session) resolves uniquely
; throughout the selected delivery horizon. No context-free sid lookup.
(defun rb-configured (cfg a)
  (implies (eq (nth 2 a) :2fa)
           (equal (cdr (assoc-equal (list (rb-ssk (car a)) (nth 3 a)) cfg))
                  (car a))))

; Local time is an external input. Network traffic cannot advance it.
(defun rb-now (tr)
  (if (atom tr) 0
    (if (eq (caar tr) :tick) (cadar tr) (rb-now (cdr tr)))))

(defun rb-match (q a)
  (and (equal (ra-scope q) (ra-scope a))
       (equal (nth 2 q) (nth 2 a)) (equal (nth 3 q) (nth 3 a))
       (rb-schema q (nth 4 a))))

; The server refers to its own earlier authenticated request receipt.
; IV and ephemeral generation are primitive obligations.
(defun rb-emission (fix cfg e tr)
  (let* ((req (ra-at (cadr e) tr)) (a (caddr e)) (wire (cadddr e)))
    (and (equal (car req) :request)
         (rb-match (cadr req) a)
         (rb-profile a) (rb-configured cfg a)
         (rb-iv wire) (equal wire (rb-wire fix a (rb-iv wire))))))

; A pending entry is tied directly to the send that created it.
(defun rb-eligible (id a now tr)
  (let ((s (ra-at id tr)))
    (and (ra-pending id tr) (natp now) (< now (caddr s))
         (rb-match (cadr s) a))))

; Untrusted route never selects a signer or supplies a provenance label.
; The presented id is local. Its send supplies key-selection inputs.
; The proposed flag adds an explicit mode check as well as the signed
; header digest. The fixed result is proved only at FIX = T.
(defun rb-client (fix cfg e tr)
  (let* ((rx (cadr e)) (id (caddr e)) (a (cadddr e)) (now (nth 4 e))
         (s (ra-at id tr)) (q (cadr s)) (d (ra-at rx tr))
         (wire (cadddr d)) (p (car q)))
    (and (ra-pending id tr) (equal now (rb-now tr)) (natp now)
         (< now (caddr s))
         (eq (car d) :deliver) (equal (cadr d) (caddr p))
         a (equal a (rb-open fix p (nth 2 q) (nth 3 q) wire))
         (rb-configured cfg a)
         (implies fix (equal (nth 2 a) (nth 2 q)))
         (equal (cadr q) (cadr a))
         (rb-schema q (nth 4 a)))))

(defun rb-step (fix cfg e tr)
  (and (true-listp e) (ra-disposition e tr)
       (case (car e)
         (:send (and (equal (len e) 3) (rb-request-p (cadr e))
                     (natp (caddr e)) (< (rb-now tr) (caddr e))))
         (:request (and (equal (len e) 2) (rb-request-p (cadr e))))
         (:reply (and (equal (len e) 4) (rb-emission fix cfg e tr)))
         (:deliver (equal (len e) 4))
         (:accept (and (equal (len e) 5) (rb-client fix cfg e tr)))
         (:tick (and (natp (cadr e)) (<= (rb-now tr) (cadr e))))
         ((:timeout :lost :transport)
          (and (equal (cadr e) (rb-now tr))
               (implies (eq (car e) :timeout)
                        (<= (caddr (ra-at (caddr e) tr)) (cadr e)))))
         ((:server-control :ssk-exposure) (equal (len e) 2))
         (otherwise nil))))

(defun rb-valid (fix cfg tr)
  (if (atom tr) (null tr)
    (and (rb-step fix cfg (car tr) (cdr tr))
         (rb-valid fix cfg (cdr tr)))))

(in-theory (disable rb-client ra-disposition rb-profile rb-match rb-request-p
                    rb-configured rb-emission rb-schema rb-now ra-pending ra-at))

(defthm rb-valid-a7b
  (implies (rb-valid fix cfg tr) (ra-a7b tr))
  :hints (("Goal" :induct (rb-valid fix cfg tr))))

(defthm rb-valid-occurrence
  (implies (and (rb-valid fix cfg tr) (ra-at i tr))
           (and (rb-step fix cfg (ra-at i tr) (ra-before i tr))
                (rb-valid fix cfg (ra-before i tr))))
  :hints (("Goal" :induct (ra-at i tr)
           :in-theory (e/d (ra-at) (ra-at-preserved rb-step))))
  :rule-classes nil)

(defthm rb-accept-step
  (implies (and (rb-step fix cfg e tr) (eq (car e) :accept))
           (and (rb-client fix cfg e tr) (ra-disposition e tr)))
  :rule-classes nil)

(defthm rb-server-step
  (implies (and (rb-step fix cfg e tr) (eq (car e) :reply))
           (rb-emission fix cfg e tr))
  :rule-classes nil)
