; W3.2 slice only. GOALS 61b1cd6, A2, A5, A7a, G1b and G2.
(in-package "ACL2")
(include-book "mode")
(include-book "observations")

; Logical seconds count commits. N = (iat nonce). W=100 and S=2 are
; finite parameters of the example configuration. Retention covers the
; inclusive window and need not extend beyond it.
(defun sp-current (n now)
  (and (true-listp n) (equal (len n) 2) (natp (car n)) (cadr n)
       (<= (car n) (+ 2 now)) (<= now (+ 100 (car n)))))
(defun sp-rid (c n) (list :ctx c (cadr n)))
(defun sp-insertion (e)
  (case (car e)
    (:request (cadddr e))
    (:accept (nth 4 e))
    (otherwise nil)))
(defun sp-hits (rid now xs)
  (if (atom xs) 0
    (let* ((e (car xs)) (n (sp-insertion e)))
      (+ (if (and (sp-current n now) (equal (sp-rid (cadr e) n) rid)) 1 0)
         (sp-hits rid now (cdr xs))))))
(defun sp-new (c n tr)
  (and (sp-current n (len tr))
       (equal (sp-hits (sp-rid c n) (len tr) tr) 0)))

; The occurrence returned here is a lookup result, not a premise that
; creation was valid. Trace induction will recover the creation evidence.
(defun sp-record (sid tr)
  (if (atom tr) nil
    (if (and (eq (caar tr) :establish) (equal (caddar tr) sid))
        tr (sp-record sid (cdr tr)))))
(defun sp-live (c sid tr)
  (let ((rec (car (sp-record sid tr))))
    (and rec (equal (cadr rec) c) (equal (cadddr rec) :sign)
         (< (len tr) (nth 4 rec))
         (not (member-equal (list :close sid) tr)))))

; Match typed input to the receipt. Pattern matching on the full free
; term enforces the session key, IV and header, verified client CSK and
; signed hash of that same header. This is the fixed receiver.
(defun sp-verify (packet c sid d n iv)
  (equal packet (sp-box c sid d n iv)))
(defun sp-receive (packet c sid d n iv tr)
  (and (sp-new c n tr)
       (eq (sp-dispatch :2fa :sign t (sp-verify packet c sid d n iv)
                        (sp-live c sid tr))
           :sign-handler)))

; A dispatch commits its A2 insertion first, then the service acceptance
; as a single atomic operation. Exactly one entry is active at this time.
(defthm sp-one-insertion
  (implies (and (eq (car e) :accept)
                (sp-new (cadr e) (nth 4 e) tr))
           (equal (sp-hits (sp-rid (cadr e) (nth 4 e)) (len tr) (cons e tr)) 1))
  :hints (("Goal" :in-theory (disable sp-current sp-rid)))
  :rule-classes nil)

; Equal signed timestamp and rid cannot pass twice during the window.
(defun sp-earlier (c n xs)
  (and (consp xs)
       (or (and (eq (caar xs) :accept)
                (equal (cadar xs) c)
                (equal (nth 4 (car xs)) n))
           (sp-earlier c n (cdr xs)))))
(defthm sp-earlier-hit
  (implies (and (sp-earlier c n xs) (sp-current n now))
           (< 0 (sp-hits (sp-rid c n) now xs)))
  :hints (("Goal" :induct (sp-earlier c n xs)
           :in-theory (disable sp-current sp-rid)))
  :rule-classes nil)
(defthm sp-fresh-input
  (implies (sp-new c n tr) (not (sp-earlier c n tr)))
  :hints (("Goal" :use ((:instance sp-earlier-hit (xs tr) (now (len tr))))
           :in-theory (disable sp-current sp-earlier sp-rid sp-hits)))
  :rule-classes nil)
