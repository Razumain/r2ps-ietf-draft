; W4.1 V1. Only completed, authenticated 1FA requests enter this
; interface. A request dispatch and its output share one commit here.
(in-package "ACL2")
(include-book "contracts")
(include-book "events")

; Ideal 1FA verification result, with authenticated inputs bound. The
; provider supplies the full CSK verification and protected-header check.
(defun fi-outer (c phase payload nonce)
  (list :checked-1fa :ctx c (fi-csk c) :create-session phase payload nonce))
(defun fi-outer-ok (proof c phase payload nonce tr)
  (and (sp-client c)
       (equal (sp-dispatch :1fa :create-session t
                            (equal proof (fi-outer c phase payload nonce)) nil)
              :create-handler)
       (sp-new c nonce (fi-cache tr))))

; The challenge request and its server-authenticated token response.
; Logical issue time and the fresh run name are this commit's index.
; Opaque fresh identifiers abstract random sampling and uniqueness.
(defun fi-issue-ok (e tr)
  (let ((c (cadr e)) (ch (caddr e)) (run (cadddr e))
        (iat (nth 4 e)) (token (nth 5 e)) (n (nth 6 e)))
    (and (true-listp e) (equal (len e) 8)
         (fi-outer-ok (nth 7 e) c :challenge :fido n tr)
         ch (not (fi-slot c tr))
         (equal (fi-state ch (fi-log tr)) :fresh)
         (equal run (len tr)) (equal iat (len tr))
         (fi-token-ok c ch iat token))))

(defun fi-matches (c ch run tr)
  (let ((issue (car (fi-slot c tr))))
    (and issue (equal (caddr issue) ch) (equal (cadddr issue) run)
         (equal (fi-state ch (fi-log tr)) :live))))

; An exclusive logical deadline. A stale record cannot be redeemed even
; if the cleanup commit has not yet been scheduled.
(defun fi-deadline (c tr)
  (+ 10 (nfix (nth 4 (car (fi-slot c tr))))))

(defun fi-bound (c ch run iat token a n proof tr)
  (let ((issue (car (fi-slot c tr))))
    (and (fi-matches c ch run tr)
         (< (len tr) (fi-deadline c tr))
         (equal iat (nth 4 issue))
         (equal token (nth 5 issue))
         (fi-token-ok c ch iat token)
         (fi-outer-ok proof c :finalize (list token a) n tr))))

(defun fi-finish-ok (e tr)
  (let* ((c (cadr e)) (sid (caddr e)) (data (nth 5 e))
         (ch (fi-ch e)) (run (fi-run e)) (a (nth 5 data)))
    (and (true-listp e) (equal (len e) 6)
         (true-listp data) (equal (len data) 9) (eq (car data) :fido)
         (fi-bound c ch run (nth 3 data) (nth 4 data) a
                   (nth 7 data) (nth 8 data) tr)
         (fi-verify c ch a)
         (if (fi-created e)
             (and (stringp sid) (not (equal sid ""))
                  (not (sp-record sid tr))
                  (eq (cadddr e) :sign) (natp (nth 4 e))
                  (< (len tr) (nth 4 e))
                  (fi-ka-ok c ch run sid (nth 6 data)))
           (and (eq (car e) :fi-decline) (not sid)
                (not (cadddr e)) (not (nth 4 e)) (not (nth 6 data)))))))

(defun fi-failure-ok (e tr)
  (let ((c (cadr e)) (ch (caddr e)) (run (cadddr e)) (a (nth 7 e)))
    (and (fi-bound c ch run (nth 4 (car (fi-slot c tr))) (nth 4 e) a
                   (nth 5 e) (nth 6 e) tr)
         (not (fi-verify c ch a)))))

; Unchanged spike OPAQUE logic sees no artificial success or cancellation.
; The actual receiver sees both kinds of session in the same sid namespace.
(defun fi-spike-step (e tr)
  (case (car e)
    (:request (and (sp-step-p e (fi-opaque tr))
                   (sp-new (cadr e) (cadddr e) (fi-cache tr))))
    ((:account :response :confirm) (sp-step-p e (fi-opaque tr)))
    (:establish (and (sp-step-p e (fi-opaque tr))
                     (not (sp-record (caddr e) tr))))
    (:accept (and (sp-step-p e tr)
                  (sp-new (cadr e) (nth 4 e) (fi-cache tr))))
    (otherwise (sp-step-p e tr))))

(defun fi-step (e tr)
  (cond ((fi-authenticated e) (fi-finish-ok e tr))
        ((eq (car e) :fi-issue) (fi-issue-ok e tr))
        ((eq (car e) :fi-fail) (fi-failure-ok e tr))
        ((eq (car e) :fi-cancel) (fi-matches (cadr e) (caddr e) (cadddr e) tr))
        ((eq (car e) :fi-expire)
         (and (fi-matches (cadr e) (caddr e) (cadddr e) tr)
              (<= (fi-deadline (cadr e) tr) (len tr))))
        (t (fi-spike-step e tr))))

(defun fi-valid (tr)
  (if (atom tr) (null tr)
    (and (fi-step (car tr) (cdr tr)) (fi-valid (cdr tr)))))
(defun fi-nk-valid (tr p)
  (and (fi-valid tr) (sp-nk-conform (fi-opaque tr) p)))

(in-theory (disable fi-outer-ok fi-issue-ok fi-bound fi-finish-ok
                    fi-failure-ok fi-matches fi-spike-step fi-slot
                    fi-state fi-log fi-deadline fi-cache fi-opaque))

(defthm fi-at-occurrence
  (implies (and (fi-valid tr) (sp-occurs occ tr))
           (and (fi-step (car occ) (cdr occ))
                (fi-valid (cdr occ)) (consp occ)
                (< (len (cdr occ)) (len tr))))
  :hints (("Goal" :induct (sp-occurs occ tr)
           :in-theory (e/d (sp-occurs) (fi-step))))
  :rule-classes nil)

(defthm fi-finalize-step
  (implies (and (fi-step e tr) (fi-authenticated e))
           (fi-finish-ok e tr))
  :hints (("Goal" :in-theory (disable fi-authenticated))))

(defthm fi-issue-step
  (implies (and (fi-step e tr) (eq (car e) :fi-issue))
           (fi-issue-ok e tr)))
(defthm fi-accept-step
  (implies (and (fi-step e tr) (eq (car e) :accept))
           (and (sp-accept-ok e tr)
                (sp-new (cadr e) (nth 4 e) (fi-cache tr))))
  :hints (("Goal" :in-theory (e/d (fi-spike-step) (sp-new))))
  :rule-classes nil)
(defthm fi-one-pending
  (implies (and (fi-step e tr) (eq (car e) :fi-issue))
           (and (not (fi-slot (cadr e) tr))
                (equal (fi-slot (cadr e) (cons e tr)) (cons e tr))))
  :hints (("Goal" :in-theory (enable fi-issue-ok fi-slot)))
  :rule-classes nil)
