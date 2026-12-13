; W4.1. Recover verified evidence from the transition and prior trace.
(in-package "ACL2")
(include-book "transition")

(in-theory (disable fi-step fi-created fi-authenticated fi-ch fi-run
                    fi-valid sp-occurs fi-field fi-credential fi-credential-id
                    fi-signature fi-csk fi-origin fi-rp-hash))

(defun fi-checked (c ch a)
  (and (equal (fi-field 1 a) (fi-credential-id c))
       (equal (fi-field 2 a) ch)
       (equal (fi-field 3 a) (fi-origin))
       (equal (fi-field 4 a) (fi-rp-hash))
       (equal (fi-field 5 a) :webauthn.get)
       (equal (fi-field 6 a) t) (equal (fi-field 7 a) t)
       (equal (fi-field 8 a)
              (fi-signature (fi-credential c) ch (fi-origin)
                            (fi-rp-hash) :webauthn.get t t))
       (not (equal (fi-credential c) (fi-csk c)))
       (fi-support c ch (fi-auth a))))

(defthm fi-verified-checks
  (implies (fi-verify c ch a) (fi-checked c ch a))
  :hints (("Goal" :use fi-verify-fields)))

(defthm fi-issue-origin
  (implies (and (fi-valid tr) (fi-slot c tr))
           (let ((s (fi-slot c tr)))
             (and (sp-occurs s tr) (equal (caar s) :fi-issue)
                  (equal (cadar s) c)
                  (fi-issue-ok (car s) (cdr s))
                  (< (len (cdr s)) (len tr)))))
  :hints (("Goal" :use (fi-slot-source
                         (:instance fi-at-occurrence (occ (fi-slot c tr)))
                         (:instance fi-issue-step (e (car (fi-slot c tr)))
                                    (tr (cdr (fi-slot c tr)))))))
  :rule-classes nil)

; The successful response must complete the original open run, with
; the same challenge, token, issue time and binding at the server.
(defun fi-ceremony (e tr)
  (let* ((c (cadr e)) (s (fi-slot c tr)) (data (nth 5 e))
         (ch (fi-ch e)) (run (fi-run e)) (a (nth 5 data))
         (token (nth 4 data)) (iat (nth 3 data)))
    (and (sp-occurs s tr) (eq (caar s) :fi-issue)
         (equal (cadar s) c) (equal (caddar s) ch)
         (equal (cadddr (car s)) run)
         (equal (nth 4 (car s)) iat) (equal (nth 5 (car s)) token)
         (fi-issue-ok (car s) (cdr s)) (< (len (cdr s)) (len tr))
         (fi-token-ok c ch iat token) (< (len tr) (fi-deadline c tr))
         (fi-verify c ch a)
         (fi-checked c ch a) (equal (fi-state ch (fi-log tr)) :live)
         (equal (fi-factor e) (list :factor-completed :ctx c :fido run ch)))))

(defthm fi-verified-completion
  (implies (and (fi-valid tr) (fi-step e tr) (fi-authenticated e))
           (fi-ceremony e tr))
  :hints (("Goal" :use ((:instance fi-issue-origin (c (cadr e))) fi-finalize-step)
           :in-theory (e/d (fi-finish-ok fi-bound fi-matches)
                           (fi-finalize-step fi-checked))))
  :rule-classes nil)

(defthm fi-agreement-bound
  (implies (and (fi-step e tr) (fi-created e))
           (and (eq (car e) :establish)
                (not (sp-record (caddr e) tr))
                (equal (cadddr e) :sign)
                (< (len tr) (nth 4 e))
                (fi-ka-ok (cadr e) (fi-ch e) (fi-run e) (caddr e) (nth 6 (nth 5 e)))))
  :hints (("Goal" :use fi-finalize-step
           :in-theory (e/d (fi-finish-ok fi-authenticated fi-created)
                           (fi-finalize-step sp-record))))
  :rule-classes nil)
