; W5.3. Service-level trace. Independent witnesses at server and client.
(in-package "ACL2")
(include-book "schema")
(include-book "source")

; A3a. Each (server signing authority, session) resolves uniquely
; throughout the selected delivery horizon. No context-free sid lookup.
(defun ra-configured (cfg a)
  (implies (eq (nth 2 a) :2fa)
           (equal (cdr (assoc-equal (list (ra-ssk (car a)) (nth 3 a)) cfg))
                  (car a))))

; Local time is an external input. Network traffic cannot advance it.
(defun ra-now (tr)
  (if (atom tr) 0
    (if (eq (caar tr) :tick) (cadar tr) (ra-now (cdr tr)))))

(defun ra-match (q a)
  (and (equal (ra-scope q) (ra-scope a))
       (equal (nth 2 q) (nth 2 a)) (equal (nth 3 q) (nth 3 a))
       (ra-schema q (nth 4 a))))

; The server refers to its own earlier authenticated request receipt.
; IV and ephemeral generation are primitive obligations.
(defun ra-emission (fix cfg e tr)
  (let* ((req (ra-at (cadr e) tr)) (a (caddr e)) (wire (cadddr e)))
    (and (equal (car req) :request)
         (ra-match (cadr req) a)
         (ra-profile a) (ra-configured cfg a)
         (ra-iv wire) (equal wire (ra-wire fix a (ra-iv wire))))))

; A pending entry is tied directly to the send that created it.
(defun ra-eligible (id a now tr)
  (let ((s (ra-at id tr)))
    (and (ra-pending id tr) (natp now) (< now (caddr s))
         (ra-match (cadr s) a))))

; Untrusted route never selects a signer or supplies a provenance label.
; The presented id is local. Its send supplies key-selection inputs.
; The proposed flag adds an explicit mode check as well as the signed
; header digest. The fixed result is proved only at FIX = T.
(defun ra-client (fix cfg e tr)
  (let* ((rx (cadr e)) (id (caddr e)) (a (cadddr e)) (now (nth 4 e))
         (s (ra-at id tr)) (q (cadr s)) (d (ra-at rx tr))
         (wire (cadddr d)) (p (car q)))
    (and (ra-pending id tr) (equal now (ra-now tr)) (natp now)
         (< now (caddr s))
         (eq (car d) :deliver) (equal (cadr d) (caddr p))
         a (equal a (ra-open fix p (nth 2 q) (nth 3 q) wire))
         (ra-configured cfg a)
         (implies fix (equal (nth 2 a) (nth 2 q)))
         (equal (cadr q) (cadr a))
         (ra-schema q (nth 4 a)))))

(defun ra-step (fix cfg e tr)
  (and (true-listp e) (ra-disposition e tr)
       (case (car e)
         (:send (and (equal (len e) 3) (ra-request-p (cadr e))
                     (natp (caddr e)) (< (ra-now tr) (caddr e))))
         (:request (and (equal (len e) 2) (ra-request-p (cadr e))))
         (:reply (and (equal (len e) 4) (ra-emission fix cfg e tr)))
         (:deliver (equal (len e) 4))
         (:accept (and (equal (len e) 5) (ra-client fix cfg e tr)))
         (:tick (and (natp (cadr e)) (<= (ra-now tr) (cadr e))))
         ((:timeout :lost :transport)
          (and (equal (cadr e) (ra-now tr))
               (implies (eq (car e) :timeout)
                        (<= (caddr (ra-at (caddr e) tr)) (cadr e)))))
         ((:server-control :ssk-exposure) (equal (len e) 2))
         (otherwise nil))))

(defun ra-valid (fix cfg tr)
  (if (atom tr) (null tr)
    (and (ra-step fix cfg (car tr) (cdr tr))
         (ra-valid fix cfg (cdr tr)))))

(in-theory (disable ra-client ra-disposition ra-profile ra-match ra-request-p
                    ra-configured ra-emission ra-schema ra-now ra-pending ra-at))

(defthm ra-valid-a7b
  (implies (ra-valid fix cfg tr) (ra-a7b tr))
  :hints (("Goal" :induct (ra-valid fix cfg tr))))

(defthm ra-valid-occurrence
  (implies (and (ra-valid fix cfg tr) (ra-at i tr))
           (and (ra-step fix cfg (ra-at i tr) (ra-before i tr))
                (ra-valid fix cfg (ra-before i tr))))
  :hints (("Goal" :induct (ra-at i tr)
           :in-theory (e/d (ra-at) (ra-at-preserved ra-step))))
  :rule-classes nil)

(defthm ra-accept-step
  (implies (and (ra-step fix cfg e tr) (eq (car e) :accept))
           (and (ra-client fix cfg e tr) (ra-disposition e tr)))
  :rule-classes nil)

(defthm ra-server-step
  (implies (and (ra-step fix cfg e tr) (eq (car e) :reply))
           (ra-emission fix cfg e tr))
  :rule-classes nil)
