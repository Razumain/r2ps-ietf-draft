; W7.4c. Two N/K machines, one physical slot generation and one SP
; client. Run serials are renamed, not identified: the handler advances
; its own serial, while SP uses one plus the prior trace length.
(in-package "ACL2")
(include-book "events")

(defun wn-fields (a b)
  (and (equal (po-i a) (po-i b))
       (equal (po-h a) (po-h b))
       (equal (po-c a) (po-c b))
       (equal (po-u a) (po-u b))
       (equal (nk-short a) (nk-short b))
       (equal (nk-epoch a) (nk-epoch b))
       (equal (nk-phase a) (nk-phase b))))

; Keep the actual active serial available from the projected protocol
; phase when closing a run. Reopening and success need not coincide.
(defund wn-link (a b size serial)
  (and (wn-fields a b)
       (natp (nk-serial a)) (natp (nk-serial b))
       (<= (nk-serial a) (nk-serial b))
       (<= (nk-serial b) size)
       (or (not (nk-phase a))
           (and (equal (nk-phase a) :released)
                (equal serial (nk-serial b))))))

(defund wn-sync (ledger tr p)
  (wn-link ledger (sp-nk-state :c1 tr p) (len tr) (caddr (sp-phase :c1 tr))))

(defthm wn-base
  (and (wn-sync (po-init) nil p)
       (sp-nk-conform nil p))
  :hints (("Goal" :in-theory (enable wn-sync wn-link sp-nk-state sp-phase
                                     sp-nk-conform po-i po-h po-c po-u)))
  :rule-classes nil)

(defthm wn-counts
  (let ((projected (sp-nk-state :c1 tr p)))
    (implies (wn-sync ledger tr p)
             (and (equal (po-i ledger) (po-i projected))
                  (equal (po-h ledger) (po-h projected))
                  (equal (po-c ledger) (po-c projected))
                  (equal (po-u ledger) (po-u projected))
                  (equal (nk-short ledger) (nk-short projected))
                  (equal (nk-epoch ledger) (nk-epoch projected))
                  (equal (nk-phase ledger) (nk-phase projected)))))
  :hints (("Goal" :in-theory (enable wn-link wn-sync)))
  :rule-classes nil)
