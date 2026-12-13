;; Local obligations for the service and factor view of each byte step.
;; No trace validity, acceptance, origin or agreement theorem is a premise.
(in-package "ACL2")
(include-book "primitive")

(defun r-opaque-window (e tr)
  (let* ((c (cadr e)) (id (caddr e)) (x (cadddr e))
         (s (sp-phase c tr)) (a (nth 5 e)))
    (case (car e)
      (:request (and (sp-client c) (not s) (sp-unused-epk id tr) (r-fresh c x tr)))
      (:account (and (sp-client c) (sp-account-step id s)))
      (:response (and (eq (car s) :released) (equal x (cadr s))
                      (sp-unused-epk id tr)))
      (:confirm (and (eq (car s) :answered) (equal (caddr s) id)
                     (equal x (cadr s)) (eq (nth 4 e) :ke3-ok)))
      (:establish (and (sp-client c) (stringp id) (not (equal id ""))
                       (not (sp-record id tr)) (eq (car s) :confirmed)
                       (eq (car a) :success) (equal (caddr a) (caddr s))
                       (eq x :sign) (natp (nth 4 e)) (< (len tr) (nth 4 e))))
      (otherwise nil))))

(defun r-common-window (e tr)
  (let ((c (cadr e)) (id (caddr e)))
    (case (car e)
      (:send (and (sp-honest c) (r-eligible c id tr)
                  (r-iv-unique id (nth 5 e) tr)))
      (:received t)
      (:accept (r-receipt e tr))
      ((:close :reveal-session) (sp-record c tr))
      ((:leak-factor :extract-device :sign-access) (sp-client c))
      (:server-control t)
      (otherwise nil))))

(local (in-theory (disable sp-phase sp-record sp-client sp-honest sp-shape
                            sp-unused-epk sp-unused-iv sp-account-step sp-hits sp-current
                            sp-rid sp-accept-ok r-receipt)))

(defthm r-opaque-enabled
  (implies (and (sp-shape e) (or (r-common-window e tr) (r-opaque-window e tr)))
           (sp-step-p e tr))
  :hints (("Goal" :in-theory (enable sp-step-p sp-create-ok sp-new sp-live sp-dispatch
                                     sp-required sp-handler))))

;; FIDO2. The token, assertion and agreement constructors are the
;; provider-contract image. Verify their bindings at the selected issue.
(defun r-issue (e tr)
  (let ((c (cadr e)) (ch (caddr e)) (n (nth 6 e)))
    (and (true-listp e) (equal (len e) 8) (sp-client c)
         (equal (nth 7 e) (fi-outer c :challenge :fido n))
         (r-fresh c n (fi-cache tr)) ch (not (fi-slot c tr))
         (equal (fi-state ch (fi-log tr)) :fresh)
         (equal (cadddr e) (len tr)) (equal (nth 4 e) (len tr))
         (equal (nth 5 e) (fi-token c ch (len tr))))))

(defun r-ceremony (c ch i token a n proof tr)
  (let ((issue (car (fi-slot c tr))))
    (and issue (equal (caddr issue) ch) (equal (cadddr issue) i)
         (equal (fi-state ch (fi-log tr)) :live)
         (< (len tr) (fi-deadline c tr))
         (equal (nth 4 issue) i) (equal token (nth 5 issue))
         (equal token (fi-token c ch i))
         (sp-client c) (equal proof (fi-outer c :finalize (list token a) n))
         (r-fresh c n (fi-cache tr)))))

(defun r-fido-window (e tr)
  (let* ((c (cadr e)) (sid (caddr e)) (d (nth 5 e))
         (ch (cadr d)) (i (caddr d)) (a (nth 5 d)))
    (case (car e)
      (:fi-issue (r-issue e tr))
      ((:establish :fi-decline)
       (and (true-listp e) (equal (len e) 6)
            (true-listp d) (equal (len d) 9) (eq (car d) :fido)
            (equal (nth 3 d) i)
            (r-ceremony c ch i (nth 4 d) a (nth 7 d) (nth 8 d) tr)
            (fi-verify c ch a)
            (if (eq (car e) :establish)
                (and (stringp sid) (not (equal sid "")) (not (sp-record sid tr))
                     (eq (cadddr e) :sign) (natp (nth 4 e)) (< (len tr) (nth 4 e))
                     (equal (nth 6 d) (fi-ka c ch i sid)))
              (and (not sid) (not (cadddr e)) (not (nth 4 e)) (not (nth 6 d))))))
      (:fi-fail (and (r-ceremony c sid (cadddr e) (nth 4 e) (nth 7 e)
                                 (nth 5 e) (nth 6 e) tr)
                     (not (fi-verify c sid (nth 7 e)))))
      (:fi-cancel (fi-matches c sid (cadddr e) tr))
      (otherwise nil))))

(local (in-theory (disable fi-verify fi-outer fi-log fi-state fi-cache fi-slot
                            fi-token fi-ka fi-deadline)))
(defthm r-fido-enabled
  (implies (r-fido-window e tr) (fi-step e tr))
  :hints (("Goal" :in-theory
           (enable fi-step fi-issue-ok fi-bound fi-finish-ok fi-matches fi-created
                   fi-authenticated fi-ch fi-run fi-failure-ok fi-outer-ok sp-dispatch
                   sp-required sp-handler fi-token-ok fi-ka-ok sp-new))))

(defthm r-common-fido-enabled
  (implies (and (sp-shape e) (r-common-window e tr)
                (implies (eq (car e) :accept)
                         (r-fresh (cadr e) (nth 4 e) (fi-cache tr))))
           (fi-step e tr))
  :hints (("Goal" :use r-opaque-enabled
           :in-theory (e/d (fi-step fi-authenticated fi-created fi-spike-step sp-new)
                           (r-opaque-enabled r-opaque-window sp-step-p)))))
