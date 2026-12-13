; W3.2 slice only. GOALS 61b1cd6, one delivered verified opening.
; The result comes from a trusted primitive contract, not the network.
(in-package "ACL2")
(include-book "goals")
(include-book "witness")

(defthm sp-wire-local-step
  (let ((e (sp-wire-event wire result tr)))
    (implies (and e
                  (member-equal (list :received (nth 6 e)) tr)
                  (ds-check (nth 6 e) (sp-frame tr)))
             (and (eq (car e) :accept)
                  (sp-step-p e tr))))
  :hints (("Goal" :use sp-wire-to-receiver
           :in-theory (e/d (sp-step-p sp-accept-ok sp-wire-event sp-shape)
                           (sp-phase sp-owner sp-box sp-receive sp-frame
                            ds-check r2ps-check-jwe-hash r2ps-compact-split
                            r2ps-direct-jwe-p))))
  :rule-classes nil)

(defthm sp-wire-commit-slice
  (let ((e (sp-wire-event wire result tr)))
    (implies (and (sp-valid tr p) e
                  (member-equal (list :received (nth 6 e)) tr)
                  (ds-check (nth 6 e) (sp-frame tr))
                  (sp-permits e tr p))
             (and (sp-valid (cons e tr) p)
                  (sp-commit-evidence e tr)
                  (equal (car (r2ps-compact-split wire))
                         (sp-encoding (caddr e)))
                  (equal (nth 5 result) (r2ps-jwe-hash wire)))))
  :hints (("Goal" :use (sp-wire-local-step sp-wire-single-header sp-wire-to-receiver)
           :in-theory (disable sp-step-p sp-permits ds-check sp-frame
                               sp-commit-evidence sp-receive sp-owner
                               r2ps-direct-jwe-p r2ps-compact-split)
           :expand ((sp-trace-p (cons (sp-wire-event wire result tr) tr))
                    (sp-conform (cons (sp-wire-event wire result tr) tr) p))))
  :rule-classes nil)

; The actual receiver fixture is admitted, delivered and live. These
; ground facts exercise all operational premises of the instance.
(defthm sp-wire-commit-reachable-slice
  (and (sp-nk-valid *sp-sent* *sp-params*)
       (sp-wire-event *sp-wire* *sp-opened* *sp-sent*)
       (member-equal (list :received (nth 6 *sp-first-accept*)) *sp-sent*)
       (ds-check (nth 6 *sp-first-accept*) (sp-frame *sp-sent*))
       (sp-nk-permits *sp-first-accept* *sp-sent* *sp-params*)
       (sp-commit-evidence *sp-first-accept* *sp-sent*)
       (sp-ordinary "sid1" *sp-once*)
       (sp-ordinary "sid1" *sp-twice*)
       (sp-nk-valid *sp-once* *sp-params*))
  :rule-classes nil)

; Non-vacuity of the indexed G3s statement at the end of the example.
(defthm sp-witness-secrecy-slice
  (not (ds-derives (sp-key "sid1") (sp-frame *sp-twice*)))
  :hints (("Goal" :use ((:instance sp-nk-obligations
                           (p *sp-params*) (tr *sp-twice*) (i 0) (sid "sid1")))
           :in-theory (disable ds-derives)))
  :rule-classes nil)
