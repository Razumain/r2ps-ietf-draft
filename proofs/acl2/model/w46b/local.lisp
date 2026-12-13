; W4.6b suite variant of response/local.lisp at 71c830d. Reuses RA pending and history.
; G4a. Quantify over the actual acceptance first. No entry witness,
; server event, intact SSK or delivery condition appears as a premise.
(in-package "ACL2")
(include-book "trace")

(in-theory (disable rb-step rb-valid ra-a7b ra-at rb-match rb-profile
                    rb-now rb-schema rb-configured rb-wire-header rb-iv
                    ra-closed ra-pending rb-wire-input rb-wire-peer rb-client))

(defun rb-checked (fix cfg e tr)
  (let* ((d (ra-at (cadr e) tr)) (wire (cadddr d))
         (a (cadddr e)) (p (car a)))
    (and (eq (car d) :deliver) (equal (cadr d) (caddr p))
         (rb-profile a) (rb-configured cfg a)
         (rb-signed-p fix wire)
         (equal (rb-wire-peer wire) p)
         (equal (rb-wire-input wire) (rb-input fix a))
         (equal (rb-wire-header wire) (nth 6 a))
         (rb-iv wire) (equal wire (rb-wire fix a (rb-iv wire))))))

(defthm rb-client-evidence
  (implies (rb-client fix cfg e tr)
           (and (rb-checked fix cfg e tr)
                (equal (nth 4 e) (rb-now tr))
                (rb-eligible (caddr e) (cadddr e) (nth 4 e) tr)))
  :hints (("Goal"
           :use ((:instance rb-open-evidence
                  (wire (cadddr (ra-at (cadr e) tr)))
                  (peer (car (cadr (ra-at (caddr e) tr))))
                  (mode (nth 2 (cadr (ra-at (caddr e) tr))))
                  (sid (nth 3 (cadr (ra-at (caddr e) tr))))))
           :in-theory (enable rb-client rb-match)))
  :rule-classes nil)

(defthm rb-only-eligible
  (implies (and (ra-a7b tr) (rb-eligible id a now tr)
                (rb-eligible other a now tr))
           (equal other id))
  :hints (("Goal" :use ((:instance ra-pending-unique (i id) (j other)))
           :in-theory (e/d (rb-match) (ra-scope))))
  :rule-classes nil)

(defun rb-local-result (fix cfg e tr)
  (let* ((rx (cadr e)) (id (caddr e)) (a (cadddr e))
         (s (ra-at id tr)) (q (cadr s)) (now (nth 4 e)))
    (and (rb-checked fix cfg e tr)
         (equal now (rb-now tr)) (rb-eligible id a now tr)
         (eq (car s) :send) (natp id) (< id (len tr))
         (natp rx) (< rx (len tr)) (not (equal id rx))
         (equal (ra-scope q) (ra-scope a))
         (equal (nth 2 q) (nth 2 a)) (equal (nth 3 q) (nth 3 a))
         (rb-schema q (nth 4 a))
         (ra-closed id (cons e tr)) (not (ra-pending id (cons e tr))))))

(defthm rb-g4a
  (implies (and (rb-valid fix cfg tr) (rb-step fix cfg e tr)
                (equal (car e) :accept))
           (and (rb-local-result fix cfg e tr)
                (implies (rb-eligible other (cadddr e) (nth 4 e) tr)
                         (equal other (caddr e)))
                (implies (eq (car (ra-at j tr)) :accept)
                         (not (equal (caddr (ra-at j tr)) (caddr e))))))
  :hints (("Goal" :use (rb-accept-step rb-client-evidence
                         (:instance rb-valid-a7b)
                         (:instance ra-at-index (i (cadr e)))
                         (:instance ra-at-index (i (caddr e)))
                         (:instance rb-only-eligible (id (caddr e))
                                    (a (cadddr e)) (now (nth 4 e)))
                         ra-never-reconsume)
           :in-theory (e/d (ra-pending rb-match)
                           (ra-scope rb-valid-a7b))))
  :rule-classes nil)

(defthm rb-g4a-occurrence
  (implies (and (rb-valid fix cfg xs) (equal (car (ra-at i xs)) :accept))
           (let ((e (ra-at i xs)) (tr (ra-before i xs)))
             (and (rb-local-result fix cfg e tr)
                  (implies (rb-eligible other (cadddr e) (nth 4 e) tr)
                           (equal other (caddr e)))
                  (ra-closed (caddr e) xs))))
  :hints (("Goal" :use ((:instance rb-valid-occurrence (tr xs))
                         (:instance rb-g4a (e (ra-at i xs)) (tr (ra-before i xs)))
                         (:instance ra-closed-occurrence (j i) (tr xs)))
           :in-theory (disable rb-eligible rb-local-result ra-before)))
  :rule-classes nil)

; Consequences for all actual acceptances, including authenticated
; errors. A local timeout can end eligibility before cleanup.
(defthm rb-live-entry-and-delivery
  (implies (and (rb-step fix cfg e tr) (equal (car e) :accept))
           (let* ((id (caddr e)) (s (ra-at id tr)))
             (and (equal (car s) :send)
                  (not (ra-closed id tr))
                  (< (rb-now tr) (caddr s))
                  (equal (car (ra-at (cadr e) tr)) :deliver))))
  :hints (("Goal" :use rb-accept-step
           :in-theory (enable rb-client ra-pending)))
  :rule-classes nil)

(defthm rb-accepted-error
  (implies (and (rb-step fix cfg e tr) (equal (car e) :accept)
                (equal (rb-class (nth 4 (cadddr e))) :error))
           (and (equal (nth 4 (cadddr e)) '(:success nil))
                (ra-closed (caddr e) (cons e tr))))
  :hints (("Goal" :use (rb-accept-step
                         (:instance rb-schema-error-exact
                          (q (cadr (ra-at (caddr e) tr)))
                          (data (nth 4 (cadddr e)))))
           :in-theory (e/d (rb-client) (rb-class))))
  :rule-classes nil)
