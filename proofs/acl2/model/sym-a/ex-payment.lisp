; G5o installed-key release coverage and the distinct G5p cutoff reason.
; Output references use the existing oa-result or oa-reg-eval shape.
(in-package "ACL2")
(include-book "ex-disclosure")

; Release attribution is cumulative in this fixed generation. A late
; delivery may still refer to the reservation in a closed interval.
(defun ex-reserved-p (s ticket tr)
  (if (atom tr) nil
    (or (and (oa-reserve (car tr))
             (equal ticket (oa-ticket s (car tr))))
        (ex-reserved-p s ticket (cdr tr)))))

(local
 (defthm ex-current-charge-is-reserved
   (implies (member-equal ticket (oa-charges s tr))
            (ex-reserved-p s ticket tr))
   :hints (("Goal" :induct (ex-reserved-p s ticket tr)
            :in-theory (enable oa-charges)))))

(defun ex-output-paid (s out tr)
  (and (equal out (oa-result (cadr out)))
       (ex-reserved-p s (cadr out) tr)))

(local
 (defthm ex-history-charge-is-reserved
   (implies (and (oa-ledger-p s tr)
                 (member-equal out (oa-history s tr)))
            (ex-output-paid s out tr))
   :hints (("Goal" :induct (oa-history s tr)
            :in-theory (enable oa-ledger-gate oa-result)))))

(local
 (defthm ex-payment-survives-next-commit
   (implies (ex-output-paid s out tr)
            (ex-output-paid s out (cons e tr)))))

(local
 (defthm ex-pay-current-charge
   (implies (member-equal ticket (oa-charges s tr))
            (ex-output-paid s (oa-result ticket) (cons e tr)))
   :hints (("Goal" :in-theory (enable oa-result)))))

(defun ex-output-key (out)
  (case (car out)
    (:released (cadr (cadr out)))
    (:independent-evaluation (cadr out))
    (otherwise nil)))

(defun ex-uncharged-installed (s out tr)
  (and (equal (ex-output-key out) (oa-key s))
       (not (ex-output-paid s out tr))))

; Normal releases and retransmissions are covered. An independent
; registration evaluation has a distinct installed-key reference.
(defthm ex-model-emission-covered
  (implies (oa-trace-p s (cons e tr))
           (not (ex-uncharged-installed s (oa-emission s e) (cons e tr))))
  :hints (("Goal" :use oa-output-cases
           :in-theory (e/d (oa-key oa-trace-p oa-release)
                           (oa-transition oa-protocol-p oa-ledger-gate
                            oa-history oa-charges oa-releases ex-output-paid))))
  :rule-classes nil)

; Output lists come from independent observation of actual releases at
; commit indices (oldest-first, zero-based). This input ranges over other
; interfaces too. A charge committed in the same cut is available to it.
(defun ex-any-uncharged (s outputs tr)
  (if (atom outputs) nil
    (or (ex-uncharged-installed s (car outputs) tr)
        (ex-any-uncharged s (cdr outputs) tr))))

(defun ex-paid-prefix (s tr observations)
  (if (atom tr) t
    (and (not (ex-any-uncharged s (cdr (assoc-equal (len (cdr tr)) observations)) tr))
         (ex-paid-prefix s (cdr tr) observations))))

(local
 (defthm ex-uncharged-is-detected
   (implies (and (member-equal out outputs) (ex-uncharged-installed s out tr))
            (ex-any-uncharged s outputs tr))
   :hints (("Goal" :induct (ex-any-uncharged s outputs tr)
            :in-theory (disable ex-uncharged-installed)))))

(defthm ex-unpaid-output-violates-g5o
  (implies (and (member-equal out (cdr (assoc-equal (len past) observations)))
                (equal (ex-output-key out) (oa-key s))
                (not (ex-output-paid s out (cons e past))))
           (not (ex-paid-prefix s (cons e past) observations)))
  :hints (("Goal" :expand ((ex-paid-prefix s (cons e past) observations))
           :use ((:instance ex-uncharged-is-detected
                  (outputs (cdr (assoc-equal (len past) observations)))))))
  :rule-classes nil)
