; W7.4. Project the handler's policy onto pkg9's accounting counters.
; No N/K specialization, and no implication from a policy permit to
; authentication. The shadow accepts at least the checked actual steps.
(in-package "ACL2")
(include-book "../handlers/accounting")
(include-book "../../model/opa-g5o")

(defun r5-admit (e s p)
  (cond ((eq (car e) :evaluate-request) (< (po-c s) (h-cap (po-h s) p)))
        ((eq (car e) :release) (< 0 (po-u s)))
        ((po-reopen e) (<= (po-c s) (h-cap (+ 1 (po-h s)) p)))
        (t t)))
(defun r5-update (e s p) (declare (ignore e s p)) nil)
(defun r5-aux (s p) (declare (ignore s p)) t)
(defun r5-move (e s p)
  (if (r5-admit e s p) (po-move e s (r5-update e s p)) s))

(oa-policy-def r5-state r5-permits r5-conform r5-valid r5-move r5-admit sp-allow)
(oa-prefix-def r5-row r5-all h-cap)

(defthm r5-g5o
  (implies (r5-valid s tr p)
           (and (r5-all s tr p) (no-duplicatesp-equal (oa-history s tr))))
  :hints (("Goal"
           :use ((:functional-instance oa-g5o
                   (po-b h-cap) (po-admit r5-admit)
                   (po-aux-ok r5-aux) (po-update r5-update)
                   (po-step r5-move) (sp-filter sp-allow)
                   (oa-state r5-state) (oa-permits r5-permits)
                   (oa-conform r5-conform) (oa-valid r5-valid)
                   (oa-row r5-row) (oa-all r5-all)))
           :in-theory (enable po-shape po-i po-h po-c)
           :expand ((r5-all s tr p) (r5-state tr p)
                    (r5-conform tr p) (r5-move e s p))))
  :rule-classes nil)

(defthm r5-counts
  (implies (r5-conform tr p)
           (and (equal (len (oa-charges s tr)) (po-c (r5-state tr p)))
                (equal (oa-h tr) (po-h (r5-state tr p)))
                (equal (oa-i tr) (po-i (r5-state tr p)))))
  :hints (("Goal"
           :use ((:functional-instance oa-counts-agree
                   (po-b h-cap) (po-admit r5-admit)
                   (po-aux-ok r5-aux) (po-update r5-update)
                   (po-step r5-move) (sp-filter sp-allow)
                   (oa-state r5-state) (oa-permits r5-permits)
                   (oa-conform r5-conform)))))
  :rule-classes nil)

; Each reservation is labelled by its strict prefix length. This is
; a ghost occurrence index, distinct from the opaque handler run ID.
(defun r5-numbered (tr)
  (if (atom tr) t
    (and (implies (oa-reserve (car tr)) (equal (cadar tr) (len (cdr tr))))
         (r5-numbered (cdr tr)))))

(defun r5-ke1 (s tr)
  (list :ke1 (len tr) (oa-h tr) (oa-device-ref s (len tr))))
(defun r5-ke2 (tr outcome)
  (list :ke2 (len tr) (oa-h tr) outcome))
(defun r5-extend (s tr outcome)
  (list* (r5-ke2 tr outcome) (r5-ke1 s tr) tr))

(local
 (defthm r5-fresh
   (implies (and (r5-numbered tr) (<= (len tr) (nth 3 ticket)))
            (oa-unused s ticket tr))
   :hints (("Goal" :induct (len tr) :in-theory (enable oa-ticket)))))

(defthm r5-reservation-fresh
  (implies (r5-numbered tr)
           (oa-unused s (oa-ticket s (r5-ke1 s tr)) tr))
  :hints (("Goal" :use (:instance r5-fresh (ticket (oa-ticket s (r5-ke1 s tr))))
           :in-theory (e/d (oa-ticket) (r5-fresh)))))

(defthm r5-ledger-step
  (implies (and (oa-ledger-p s tr) (r5-numbered tr))
           (and (oa-ledger-p s (r5-extend s tr outcome))
                (r5-numbered (r5-extend s tr outcome))))
  :hints (("Goal"
           :use (r5-reservation-fresh
                 (:instance oa-fresh-absent (ticket (oa-ticket s (r5-ke1 s tr))))
                 (:instance oa-injection)
                 (:instance oa-member-subset (x (oa-ticket s (r5-ke1 s tr)))
                          (a (oa-releases s tr)) (b (oa-charges s tr))))
           :in-theory (e/d (oa-injective oa-ledger-gate oa-ticket oa-charges
                                         oa-releases oa-reserve oa-release oa-success)
                           (oa-injection oa-key oa-subject r5-reservation-fresh)))))

(local
 (defthm r5-h-natural
   (natp (oa-h tr)) :rule-classes :type-prescription
   :hints (("Goal" :induct (len tr) :in-theory (enable oa-h)))))

(defthm r5-protocol-step
  (implies (and (oa-protocol-p s tr)
                (not (eq (caar tr) :registration-finalize))
                (member-eq outcome '(:continue :stop)))
           (oa-protocol-p s (r5-extend s tr outcome)))
  :hints (("Goal" :in-theory (e/d (oa-protocol-p oa-ticket oa-reserve oa-release
                                     oa-reopen oa-success) (oa-key oa-subject)))))

(defthm r5-policy-step
  (let ((x (r5-state tr p)) (y (r5-state (r5-extend s tr outcome) p)))
    (implies (and (r5-conform tr p) (equal (po-u x) 0)
                  (< (po-c x) (h-cap (po-h x) p)))
             (and (r5-conform (r5-extend s tr outcome) p)
                  (equal (po-i y) (po-i x)) (equal (po-h y) (po-h x))
                  (equal (po-c y) (+ 1 (po-c x))) (equal (po-u y) 0))))
  :hints (("Goal" :in-theory (enable po-i po-h po-c oa-action oa-reserve
                                     oa-release oa-reopen oa-success))))

; Prior projection for one already installed subject. There is no
; pending charge credit between handler calls. The old ledger and the
; L1 history counters, computed independently, must agree at the cut.
(defund r5-linked (s tr p ledger)
  (let ((x (r5-state tr p)))
    (and (r5-valid s tr p) (r5-numbered tr)
         (not (eq (caar tr) :registration-finalize))
         (equal (po-u x) 0)
         (equal (po-i x) (po-i ledger))
         (equal (po-h x) (po-h ledger))
         (equal (po-c x) (po-c ledger)))))

(defthm r5-initial
  (implies (h-account-params p)
           (r5-linked s nil p (h-zero)))
  :hints (("Goal" :use h-account-initial
           :in-theory (enable r5-linked po-i po-h po-c oa-protocol-p))))

(local (in-theory (disable r5-state r5-extend r5-valid r5-numbered r5-conform
                           oa-ledger-p oa-protocol-p oa-trace-p po-u)))
(defthm r5-projection
  (implies (and (r5-linked s tr p ledger)
                (member-eq outcome '(:continue :stop))
                (h-account :reserve ledger p))
           (r5-linked s (r5-extend s tr outcome) p (h-account :reserve ledger p)))
  :hints (("Goal"
           :use (r5-ledger-step r5-protocol-step r5-policy-step
                 (:instance h-account-charge-before-release (s ledger))
                 (:instance h-account-no-refund (s ledger) (event :reserve))
                 (:instance h-account-transition (s ledger) (event :reserve))
                 (:instance h-account-bounded (s ledger)))
           :in-theory (e/d (r5-linked r5-valid oa-trace-p r5-extend po-shape)
                           (r5-ledger-step r5-protocol-step r5-policy-step))))
  :rule-classes nil)
