; W3.2 slice only. GOALS 61b1cd6 V1. Current generation, one ctx,
; one server and one fixed registration per client. No registration path.
(in-package "ACL2")
(include-book "receiver")
(include-book "policy")
(include-book "origin")

; One pending continuation per client. Activation is an abstract ideal
; 1FA request with the authenticated contract checks already passed.
; Only the confirm transition consumes verified KE3. Other clients and
; services interleave freely. A release must have a matching reservation.
(defun sp-phase (c tr)
  (if (atom tr) nil
    (let* ((e (car tr)) (prior (sp-phase c (cdr tr))))
      (if (not (equal (cadr e) c)) prior
        (case (car e)
          (:request (list :requested (cadddr e) nil))
          (:account
           (case (caaddr e)
             (:evaluate-request (list :reserved (cadr prior) (caddr (caddr e))))
             (:release (list :released (cadr prior) (caddr prior)))
             (otherwise nil)))
          (:response (list :answered (cadr prior) (caddr prior)))
          (:confirm (list :confirmed (cadr prior) (caddr e)))
          (:establish nil)
          (otherwise prior))))))

(defun sp-unused-epk (epk tr)
  (if (atom tr) t
    (and (not (and (member-eq (caar tr) '(:request :response))
                   (equal (caddar tr) epk)))
         (sp-unused-epk epk (cdr tr)))))
(defun sp-unused-iv (sid iv tr)
  (if (atom tr) t
    (and (not (and (eq (caar tr) :send) (equal (caddar tr) sid)
                   (equal (nth 5 (car tr)) iv)))
         (sp-unused-iv sid iv (cdr tr)))))

(defun sp-account-step (a phase)
  (case (car a)
    (:evaluate-request (and (eq (car phase) :requested) (natp (caddr a))))
    (:release (and (eq (car phase) :reserved) (equal (caddr a) (caddr phase))))
    ((:fail :expire :cancel) (if phase t nil))
    ((:reopen-admin :reopen-auto) t)
    (otherwise nil)))

(defun sp-create-ok (e tr)
  (let* ((c (cadr e)) (sid (caddr e)) (s (sp-phase c tr)) (a (nth 5 e)))
    (and (sp-client c) (stringp sid) (not (equal sid ""))
         (not (sp-record sid tr))
         (eq (car s) :confirmed)
         (eq (car a) :success) (equal (caddr a) (caddr s))
         (eq (cadddr e) :sign) (natp (nth 4 e)) (< (len tr) (nth 4 e)))))

; Receipt is independently observable. A malformed receipt can be logged
; but cannot dispatch. Every accepted packet must be available to the
; network and pass the server's checks on that exact packet.
(defun sp-accept-ok (e tr)
  (let ((c (cadr e)) (sid (caddr e)) (d (cadddr e))
        (n (nth 4 e)) (iv (nth 5 e)) (pkt (nth 6 e)))
    (and (member-equal (list :received pkt) tr)
         (ds-check pkt (sp-frame tr))
         (sp-receive pkt c sid d n iv tr))))

(defun sp-step-p (e tr)
  (let* ((c (cadr e)) (id (caddr e)) (x (cadddr e)) (s (sp-phase c tr)))
    (and (sp-shape e)
         (case (car e)
           (:request (and (sp-client c) (not s)
                          (sp-unused-epk id tr) (sp-new c x tr)
                          (sp-dispatch :1fa :create-session t t nil)))
           (:account (and (sp-client c) (sp-account-step id s)))
           (:response (and (eq (car s) :released) (equal x (cadr s))
                           (sp-unused-epk id tr)))
           (:confirm (and (eq (car s) :answered) (equal (caddr s) id)
                          (equal x (cadr s)) (eq (nth 4 e) :ke3-ok)))
           (:establish (sp-create-ok e tr))
           (:send (and (sp-honest c) (sp-live c id tr)
                       (sp-unused-iv id (nth 5 e) tr)))
           (:received t)
           (:accept (sp-accept-ok e tr))
           ((:close :reveal-session) (if (sp-record c tr) t nil))
           ((:leak-factor :extract-device :sign-access) (sp-client c))
           (:server-control t)
           (otherwise nil)))))

(defun sp-trace-p (tr)
  (if (atom tr) (null tr)
    (and (sp-step-p (car tr) (cdr tr)) (sp-trace-p (cdr tr)))))

(defun sp-valid (tr p) (and (sp-trace-p tr) (sp-conform tr p)))
(defun sp-nk-valid (tr p) (and (sp-trace-p tr) (sp-nk-conform tr p)))

(defthm sp-step-shaped
  (implies (sp-step-p e tr) (sp-shape e))
  :hints (("Goal" :in-theory (disable sp-shape sp-phase sp-create-ok
                                       sp-account-step sp-new sp-live
                                       sp-dispatch sp-accept-ok))))
(in-theory (disable sp-step-p sp-shape sp-create-ok sp-accept-ok))
(defthm sp-trace-shaped
  (implies (sp-trace-p tr) (sp-shapes tr)))
(defthm sp-trace-prefix
  (implies (sp-trace-p tr) (sp-trace-p (cdr tr))))
(defthm sp-valid-prefix
  (implies (sp-valid tr p) (sp-valid (cdr tr) p)))
(defthm sp-create-evidence
  (implies (and (sp-step-p e tr) (eq (car e) :establish))
           (sp-create-ok e tr))
  :hints (("Goal" :in-theory (enable sp-step-p))))
(defthm sp-accept-evidence
  (implies (and (sp-step-p e tr) (eq (car e) :accept))
           (sp-accept-ok e tr))
  :hints (("Goal" :in-theory (enable sp-step-p))))

; G3s. The argument is the observation prefix itself. Reveal at either
; endpoint maps to one :reveal-session event. A factor leak alone is
; distinct from the explicit positive-match premise of the ideal service.
(defthm sp-g3s-slice
  (implies (and (sp-trace-p tr) (sp-honest (sp-owner sid tr))
                (not (member-equal (list :reveal-session sid) tr))
                (not (member-equal '(:server-control :ctx) tr))
                (not (sp-before sid tr)))
           (not (ds-derives (sp-key sid) (sp-frame tr))))
  :hints (("Goal" :use sp-nondisclosure
           :in-theory (disable sp-owner sp-before sp-trace-p sp-frame
                               ds-derives sp-shapes sp-key sp-data)))
  :rule-classes nil)
(defthm sp-g3s-private-data-slice
  (implies (and (sp-trace-p tr) (sp-honest (sp-owner sid tr))
                (not (member-equal (list :reveal-session sid) tr))
                (not (member-equal '(:server-control :ctx) tr))
                (not (sp-before sid tr)) (not (eq (car d) :public)))
           (not (ds-derives (sp-data sid d) (sp-frame tr))))
  :hints (("Goal" :use sp-nondisclosure
           :in-theory (disable sp-owner sp-before sp-trace-p sp-frame
                               ds-derives sp-shapes sp-key sp-data)))
  :rule-classes nil)
