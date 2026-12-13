; G4a. Quantify over the actual acceptance first. No entry witness,
; server event, intact SSK or delivery condition appears as a premise.
(in-package "ACL2")
(include-book "trace")

(in-theory (disable ra-step ra-valid ra-a7b ra-at ra-match ra-profile
                    ra-now ra-schema ra-configured ra-wire-header ra-iv
                    ra-closed ra-pending ra-wire-input ra-wire-peer ra-client))

(defun ra-checked (fix cfg e tr)
  (let* ((d (ra-at (cadr e) tr)) (wire (cadddr d))
         (a (cadddr e)) (p (car a)))
    (and (eq (car d) :deliver) (equal (cadr d) (caddr p))
         (ra-profile a) (ra-configured cfg a)
         (ra-signed-p fix wire)
         (equal (ra-wire-peer wire) p)
         (equal (ra-wire-input wire) (ra-input fix a))
         (equal (ra-wire-header wire) (nth 6 a))
         (ra-iv wire) (equal wire (ra-wire fix a (ra-iv wire))))))

(defthm ra-client-evidence
  (implies (ra-client fix cfg e tr)
           (and (ra-checked fix cfg e tr)
                (equal (nth 4 e) (ra-now tr))
                (ra-eligible (caddr e) (cadddr e) (nth 4 e) tr)))
  :hints (("Goal"
           :use ((:instance ra-open-evidence
                  (wire (cadddr (ra-at (cadr e) tr)))
                  (peer (car (cadr (ra-at (caddr e) tr))))
                  (mode (nth 2 (cadr (ra-at (caddr e) tr))))
                  (sid (nth 3 (cadr (ra-at (caddr e) tr))))))
           :in-theory (enable ra-client ra-match)))
  :rule-classes nil)

(defthm ra-only-eligible
  (implies (and (ra-a7b tr) (ra-eligible id a now tr)
                (ra-eligible other a now tr))
           (equal other id))
  :hints (("Goal" :use ((:instance ra-pending-unique (i id) (j other)))
           :in-theory (e/d (ra-match) (ra-scope))))
  :rule-classes nil)

(defun ra-local-result (fix cfg e tr)
  (let* ((rx (cadr e)) (id (caddr e)) (a (cadddr e))
         (s (ra-at id tr)) (q (cadr s)) (now (nth 4 e)))
    (and (ra-checked fix cfg e tr)
         (equal now (ra-now tr)) (ra-eligible id a now tr)
         (eq (car s) :send) (natp id) (< id (len tr))
         (natp rx) (< rx (len tr)) (not (equal id rx))
         (equal (ra-scope q) (ra-scope a))
         (equal (nth 2 q) (nth 2 a)) (equal (nth 3 q) (nth 3 a))
         (ra-schema q (nth 4 a))
         (ra-closed id (cons e tr)) (not (ra-pending id (cons e tr))))))

(defthm ra-g4a
  (implies (and (ra-valid fix cfg tr) (ra-step fix cfg e tr)
                (equal (car e) :accept))
           (and (ra-local-result fix cfg e tr)
                (implies (ra-eligible other (cadddr e) (nth 4 e) tr)
                         (equal other (caddr e)))
                (implies (eq (car (ra-at j tr)) :accept)
                         (not (equal (caddr (ra-at j tr)) (caddr e))))))
  :hints (("Goal" :use (ra-accept-step ra-client-evidence
                         (:instance ra-valid-a7b)
                         (:instance ra-at-index (i (cadr e)))
                         (:instance ra-at-index (i (caddr e)))
                         (:instance ra-only-eligible (id (caddr e))
                                    (a (cadddr e)) (now (nth 4 e)))
                         ra-never-reconsume)
           :in-theory (e/d (ra-pending ra-match)
                           (ra-scope ra-valid-a7b))))
  :rule-classes nil)

(defthm ra-g4a-occurrence
  (implies (and (ra-valid fix cfg xs) (equal (car (ra-at i xs)) :accept))
           (let ((e (ra-at i xs)) (tr (ra-before i xs)))
             (and (ra-local-result fix cfg e tr)
                  (implies (ra-eligible other (cadddr e) (nth 4 e) tr)
                           (equal other (caddr e)))
                  (ra-closed (caddr e) xs))))
  :hints (("Goal" :use ((:instance ra-valid-occurrence (tr xs))
                         (:instance ra-g4a (e (ra-at i xs)) (tr (ra-before i xs)))
                         (:instance ra-closed-occurrence (j i) (tr xs)))
           :in-theory (disable ra-eligible ra-local-result ra-before)))
  :rule-classes nil)

; Consequences for all actual acceptances, including authenticated
; errors. A local timeout can end eligibility before cleanup.
(defthm ra-live-entry-and-delivery
  (implies (and (ra-step fix cfg e tr) (equal (car e) :accept))
           (let* ((id (caddr e)) (s (ra-at id tr)))
             (and (equal (car s) :send)
                  (not (ra-closed id tr))
                  (< (ra-now tr) (caddr s))
                  (equal (car (ra-at (cadr e) tr)) :deliver))))
  :hints (("Goal" :use ra-accept-step
           :in-theory (enable ra-client ra-pending)))
  :rule-classes nil)

(defthm ra-accepted-error
  (implies (and (ra-step fix cfg e tr) (equal (car e) :accept)
                (equal (ra-class (nth 4 (cadddr e))) :error))
           (and (equal (nth 4 (cadddr e)) '(:success nil))
                (ra-closed (caddr e) (cons e tr))))
  :hints (("Goal" :use (ra-accept-step
                         (:instance ra-schema-error-exact
                          (q (cadr (ra-at (caddr e) tr)))
                          (data (nth 4 (cadddr e)))))
           :in-theory (e/d (ra-client) (ra-class))))
  :rule-classes nil)
