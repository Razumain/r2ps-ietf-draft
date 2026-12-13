;; Each cut is computed from a concrete dispatch and its strict prefix.
;; The original row, occurrence and time witnesses remain available.
(in-package "ACL2")
(include-book "local-model")

(defun rx-nonce (row) (h-get :nonce (h-get :req row)))
(defun rx-challenge (row xs)
  (h-get :challenge (rx-run (rx-completion row xs))))

(defund rx-fresh-draws (row xs)
  (rx-ids (rx-sid row) (rx-nonce (rx-issue row xs))
          (rx-nonce (rx-completion row xs)) (rx-nonce row)))

(defund rx-bindings (row xs)
  (let* ((final (rx-completion row xs)) (first (rx-issue row xs))
         (run (rx-run final)) (mech (rx-mech row)) (client (rx-actor row))
         (sender (rx-sender row xs)))
    (and (equal client (rx-actor final)) (equal client (rx-actor first))
         (equal mech (h-get :mech (h-get :req final)))
         (equal mech (h-get :mech (h-get :req first)))
         (equal (rx-sid row) (h-get :sid run))
         (equal (r-iv (h-get :wire sender)) (r-iv (h-get :wire row)))
         (member-equal (list :rx final) (rx-older (list :emit sender) xs))
         (if (equal mech "opaque") t
           (and (equal mech "fido2") (rx-challenge row xs))))))

(defund rx-prior (row xs)
  (let* ((sender (rx-sender row xs)) (first (rx-issue row xs))
         (final (rx-completion row xs)) (n (rx-nonce first)) (sid (rx-sid row)))
    (rx-sent sid (r-label sender) (rx-nonce row) (r-iv (h-get :wire sender))
       (if (equal (rx-mech row) "opaque")
           (rx-opaque sid n (r-header (h-get :wire first)) (r-header (h-get :reply first)))
         (rx-fido sid n (rx-nonce final) (rx-challenge row xs))))))

(defund rx-accepted (row)
  (rx-arrive (rx-sid row) (r-label row) (rx-nonce row) (r-iv (h-get :wire row))))

(defun rx-good (initial row xs c clock)
  (and (r-concrete initial (cons (list :rx row) xs)) (r9-changed row)
       (rx-crypto row xs c clock) (rr-clocks (h-get :now row) xs)
       (rx-fresh-draws row xs) (rx-bindings row xs)))

(local (in-theory (disable r-concrete r9-changed rr-clocks rx-crypto rx-mech rx-actor
                            rx-nonce rx-run rx-issue rx-completion rx-sender rx-older
                            rx-previous rx-challenge rx-sid r-label r-iv r-header
                            rx-opaque rx-fido rx-arrive rx-sent rx-ids
                            sp-step-p sp-trace-p sp-target fi-step fi-valid
                            fi-created sp-record r-calls fp-valid fp-profile)))

(defthm rx-simulate-cut
  (let* ((e (rx-accepted row)) (tr (rx-prior row xs))
         (o (equal (rx-mech row) "opaque")))
    (implies (rx-good initial row xs c clock)
             (and (sp-target e tr)
                  (if o (and (sp-trace-p tr) (sp-step-p e tr))
                    (and (fi-valid tr) (fi-step e tr)
                         (fi-created (car (sp-record (rx-sid row) tr))))))))
  :hints (("Goal" :use (rx-real-sender
                (:instance rx-opaque-receipt
                    (sid (rx-sid row)) (n (rx-nonce (rx-issue row xs)))
                    (m (rx-nonce (rx-completion row xs))) (nonce (rx-nonce row))
                    (d (r-label row)) (iv (r-iv (h-get :wire row)))
                    (ep (r-header (h-get :wire (rx-issue row xs))))
                    (reply (r-header (h-get :reply (rx-issue row xs)))))
                (:instance rx-fido-receipt
                    (sid (rx-sid row)) (n (rx-nonce (rx-issue row xs)))
                    (m (rx-nonce (rx-completion row xs))) (nonce (rx-nonce row))
                    (d (r-label row)) (iv (r-iv (h-get :wire row)))
                    (ch (rx-challenge row xs))))
           :in-theory (enable rx-accepted rx-prior rx-bindings rx-fresh-draws)))
  :rule-classes nil)

(local
 (defthm rx-selector
   (and (equal (car (rx-accepted row)) :accept)
        (equal (caddr (rx-accepted row)) (rx-sid row)))
   :hints (("Goal" :in-theory (enable rx-accepted rx-arrive)))))

(defund rx-l1-result (row xs p)
  (let* ((e (rx-accepted row)) (tr (rx-prior row xs)) (rows (r-calls p tr)))
    (if (equal (rx-mech row) "opaque")
        (and (sp-trace-p (cons e tr)) (sp-commit-evidence e tr)
             (no-duplicatesp-equal (sp-map (cons e tr))))
      (and (fp-valid p (cons e tr) (r-calls p (cons e tr)))
           (fp-agreement p e tr rows) (fp-server p e tr rows)))))

(defthm rx-transfer
  (implies (and (rx-good initial row xs c clock) (fp-profile p))
           (rx-l1-result row xs p))
  :hints (("Goal" :use (rx-simulate-cut
               (:instance sp-commit-safe (e (rx-accepted row)) (xs (rx-prior row xs)))
               (:instance sp-g1a-injective-slice (tr (cons (rx-accepted row) (rx-prior row xs))))
               (:instance fp-g1a (e (rx-accepted row)) (tr (rx-prior row xs))
                  (rows (r-calls p (rx-prior row xs))))
               (:instance fp-g1b-fido2 (e (rx-accepted row)) (tr (rx-prior row xs))
                  (rows (r-calls p (rx-prior row xs)))))
           :expand ((:free (a b) (sp-trace-p (cons a b)))
                    (:free (a b) (fi-valid (cons a b))))
           :in-theory (e/d (rx-l1-result fp-valid)
                  (rx-good sp-commit-safe sp-commit-evidence sp-g1a-injective-slice sp-map
                           fp-server fp-agreement))))
  :rule-classes nil)

;; The antecedent has no L1 validity or scheduling hypotheses. The
;; checked origin and factor conclusions rule out an empty projection.
(defthm rx-g1-transfer
  (let* ((first (rx-issue row xs)) (final (rx-completion row xs))
         (sender (rx-sender row xs)))
    (implies (rx-good initial row xs c clock)
             (and (member-equal (list :rx first) (rx-previous row xs))
                  (rx-first (h-run-key (h-get :req final)) (rx-run final) first)
                  (member-equal (list :rx final) xs) (rh-completed final)
                  (member-equal (list :emit sender) xs)
                  (equal (r-label sender) (r-label row))
                  (not (rr-seen (r-label row) xs))
                  (rx-l1-result row xs :platform) (rx-l1-result row xs :managed))))
  :hints (("Goal" :use (rx-real-chain rx-real-sender
                rr-dispatch-enter rr-unique-label
                (:instance rx-transfer (p :platform)) (:instance rx-transfer (p :managed)))
           :in-theory (e/d (fp-profile r-concrete)
                     (r-last-state rx-first rr-seen rr-enter h-run-key))))
  :rule-classes nil)
