; W5.3. Separate the C2 premise on inputs from the client decision.
(in-package "ACL2")
(include-book "pending")
(include-book "envelope")

; :reply request-rx response wire. Index only by signed input, never
; by the recipient, service, a pending identifier or signature bytes.
(defun ra-source (fix input tr)
  (if (atom tr) nil
    (if (and (eq (caar tr) :reply)
             (equal input (ra-input fix (caddar tr))))
        (len (cdr tr))
      (ra-source fix input (cdr tr)))))

(defthm ra-source-index
  (implies (ra-source fix input tr)
           (< (ra-source fix input tr) (len tr)))
  :rule-classes :linear)

(defthm ra-source-facts
  (implies (ra-source fix input tr)
           (let* ((j (ra-source fix input tr)) (s (ra-at j tr)))
             (and (natp j) (< j (len tr))
                  (equal (car s) :reply)
                  (equal (ra-input fix (caddr s)) input))))
  :hints (("Goal" :induct (ra-source fix input tr)
           :in-theory (enable ra-at)))
  :rule-classes nil)

; Protected authority through the decision. Losing the server or its
; signing capability later has no effect on a past result.
(defun ra-safe (p tr)
  (not (or (member-equal (list :server-control (cadr p)) tr)
           (member-equal (list :ssk-exposure (ra-ssk p)) tr))))

; Ideal unforgeability at delivery. The response signer is dedicated to
; this protocol and publishes signed inputs only via :reply. This says
; nothing about pending entries, mode, originating request or acceptance.
(defun ra-c2 (fix tr)
  (if (atom tr) t
    (let ((wire (cadddr (car tr))))
      (and (implies (and (eq (caar tr) :deliver)
                         (ra-safe (ra-wire-peer wire) (cdr tr))
                         (ra-signed-p fix wire))
                    (ra-source fix (ra-wire-input wire) (cdr tr)))
           (ra-c2 fix (cdr tr))))))

(in-theory (disable ra-wire-peer ra-wire-input ra-ssk ra-source))

(defthm ra-c2-at
  (implies (and (ra-c2 fix tr) (eq (car (ra-at rx tr)) :deliver)
                (equal wire (cadddr (ra-at rx tr)))
                (ra-signed-p fix wire) (ra-safe (ra-wire-peer wire) tr))
           (ra-source fix (ra-wire-input wire) (ra-before rx tr)))
  :hints (("Goal" :induct (ra-at rx tr)
           :in-theory (disable ra-at-preserved)))
  :rule-classes nil)

(defun ra-origin (fix rx tr)
  (ra-source fix (ra-wire-input (cadddr (ra-at rx tr))) (ra-before rx tr)))

(defthm ra-source-before-receipt
  (implies (and (ra-c2 fix tr) (eq (car (ra-at rx tr)) :deliver)
                (equal wire (cadddr (ra-at rx tr)))
                (ra-signed-p fix wire) (ra-safe (ra-wire-peer wire) tr))
           (let* ((j (ra-origin fix rx tr)) (s (ra-at j tr)))
             (and (natp j) (< j rx) (< rx (len tr))
                  (equal (car s) :reply)
                  (equal (ra-input fix (caddr s)) (ra-wire-input wire)))))
  :hints (("Goal" :use (ra-c2-at (:instance ra-at-index (i rx))
                         (:instance ra-source-facts (input (ra-wire-input wire))
                                    (tr (ra-before rx tr)))
                         (:instance ra-prior-at (i (ra-origin fix rx tr)) (j rx)))
           :in-theory (disable ra-at ra-before ra-safe ra-c2)))
  :rule-classes nil)
