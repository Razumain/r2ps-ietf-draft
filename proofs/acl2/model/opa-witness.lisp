; W4.9 provisional defensive slice. GOALS b7ae03c non-vacuity.
(in-package "ACL2")
(include-book "opa-g5o")

; References only. A trusted out-of-band approval binds subject, run
; and new record. The previous generation is closed by finalization.
(defconst *oa-old* '(:seed :ctx :slot :name 4 :record-a :r0))
(defconst *oa-p* '(2 . 4))
; Two concurrent registration runs for the same next generation (18a).
(defconst *oa-offers* '((:registration-evaluate :r :verified-1fa)
                        (:registration-evaluate :r2 :verified-1fa)))
(defconst *oa-final*
  (list :registration-finalize :r :record-b
        (list :authorized (oa-subject *oa-old*) :r :record-b)))
(defconst *oa-s* (oa-next *oa-old* *oa-final* *oa-offers*))
(defthm oa-registration-witness
  (and (oa-nk-valid *oa-old* *oa-offers* *oa-p*)
       (oa-nk-valid *oa-old* (cons *oa-final* *oa-offers*) *oa-p*)
       (equal *oa-s* '(:seed :ctx :slot :name 5 :record-b :r))
       (not (equal (oa-key *oa-old*) (oa-key *oa-s*)))
       (equal (oa-key *oa-s*) (cadr (oa-offer *oa-old* :r *oa-offers*)))
       ; the concurrent run :r2 evaluated under a different identifier
       (not (equal (oa-key *oa-s*) (cadr (oa-offer *oa-old* :r2 *oa-offers*))))
       ; a run may not be offered twice
       (not (oa-nk-valid *oa-old* (cons '(:registration-evaluate :r :verified-1fa)
                                        *oa-offers*) *oa-p*))
       (equal (oa-count *oa-s* nil) '(0 0 0 0))
       (not (oa-next *oa-old* '(:registration-finalize :r :record-b nil) *oa-offers*)))
  :rule-classes nil)

; Each list is newest first. The last component of a count is r.
(defun oa-open-run (run ep tr)
  (cons (list :ke1 run ep (oa-device-ref *oa-s* run)) tr))
(defun oa-respond (run ep tr)
  (cons (list :ke2 run ep :continue) (oa-open-run run ep tr)))
(defun oa-close-run (run ep tr)
  (cons (list :cancel run ep) (oa-respond run ep tr)))
(defconst *oa-free* (oa-close-run 1 0 nil))
(defconst *oa-two* (oa-close-run 2 0 *oa-free*))
(defconst *oa-admin* (cons '(:reopen-admin 0 0 :authorized) *oa-two*))
(defconst *oa-before-success* (oa-respond 3 1 *oa-admin*))
(defconst *oa-success* (cons '(:ke3 3 1 :verified) *oa-before-success*))
(defconst *oa-declined*
  (list* '(:admission-refused) '(:settled) *oa-success*))
(defconst *oa-account* (oa-close-run 4 1 *oa-declined*))
(defthm oa-account-witness
  (and (oa-nk-valid *oa-s* *oa-account* *oa-p*)
       (oa-nk-all *oa-s* *oa-account* *oa-p*)
       (equal (oa-count *oa-s* *oa-free*) '(0 1 0 1))
       (equal (oa-count *oa-s* *oa-two*) '(0 2 0 2))
       (equal (oa-count *oa-s* *oa-admin*) '(0 2 1 2))
       (equal (oa-count *oa-s* *oa-before-success*) '(0 3 1 3))
       (equal (oa-count *oa-s* *oa-success*) '(1 0 0 0))
       (equal (oa-count *oa-s* *oa-declined*) '(1 0 0 0))
       (equal (oa-count *oa-s* *oa-account*) '(1 1 0 1))
       (equal (len (oa-history *oa-s* *oa-account*)) 4)
       (no-duplicatesp-equal (oa-history *oa-s* *oa-account*)))
  :rule-classes nil)

(defconst *oa-pending* (oa-respond 4 1 (oa-close-run 3 1 *oa-admin*)))
(defconst *oa-block* (cons '(:expire 4 1) *oa-pending*))
(defconst *oa-lastok* (cons '(:ke3 4 1 :verified) *oa-pending*))
(defthm oa-last-reservation-witness
  (and (oa-nk-valid *oa-s* *oa-block* *oa-p*)
       (oa-nk-valid *oa-s* *oa-lastok* *oa-p*)
       (equal (oa-count *oa-s* *oa-pending*) '(0 4 1 4))
       (equal (oa-count *oa-s* *oa-block*) '(0 4 1 4))
       (nk-blocked (oa-nk-state *oa-block* *oa-p*) *oa-p*)
       (equal (oa-count *oa-s* *oa-lastok*) '(1 0 0 0)))
  :rule-classes nil)

; Retransmission of an exact old reference is attributed to the old
; interval even after a new successful authentication and later closure.
(defconst *oa-retry*
  (cons (list :redeliver (car (oa-history *oa-s* *oa-free*))) *oa-account*))
(defconst *oa-snapshot* (cons (oa-exposure *oa-s*) *oa-retry*))
(defthm oa-retry-and-cutoff-witness
  (and (oa-nk-valid *oa-s* *oa-snapshot* *oa-p*)
       (oa-before-disclosure *oa-retry*)
       (not (oa-before-disclosure *oa-snapshot*))
       (equal (oa-count *oa-s* *oa-snapshot*) '(1 1 0 1))
       (equal (oa-history *oa-s* *oa-snapshot*) (oa-history *oa-s* *oa-account*)))
  :rule-classes nil)

; Client-side outcome, settlement, cancellation before release, and
; a separate service covered by the same admission contract.
(defconst *oa-stop*
  (list* '(:cancel 1 0) '(:ke2 1 0 :stop) (oa-open-run 1 0 nil)))
(defconst *oa-preclose* (cons '(:cancel 1 0) (oa-open-run 1 0 nil)))
(defconst *oa-other*
  (list* '(:settle-other 2 0) '(:release-other 2 0 :delivered)
         '(:reserve-other 2 0 :authorized) *oa-preclose*))
(defthm oa-settlement-witness
  (and (oa-nk-valid *oa-s* *oa-stop* *oa-p*)
       (equal (oa-client-outcome (cadr *oa-stop*)) :stop)
       (equal (oa-client-outcome (caddr *oa-stop*)) :unknown)
       (equal (oa-count *oa-s* *oa-stop*) '(0 1 0 1))
       (oa-nk-valid *oa-s* *oa-other* *oa-p*)
       (equal (oa-count *oa-s* *oa-preclose*) '(0 1 0 0))
       (equal (oa-count *oa-s* *oa-other*) '(0 2 0 1))
       (equal (oa-find *oa-s* (oa-ticket *oa-s* (cadr *oa-other*))
                       (cddr *oa-other*)) (cddr *oa-other*)))
  :rule-classes nil)

; In the protocol layer two outstanding reservations can settle out of
; order. The N/K witness independently enforces serialized admission.
(defconst *oa-overlap*
  (list* '(:ke2 1 0 :continue) '(:ke2 2 0 :continue)
         (oa-open-run 2 0 (oa-open-run 1 0 nil))))
(defthm oa-interleaving-witness
  (and (oa-trace-p *oa-s* *oa-overlap*)
       (oa-injective *oa-s* *oa-overlap*)
       (equal (oa-count *oa-s* *oa-overlap*) '(0 2 0 2))
       (not (oa-nk-valid *oa-s* *oa-overlap* *oa-p*)))
  :rule-classes nil)
