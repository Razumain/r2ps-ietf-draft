; Option C cutoff on committed observations. Input history is the
; prefix through the declared horizon, most recent commit first.
(in-package "ACL2")
(include-book "ex-payment")

; The other approved G5p stop indices are supplied by the experiment.
; A passive disclosure or an observed unpaid evaluation is classified
; independently of the experiment's authorization label.
(defun ex-stop-reason (s tr observations other-stops)
  (and (consp tr)
       (or (ex-snapshot-class s (car tr))
           (and (ex-any-uncharged s (cdr (assoc-equal (len (cdr tr)) observations)) tr)
                :uncharged-installed)
           (and (member-equal (len (cdr tr)) other-stops) :other))))

(defun ex-first-cutoff (s tr observations other-stops)
  (if (atom tr) nil
    (or (ex-first-cutoff s (cdr tr) observations other-stops)
        (and (ex-stop-reason s tr observations other-stops) tr))))

(defun ex-measured (s tr observations other-stops)
  (or (ex-first-cutoff s tr observations other-stops) tr))

(defthm ex-option-c-disclosure-cutoff
  (implies (ex-snapshot-class s e)
           (equal (ex-stop-reason s (cons e past) observations other-stops)
                  (ex-snapshot-class s e)))
  :hints (("Goal" :in-theory (disable ex-snapshot-class ex-any-uncharged)))
  :rule-classes nil)

(defthm ex-uncharged-cutoff
  (implies (and (not (ex-snapshot-class s e))
                (ex-any-uncharged s (cdr (assoc-equal (len past) observations)) (cons e past)))
           (equal (ex-stop-reason s (cons e past) observations other-stops)
                  :uncharged-installed))
  :hints (("Goal" :in-theory (disable ex-snapshot-class ex-any-uncharged)))
  :rule-classes nil)

(defthm ex-cutoff-survives-later-commits
  (implies (ex-first-cutoff s tr observations other-stops)
           (equal (ex-first-cutoff s (append later tr) observations other-stops)
                  (ex-first-cutoff s tr observations other-stops)))
  :hints (("Goal" :induct (append later tr) :in-theory (disable ex-stop-reason))))

(defthm ex-measured-includes-cutoff-commit
  (implies (and (not (ex-first-cutoff s past observations other-stops))
                (ex-stop-reason s (cons e past) observations other-stops))
           (equal (ex-measured s (append later (cons e past)) observations other-stops)
                  (cons e past)))
  :hints (("Goal" :use ((:instance ex-cutoff-survives-later-commits (tr (cons e past))))
           :in-theory (disable ex-cutoff-survives-later-commits ex-stop-reason)))
  :rule-classes nil)

; A release observation and the ordinary completion may share a commit.
; The completion survives the cutoff, whatever its authorization label.
(defthm ex-measured-keeps-shared-completion
  (implies (and (oa-success e)
                (not (ex-first-cutoff s past observations other-stops))
                (ex-any-uncharged s (cdr (assoc-equal (len past) observations)) (cons e past)))
           (equal (car (ex-measured s (append later (cons e past)) observations other-stops)) e))
  :hints (("Goal" :use (ex-measured-includes-cutoff-commit ex-uncharged-cutoff)
           :in-theory (e/d (oa-success) (ex-stop-reason ex-measured ex-first-cutoff
                                        ex-any-uncharged))))
  :rule-classes nil)

; A later independent observation still fails G5o after the records cut.
; The projected trace remains valid with zero ledger counts.
(defthm ex-g5o-outlives-disclosure-cutoff
  (let* ((snapshot (list :db-leak nil (list :record-ref (nth 5 s))))
         (tr (list '(:unrelated) snapshot))
         (observations (list (list 1 (list :independent-evaluation (oa-key s) :observed)))))
    (and (equal (ex-measured s tr observations nil) (list snapshot))
         (oa-valid s (ex-project s tr) p)
         (equal (oa-count s (ex-project s tr)) '(0 0 0 0))
         (not (ex-paid-prefix s tr observations))))
  :hints (("Goal" :in-theory (enable oa-key oa-transition oa-release oa-reserve
                                      oa-success oa-action oa-reopen oa-protocol-p
                                      oa-ledger-gate oa-permits oa-h oa-charges oa-releases
                                      oa-result)))
  :rule-classes nil)
