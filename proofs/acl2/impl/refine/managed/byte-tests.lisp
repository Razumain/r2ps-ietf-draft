;; Positive and malformed independent extension records. These tests
;; change the caller's observations only. The three byte rows stay fixed.
(in-package "ACL2")
(include-book "bytes")

(defun um-byte-case (observations)
  (um-bytes (cadr (nth 4 *rs-signed*))
            (cadr (nth 2 *rs-signed*))
            (cadr (nth 1 *rs-signed*))
            observations))

(defthm um-public-bytes
  (um-bytes (cadr (nth 4 *rs-signed*))
            (cadr (nth 2 *rs-signed*))
            (cadr (nth 1 *rs-signed*))
            (um-fixture))
  :rule-classes nil)

;; Edit exactly one field in one of the three receipts.
(defun um-byte-change (i field value)
  (let* ((logs (um-fixture)) (obs (nth i logs)))
    (update-nth i (update-nth field value obs) logs)))

(defun um-byte-return (i field value)
  (um-byte-change i 9 (update-nth field value (nth 9 (nth i (um-fixture))))))

(defthm um-wrong-caller-or-handle
  (let* ((private (car (um-fixture)))
         (scope (nth 3 private)) (handle (nth 5 private)))
    (and (not (um-byte-case (um-byte-change 0 2 :other-caller)))
         (not (um-byte-case (um-byte-change 0 3 (update-nth 1 2 scope))))
         (not (um-byte-case (um-byte-change 0 5 (update-nth 3 "other" handle))))
         (not (um-byte-case (um-byte-change 0 6 :credential)))
         (not (um-byte-case (um-byte-change 0 4 :finalize)))))
  :rule-classes nil)

(defthm um-wrong-input-or-completion
  (let* ((private (car (um-fixture))) (other (cadr (um-fixture)))
         (other-input (nth 8 other)) (other-signature (nth 4 (nth 9 other))))
    (and (not (um-byte-case (um-byte-change 0 8 other-input)))
         (not (um-byte-case (um-byte-return 0 0 :pending)))
         (not (um-byte-case (um-byte-return 0 1 :credential)))
         (not (um-byte-case (um-byte-return 0 2 (update-nth 3 "other" (nth 5 private)))))
         (not (um-byte-case (um-byte-return 0 3 other-input)))
         (not (um-byte-case (um-byte-return 0 4 other-signature)))
         (not (um-byte-case (um-byte-change 1 8 (nth 8 private))))
         (not (um-byte-case (um-byte-return 2 0 :cancelled)))
         (not (um-byte-case (cdr (um-fixture))))))
  :rule-classes nil)

;; Even a self-consistent pair of request and return cannot substitute
;; the WebAuthn credential for the authorized CSK or move a valid
;; signature and its exact input between operations.
(defthm um-wrong-paired-transfer
  (let* ((logs (um-fixture)) (private (car logs)) (other (cadr logs))
         (scope (nth 3 private)) (done (nth 9 private))
         (cred (list :authorized-handle scope :credential *hfc-cred* *hfd-public*))
         (swapped (update-nth 9 (update-nth 1 :credential (update-nth 2 cred done))
                              (update-nth 6 :credential (update-nth 5 cred private))))
         (moved (update-nth 9 (nth 9 other) (update-nth 8 (nth 8 other) private))))
    (and (not (um-byte-case (cons swapped (cdr logs))))
         (not (um-byte-case (cons moved (cdr logs))))))
  :rule-classes nil)
