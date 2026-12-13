; W7.4b. The lifecycle being simulated never reopens a frozen slot.
; Inspect only the epoch in the two concrete, local accounting snapshots
; used by the projection. No serial, charge, bound or SP verdict is assumed.
(in-package "ACL2")
(include-book "u-unified")

(defun ul-epoch-ok (k row)
  (let ((st (h-get :before row)) (req (h-get :req row)))
    (case k
      (:start (equal (nk-epoch (h-ledger st req)) 0))
      (:finish (equal (nk-epoch (h-get :ledger (h-pending st req))) 0))
      (otherwise t))))

(defun ul-epoch-zero (client xs)
  (if (atom xs) t
    (and (ul-epoch-ok (ul-kind client (car xs)) (cadar xs))
         (ul-epoch-zero client (cdr xs)))))

; This invariant is a conclusion about the original SP trace. In particular
; the serial of an open run is shared between the SP phase and the NK
; machine. Its upper bound makes the next projected ordinal fresh.
(defun ul-nk-sync (s tr p)
  (let* ((open (eq (ul-at s) :pending))
         (ledger (sp-nk-state :c1 tr p)))
    (and (natp (nk-serial ledger)) (<= (nk-serial ledger) (len tr))
         (equal (nk-epoch ledger) 0)
         (equal (nk-phase ledger) (and open :released))
         (equal (nk-short ledger) (if open 1 0))
         (equal (po-c ledger) (if open 1 0))
         (equal (po-u ledger) 0)
         (implies open (equal (caddr (sp-phase :c1 tr)) (nk-serial ledger))))))

(defthm ul-nk-initial
  (ul-nk-sync (ul-zero) nil p)
  :hints (("Goal" :in-theory (enable sp-nk-state sp-phase po-c po-u))))
