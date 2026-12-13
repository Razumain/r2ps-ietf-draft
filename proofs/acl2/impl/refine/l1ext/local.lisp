;; W7.4b. Replay the W5.3 local proofs (model/response/local)
;; over the enlarged trace alphabet. No change to ra-checked.
(in-package "ACL2")
(include-book "trace")

(local (in-theory (enable ra-checked)))
(in-theory (disable rx-step rx-valid rx-client rx-match))

(defthm rx-client-evidence
  (implies (rx-client fix cfg e tr)
           (and (ra-checked fix cfg e tr)
                (equal (nth 4 e) (ra-now tr))
                (rx-eligible (caddr e) (cadddr e) (nth 4 e) tr)))
  :hints (("Goal"
           :use ((:instance ra-open-evidence
                  (wire (cadddr (ra-at (cadr e) tr)))
                  (peer (car (cadr (ra-at (caddr e) tr))))
                  (mode (nth 2 (cadr (ra-at (caddr e) tr))))
                  (sid (nth 3 (cadr (ra-at (caddr e) tr))))))
           :in-theory (enable rx-client rx-match ra-checked ra-scope)))
  :rule-classes nil)

(defthm rx-only-eligible
  (implies (and (ra-a7b tr) (rx-eligible id a now tr)
                (rx-eligible other a now tr))
           (equal other id))
  :hints (("Goal" :use ((:instance ra-pending-unique (i id) (j other)))
           :in-theory (e/d (rx-match) (ra-scope))))
  :rule-classes nil)

(defun rx-local-result (fix cfg e tr)
  (let* ((rx (cadr e)) (id (caddr e)) (a (cadddr e))
         (s (ra-at id tr)) (q (cadr s)) (now (nth 4 e)))
    (and (ra-checked fix cfg e tr)
         (equal now (ra-now tr)) (rx-eligible id a now tr)
         (eq (car s) :send) (natp id) (< id (len tr))
         (natp rx) (< rx (len tr)) (not (equal id rx))
         (equal (ra-scope q) (ra-scope a))
         (equal (nth 2 q) (nth 2 a)) (equal (nth 3 q) (nth 3 a))
         (rx-schema q (nth 4 a))
         (ra-closed id (cons e tr)) (not (ra-pending id (cons e tr))))))

(defthm rx-g4a
  (implies (and (rx-valid fix cfg tr) (rx-step fix cfg e tr)
                (equal (car e) :accept))
           (and (rx-local-result fix cfg e tr)
                (implies (rx-eligible other (cadddr e) (nth 4 e) tr)
                         (equal other (caddr e)))
                (implies (eq (car (ra-at j tr)) :accept)
                         (not (equal (caddr (ra-at j tr)) (caddr e))))))
  :hints (("Goal" :use (rx-accept-step rx-client-evidence
                         (:instance rx-valid-a7b)
                         (:instance ra-at-index (i (cadr e)))
                         (:instance ra-at-index (i (caddr e)))
                         (:instance rx-only-eligible (id (caddr e))
                                    (a (cadddr e)) (now (nth 4 e)))
                         ra-never-reconsume)
           :in-theory (e/d (ra-pending rx-match)
                           (ra-scope rx-valid-a7b))))
  :rule-classes nil)

(defthm rx-g4a-occurrence
  (implies (and (rx-valid fix cfg xs) (equal (car (ra-at i xs)) :accept))
           (let ((e (ra-at i xs)) (tr (ra-before i xs)))
             (and (rx-local-result fix cfg e tr)
                  (implies (rx-eligible other (cadddr e) (nth 4 e) tr)
                           (equal other (caddr e)))
                  (ra-closed (caddr e) xs))))
  :hints (("Goal" :use ((:instance rx-valid-occurrence (tr xs))
                         (:instance rx-g4a (e (ra-at i xs)) (tr (ra-before i xs)))
                         (:instance ra-closed-occurrence (j i) (tr xs)))
           :in-theory (disable rx-eligible rx-local-result ra-before)))
  :rule-classes nil)

; Consequences for all actual acceptances, including authenticated
; errors. A local timeout can end eligibility before cleanup.
(defthm rx-live-entry-and-delivery
  (implies (and (rx-step fix cfg e tr) (equal (car e) :accept))
           (let* ((id (caddr e)) (s (ra-at id tr)))
             (and (equal (car s) :send)
                  (not (ra-closed id tr))
                  (< (ra-now tr) (caddr s))
                  (equal (car (ra-at (cadr e) tr)) :deliver))))
  :hints (("Goal" :use rx-accept-step
           :in-theory (enable rx-client ra-pending)))
  :rule-classes nil)

(defthm rx-accepted-error
  (implies (and (rx-step fix cfg e tr) (equal (car e) :accept)
                (equal (ra-class (nth 4 (cadddr e))) :error))
           (and (equal (nth 4 (cadddr e)) '(:success nil))
                (ra-closed (caddr e) (cons e tr))))
  :hints (("Goal" :use (rx-accept-step
                         (:instance rx-schema-error-exact
                          (q (cadr (ra-at (caddr e) tr)))
                          (data (nth 4 (cadddr e)))))
           :in-theory (e/d (rx-client ra-closed) (ra-class))))
  :rule-classes nil)
