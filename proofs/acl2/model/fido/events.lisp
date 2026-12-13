; W4.1, V1 only, GOALS b7ae03c. Newest commit first, newest event
; at the head. One context, current registration and generation per client.
; :fi-issue c challenge run iat token nonce 1fa-evidence
; :establish c sid :sign deadline (:fido ch run iat token assertion KA nonce 1fa)
; :fi-decline c nil nil nil (:fido ch run iat token assertion nil nonce 1fa)
; :fi-fail c ch run token nonce 1fa assertion
; :fi-cancel / :fi-expire c ch run
; The final authentication and its admission decision linearize together.
(in-package "ACL2")
(include-book "store")
(include-book "../../spike/server")

(defun fi-created (e)
  (and (eq (car e) :establish) (eq (car (nth 5 e)) :fido)))
(defun fi-authenticated (e)
  (or (fi-created e) (eq (car e) :fi-decline)))
(defun fi-ch (e) (cadr (nth 5 e)))
(defun fi-run (e) (caddr (nth 5 e)))
(defun fi-factor (e)
  (and (fi-authenticated e)
       (list :factor-completed :ctx (cadr e) :fido (fi-run e) (fi-ch e))))
(defun fi-op (e)
  (cond ((fi-authenticated e) (list :accept (fi-ch e) t))
        ((eq (car e) :fi-issue) (list :issue (caddr e) t))
        ((eq (car e) :fi-fail) (list :fail-bound (caddr e) t))
        ((eq (car e) :fi-cancel) (list :cancel (caddr e) t))
        ((eq (car e) :fi-expire) (list :expire (caddr e) t))
        (t nil)))
(defun fi-log (tr)
  (if (atom tr) nil (cons (fi-op (car tr)) (fi-log (cdr tr)))))

; Occupancy is independent of the per-challenge state in pkg10.
; Return an occurrence (a trace suffix), not just its payload.
(defun fi-slot (c tr)
  (if (atom tr) nil
    (let ((e (car tr)))
      (if (and (equal c (cadr e)) (fi-op e))
          (if (eq (car e) :fi-issue) tr nil)
        (fi-slot c (cdr tr))))))

(defthm fi-slot-source
  (implies (fi-slot c tr)
           (let ((s (fi-slot c tr)))
             (and (sp-occurs s tr) (equal (caar s) :fi-issue)
                  (equal (cadar s) c))))
  :hints (("Goal" :induct (fi-slot c tr)
           :expand ((:free (x) (sp-occurs x tr)))
           :in-theory (e/d (sp-occurs) (fi-op))))
  :rule-classes nil)

(defthm fi-slot-unrelated
  (implies (not (equal c (cadr e)))
           (equal (fi-slot c (cons e tr)) (fi-slot c tr))))

(defthm fi-slot-cleared
  (implies (and (fi-op e) (not (eq (car e) :fi-issue)))
           (not (fi-slot (cadr e) (cons e tr))))
  :hints (("Goal" :in-theory (disable fi-op))))

; Keep OPAQUE continuation and policy projections separate. A FIDO2
; creation is still a real :establish for sp-record and the 2FA receiver.
(defun fi-opaque (tr)
  (if (atom tr) nil
    (cons (if (fi-created (car tr)) '(:fi-stutter) (car tr))
          (fi-opaque (cdr tr)))))
(defthm fi-opaque-clock
  (equal (len (fi-opaque tr)) (len tr)))
(defthm fi-opaque-isolation
  (implies (fi-created e)
           (equal (sp-phase c (fi-opaque (cons e tr)))
                  (sp-phase c (fi-opaque tr))))
  :hints (("Goal" :in-theory (e/d (sp-phase) (fi-created)))))

; A2 and logical time are shared. Map only the additional 1FA insertions
; to the spike's cache representation, leaving other events untouched.
(defun fi-cache-event (e)
  (cond ((fi-authenticated e) (list :request (cadr e) nil (nth 7 (nth 5 e))))
        ((eq (car e) :fi-issue) (list :request (cadr e) nil (nth 6 e)))
        ((eq (car e) :fi-fail) (list :request (cadr e) nil (nth 5 e)))
        (t e)))
(defun fi-cache (tr)
  (if (atom tr) nil (cons (fi-cache-event (car tr)) (fi-cache (cdr tr)))))
(defthm fi-cache-clock
  (equal (len (fi-cache tr)) (len tr)))
