; W4.9 provisional defensive slice. PLAN 5.3, GOALS b7ae03c G5o.
; Free references, never key material. S is a single installed subject
; (seed-ref context slot credential-id generation record-ref run-ref).
; Decision 18a: the OPRF identifier is fresh per registration or update
; run. run-ref names the run that installed this generation (NIL for a
; provisioned initial record). Distinct runs never share an identifier.
(in-package "ACL2")
(defun oa-gen (s) (nfix (nth 4 s)))
(defun oa-run (s) (nth 6 s))
(defun oa-id (s g run) (list :credential (cadr s) (caddr s) (cadddr s) g run))
(defun oa-key (s) (list :oprf-ref (car s) (oa-id s (oa-gen s) (oa-run s))))
(defun oa-replacement (s record run)
  (list (car s) (cadr s) (caddr s) (cadddr s) (+ 1 (oa-gen s)) record run))
(defun oa-subject (s) (list :opaque (cadr s) (caddr s) (cadddr s) (oa-gen s)))

; Only the protected generation-specific registration interface is in
; scope. Evaluation returns an opaque reference to the namespace of this
; run in the next generation (18a: per run, not per generation).
(defun oa-reg-eval (s run)
  (list :independent-evaluation (oa-key (oa-replacement s nil run)) run))
(defun oa-reg-final (s offer run record grant)
  (and (equal offer (oa-reg-eval s run)) record
       (equal grant (list :authorized (oa-subject s) run record))
       (oa-replacement s record run)))

(defthm oa-generation-separated
  (not (equal (oa-key (oa-replacement s record run)) (oa-key s))))
(defthm oa-identifier-injective
  (implies (equal (oa-id s g run) (oa-id s other run2))
           (and (equal g other) (equal run run2)))
  :rule-classes nil)
; 18a. Two registration runs never evaluate under the same identifier,
; including concurrent runs for the same proposed generation.
(defthm oa-run-separated
  (implies (not (equal run run2))
           (not (equal (cadr (oa-reg-eval s run)) (cadr (oa-reg-eval s run2))))))
(defthm oa-registration-independent
  (not (equal (cadr (oa-reg-eval s run)) (oa-key s))))
(defthm oa-finalization-bound
  (let ((next (oa-reg-final s offer run record grant)))
    (implies next
             (and (equal (oa-gen next) (+ 1 (oa-gen s)))
                  (equal (oa-key next) (cadr offer))
                  (not (equal (oa-key next) (oa-key s)))
                  (equal (nth 5 next) record)
                  (equal (oa-run next) run)
                  (equal grant (list :authorized (oa-subject s) run record)))))
  :rule-classes nil)

; A database exposure is an annotation of the disclosed classes. No secret
; values are represented. It ends the sole-interface probability premise.
(defun oa-exposure (s)
  (list :db-leak (list :seed-ref (car s)) (list :record-ref (nth 5 s))))
(defun oa-before-disclosure (tr)
  (if (atom tr) t
    (and (not (eq (caar tr) :db-leak)) (oa-before-disclosure (cdr tr)))))
(defthm oa-db-cutoff
  (not (oa-before-disclosure (cons (oa-exposure s) tr))))

; An observation carries the public phase and opaque local outcome only.
; The DE-PWD device boundary is a typed authorization reference.
(defun oa-device-ref (s run) (list :device-authorized (oa-subject s) run))
(defun oa-client-outcome (e)
  (if (eq (car e) :ke2) (nth 3 e) :unknown))
(defthm oa-no-early-outcome
  (implies (eq (car e) :ke1) (eq (oa-client-outcome e) :unknown)))

; Inputs are committed interface events. Run and epoch are slots 1 and 2.
; Each active call is indexed by a charge identity. An output is uniquely
; named by the charge identity, with no second output per identity.
(defun oa-success (e)
  (and (eq (car e) :ke3) (eq (nth 3 e) :verified)))
(defun oa-source (e)
  (if (member-eq (car e) '(:reserve-other :release-other :settle-other)) :other :login))
(defun oa-reserve (e) (if (member-eq (car e) '(:ke1 :reserve-other)) t nil))
(defun oa-release (e) (if (member-eq (car e) '(:ke2 :release-other)) t nil))
(defun oa-reopen (e)
  (or (eq (car e) :reopen-admin) (eq (car e) :reopen-auto)))
(defun oa-ticket (s e)
  (list (oa-subject s) (oa-key s) (oa-source e) (cadr e) (caddr e)))
(defun oa-result (ticket) (list :released ticket))
(defthm oa-unique-result
  (equal (equal (oa-result x) (oa-result y)) (equal x y)))
(defthm oa-same-ticket-same-binding
  (implies (equal (oa-ticket s e) (oa-ticket s2 e2))
           (and (equal (oa-subject s) (oa-subject s2))
                (equal (oa-key s) (oa-key s2))
                (equal (oa-source e) (oa-source e2))
                (equal (cadr e) (cadr e2))
                (equal (caddr e) (caddr e2))))
  :rule-classes nil)
