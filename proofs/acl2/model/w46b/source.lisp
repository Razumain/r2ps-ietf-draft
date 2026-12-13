; W4.6b suite variant of response/source.lisp at 71c830d. Reuses RA pending and history.
; W5.3. Separate the C2 premise on inputs from the client decision.
(in-package "ACL2")
(include-book "../response/pending")
(include-book "envelope")

; :reply request-rx response wire. Index only by signed input, never
; by the recipient, service, a pending identifier or signature bytes.
(defun rb-source (fix input tr)
  (if (atom tr) nil
    (if (and (eq (caar tr) :reply)
             (equal input (rb-input fix (caddar tr))))
        (len (cdr tr))
      (rb-source fix input (cdr tr)))))

(defthm rb-source-index
  (implies (rb-source fix input tr)
           (< (rb-source fix input tr) (len tr)))
  :rule-classes :linear)

(defthm rb-source-facts
  (implies (rb-source fix input tr)
           (let* ((j (rb-source fix input tr)) (s (ra-at j tr)))
             (and (natp j) (< j (len tr))
                  (equal (car s) :reply)
                  (equal (rb-input fix (caddr s)) input))))
  :hints (("Goal" :induct (rb-source fix input tr)
           :in-theory (enable ra-at)))
  :rule-classes nil)

; Protected authority through the decision. Losing the server or its
; signing capability later has no effect on a past result.
(defun rb-safe (p tr)
  (not (or (member-equal (list :server-control (cadr p)) tr)
           (member-equal (list :ssk-exposure (rb-ssk p)) tr))))

; Ideal unforgeability at delivery. The response signer is dedicated to
; this protocol and publishes signed inputs only via :reply. This says
; nothing about pending entries, mode, originating request or acceptance.
(defun rb-c2 (fix tr)
  (if (atom tr) t
    (let ((wire (cadddr (car tr))))
      (and (implies (and (eq (caar tr) :deliver)
                         (rb-safe (rb-wire-peer wire) (cdr tr))
                         (rb-signed-p fix wire))
                    (rb-source fix (rb-wire-input wire) (cdr tr)))
           (rb-c2 fix (cdr tr))))))

(in-theory (disable rb-wire-peer rb-wire-input rb-ssk rb-source))

(defthm rb-c2-at
  (implies (and (rb-c2 fix tr) (eq (car (ra-at rx tr)) :deliver)
                (equal wire (cadddr (ra-at rx tr)))
                (rb-signed-p fix wire) (rb-safe (rb-wire-peer wire) tr))
           (rb-source fix (rb-wire-input wire) (ra-before rx tr)))
  :hints (("Goal" :induct (ra-at rx tr)
           :in-theory (disable ra-at-preserved)))
  :rule-classes nil)

(defun rb-origin (fix rx tr)
  (rb-source fix (rb-wire-input (cadddr (ra-at rx tr))) (ra-before rx tr)))

(defthm rb-source-before-receipt
  (implies (and (rb-c2 fix tr) (eq (car (ra-at rx tr)) :deliver)
                (equal wire (cadddr (ra-at rx tr)))
                (rb-signed-p fix wire) (rb-safe (rb-wire-peer wire) tr))
           (let* ((j (rb-origin fix rx tr)) (s (ra-at j tr)))
             (and (natp j) (< j rx) (< rx (len tr))
                  (equal (car s) :reply)
                  (equal (rb-input fix (caddr s)) (rb-wire-input wire)))))
  :hints (("Goal" :use (rb-c2-at (:instance ra-at-index (i rx))
                         (:instance rb-source-facts (input (rb-wire-input wire))
                                    (tr (ra-before rx tr)))
                         (:instance ra-prior-at (i (rb-origin fix rx tr)) (j rx)))
           :in-theory (disable ra-at ra-before rb-safe rb-c2)))
  :rule-classes nil)
