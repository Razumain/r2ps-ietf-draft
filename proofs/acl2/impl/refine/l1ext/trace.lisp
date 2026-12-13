;; W7.4b. W5.3's service trace at dadfdeb, with rx-request-p and
;; rx-schema at the checks. All pending, occurrence, configuration,
;; cryptography, event order and delivery operations remain shared.
(in-package "ACL2")
(include-book "grammar")

(local (in-theory (enable ra-a7b ra-before)))

(defun rx-match (q a)
  (and (equal (ra-scope q) (ra-scope a))
       (equal (nth 2 q) (nth 2 a)) (equal (nth 3 q) (nth 3 a))
       (rx-schema q (nth 4 a))))

; The server refers to its own earlier authenticated request receipt.
; IV and ephemeral generation are primitive obligations.
(defun rx-extension-emission (fix cfg e tr)
  (let* ((req (ra-at (cadr e) tr)) (a (caddr e)) (wire (cadddr e)))
    (and (equal (car req) :request)
         (rx-match (cadr req) a)
         (ra-profile a) (ra-configured cfg a)
         (ra-iv wire) (equal wire (ra-wire fix a (ra-iv wire))))))

; A pending entry is tied directly to the send that created it.
(defun rx-eligible (id a now tr)
  (let ((s (ra-at id tr)))
    (and (ra-pending id tr) (natp now) (< now (caddr s))
         (rx-match (cadr s) a))))

; Untrusted route never selects a signer or supplies a provenance label.
; The presented id is local. Its send supplies key-selection inputs.
; The proposed flag adds an explicit mode check as well as the signed
; header digest. The fixed result is proved only at FIX = T.
(defun rx-client (fix cfg e tr)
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
         (rx-schema q (nth 4 a)))))

(defun rx-step (fix cfg e tr)
  (and (true-listp e) (ra-disposition e tr)
       (case (car e)
         (:send (and (equal (len e) 3) (rx-request-p (cadr e))
                     (natp (caddr e)) (< (ra-now tr) (caddr e))))
         (:request (and (equal (len e) 2) (rx-request-p (cadr e))))
         (:reply (and (equal (len e) 4) (rx-extension-emission fix cfg e tr)))
         (:deliver (equal (len e) 4))
         (:accept (and (equal (len e) 5) (rx-client fix cfg e tr)))
         (:tick (and (natp (cadr e)) (<= (ra-now tr) (cadr e))))
         ((:timeout :lost :transport)
          (and (equal (cadr e) (ra-now tr))
               (implies (eq (car e) :timeout)
                        (<= (caddr (ra-at (caddr e) tr)) (cadr e)))))
         ((:server-control :ssk-exposure) (equal (len e) 2))
         (otherwise nil))))

(defun rx-valid (fix cfg tr)
  (if (atom tr) (null tr)
    (and (rx-step fix cfg (car tr) (cdr tr))
         (rx-valid fix cfg (cdr tr)))))

(in-theory (disable rx-client ra-disposition ra-profile rx-match rx-request-p
                    ra-configured rx-extension-emission rx-schema ra-now ra-pending ra-at))

(defthm rx-valid-a7b
  (implies (rx-valid fix cfg tr) (ra-a7b tr))
  :hints (("Goal" :induct (rx-valid fix cfg tr))))

(defthm rx-valid-occurrence
  (implies (and (rx-valid fix cfg tr) (ra-at i tr))
           (and (rx-step fix cfg (ra-at i tr) (ra-before i tr))
                (rx-valid fix cfg (ra-before i tr))))
  :hints (("Goal" :induct (ra-at i tr)
           :in-theory (e/d (ra-at) (ra-at-preserved rx-step))))
  :rule-classes nil)

(defthm rx-accept-step
  (implies (and (rx-step fix cfg e tr) (eq (car e) :accept))
           (and (rx-client fix cfg e tr) (ra-disposition e tr)))
  :rule-classes nil)

(defthm rx-server-step
  (implies (and (rx-step fix cfg e tr) (eq (car e) :reply))
           (rx-extension-emission fix cfg e tr))
  :rule-classes nil)
