; W4.9 provisional defensive slice. PLAN 5.3, GOALS b7ae03c.
(in-package "ACL2")
(include-book "opa-ledger")
; Each ticket has an independent phase. Interleaving is unrestricted
; except for admission by the policy. Reopening cancels old attempts.
(defun oa-phase (s ticket tr)
  (if (atom tr) nil
    (let ((e (car tr)))
      (cond ((or (oa-success e) (oa-reopen e)) nil)
            ((not (equal (oa-ticket s e) ticket)) (oa-phase s ticket (cdr tr)))
            ((oa-reserve e) :reserved)
            ((oa-release e) (oa-client-outcome e))
            ((member-eq (car e) '(:ke3 :expire :cancel :settle-other)) nil)
            (t (oa-phase s ticket (cdr tr)))))))

; A registration run has its own pending reference. Its identity and
; externally authenticated authorization must match on finalization.
; 18a: each run has its own offer. Finalization must match the offer of
; its own run; any number of distinct runs may be pending.
(defun oa-offer (s run tr)
  (if (atom tr) nil
    (if (and (eq (caar tr) :registration-evaluate) (equal (cadar tr) run))
        (oa-reg-eval s run)
      (oa-offer s run (cdr tr)))))
(defun oa-next (s e tr)
  (and (eq (car e) :registration-finalize)
       (oa-reg-final s (oa-offer s (cadr e) tr) (cadr e) (caddr e) (cadddr e))))
(defun oa-transition (s e tr)
  (let* ((id (oa-ticket s e)) (run (cadr e)) (ep (caddr e))
         (phase (oa-phase s id tr)) (value (nth 3 e)))
    (and (not (eq (caar tr) :registration-finalize))
         (case (car e)
           (:registration-evaluate
            (and run (not (oa-offer s run tr)) (eq ep :verified-1fa)))
           (:registration-finalize (if (oa-next s e tr) t nil))
           (:ke1 (and (natp run) (natp ep)
                      (equal value (oa-device-ref s run))))
           (:ke2 (and (eq phase :reserved)
                      (or (eq value :continue) (eq value :stop))))
           (:ke3 (and (eq phase :continue)
                      (or (eq value :verified) (eq value :failed))))
           ((:cancel :expire) (if phase t nil))
           (:reserve-other (and (natp run) (natp ep) (eq value :authorized)))
           (:release-other (and (eq phase :reserved) (eq value :delivered)))
           (:settle-other (if phase t nil))
           ((:reopen-admin :reopen-auto) (eq value :authorized))
           (:redeliver t)
           (:db-leak (equal e (oa-exposure s)))
           ((:settled :admission-refused :unrelated) t)
           (otherwise nil)))))
(defun oa-protocol-p (s tr)
  (if (atom tr) (null tr)
    (and (oa-transition s (car tr) (cdr tr)) (oa-protocol-p s (cdr tr)))))
(defun oa-trace-p (s tr)
  (and (oa-protocol-p s tr) (oa-ledger-p s tr)))

; The interface emits no unclassified result. An active release uses
; the same subject and key as its reservation. Retransmission cannot
; create a new output. Terms, capabilities and secrets are abstract.
(defun oa-emission (s e)
  (case (car e)
    (:registration-evaluate (oa-reg-eval s (cadr e)))
    (:redeliver (cadr e))
    (otherwise (and (oa-release e) (oa-result (oa-ticket s e))))))
(defthm oa-output-cases
  (implies (and (oa-trace-p s (cons e tr)) (oa-emission s e))
           (or (and (eq (car e) :registration-evaluate)
                    (not (equal (cadr (oa-emission s e)) (oa-key s))))
               (and (eq (car e) :redeliver)
                    (member-equal (oa-emission s e) (oa-history s tr)))
               (and (oa-release e)
                    (equal (oa-emission s e) (oa-result (oa-ticket s e)))
                    (member-equal (oa-ticket s e) (oa-charges s tr))
                    (not (member-equal (oa-ticket s e) (oa-releases s tr))))))
  :hints (("Goal" :in-theory (e/d (oa-release oa-reserve)
                                  (oa-transition oa-key oa-reg-eval
                                   oa-history oa-charges oa-releases))))
  :rule-classes nil)
(defthm oa-commit-replaces
  (implies (and (oa-transition s e tr) (eq (car e) :registration-finalize))
           (and (oa-next s e tr)
                (not (equal (oa-key (oa-next s e tr)) (oa-key s)))
                (equal (oa-gen (oa-next s e tr)) (+ 1 (oa-gen s)))
                (not (oa-transition s later (cons e tr)))))
  :hints (("Goal" :use ((:instance oa-finalization-bound
                           (offer (oa-offer s (cadr e) tr)) (run (cadr e))
                           (record (caddr e)) (grant (cadddr e))))
           :in-theory (disable oa-key oa-gen oa-reg-final oa-offer)))
  :rule-classes nil)
(defthm oa-continue-only-after-ke2
  (implies (and (oa-transition s e tr) (oa-success e))
           (eq (oa-phase s (oa-ticket s e) tr) :continue))
  :hints (("Goal" :in-theory (enable oa-success)))
  :rule-classes nil)
(defthm oa-stop-no-completion
  (implies (and (eq (car e) :ke2) (eq (oa-client-outcome e) :stop)
                (equal (oa-ticket s e) (oa-ticket s next)) (eq (car next) :ke3))
           (not (oa-transition s next (cons e tr))))
  :hints (("Goal" :in-theory (enable oa-success oa-reserve oa-release)))
  :rule-classes nil)
