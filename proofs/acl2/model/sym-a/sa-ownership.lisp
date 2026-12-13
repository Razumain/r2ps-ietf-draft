;; GOALS G5o: run-resolved charge ownership on actual OA transitions.
(in-package "ACL2")
(include-book "../opa-witness")
(local (in-theory (disable oa-ticket oa-release oa-reserve oa-success oa-reopen)))
(local (in-theory (enable oa-protocol-p oa-ledger-gate oa-charges)))

(defthm sa-live-charge
  (implies (and (oa-ledger-p s tr) (oa-phase s ticket tr))
           (member-equal ticket (oa-charges s tr)))
  :hints (("Goal" :induct (oa-phase s ticket tr)
           :in-theory (disable oa-client-outcome oa-releases oa-unused oa-history))))

(defun sa-settlement (e)
  (if (member-eq (car e) '(:ke3 :expire :cancel :settle-other)) t nil))

(defthm sa-settlement-live
  (implies (and (oa-transition s e tr) (sa-settlement e))
           (oa-phase s (oa-ticket s e) tr))
  :hints (("Goal" :in-theory (disable oa-phase oa-offer oa-next)))
  :rule-classes nil)

;; The ticket includes source, subject, key, run, and epoch. The matching
;; reservation precedes this commit. No intervening success changed its owner.
(defthm sa-charge-provenance
  (let* ((id (oa-ticket s e)) (past (oa-find s id tr)))
    (implies (and (oa-trace-p s (cons e tr))
                  (or (sa-settlement e) (oa-release e)))
             (and (consp past) (oa-reserve (car past))
                  (equal (oa-ticket s (car past)) id)
                  (equal (cadar past) (cadr e))
                  (equal (oa-i (cdr past)) (oa-i tr))
                  (< (len (cdr past)) (len tr)))))
  :hints (("Goal" :use (sa-settlement-live
                        (:instance sa-live-charge (ticket (oa-ticket s e)))
                        (:instance oa-find-reservation (ticket (oa-ticket s e)))
                        (:instance oa-prior-charge)
                        (:instance oa-same-ticket-same-binding
                          (s2 s) (e2 (car (oa-find s (oa-ticket s e) tr)))))
           :in-theory (disable oa-transition oa-phase oa-find oa-i oa-ledger-gate
                               oa-charges sa-live-charge sa-settlement)))
  :rule-classes nil)

(defthm sa-owner-motion
  (and (implies (or (oa-reserve e) (oa-reopen e) (oa-release e))
                (and (not (oa-success e))
                     (equal (oa-i (cons e tr)) (oa-i tr))))
       (implies (sa-settlement e)
                (equal (oa-i (cons e tr))
                       (+ (oa-i tr) (if (oa-success e) 1 0)))))
  :hints (("Goal" :in-theory (enable oa-reserve oa-reopen oa-release oa-success)))
  :rule-classes nil)
