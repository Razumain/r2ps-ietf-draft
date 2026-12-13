; B3, GOALS L560, 588, 597. Symbolic final messages in the W1.7
; fixed-time driver. A delivered command is a local input to G7, not a
; transport byte image. The receive row precedes the server decision.
(in-package "ACL2")
(include-book "render")
(include-book "../w17/recover")

; Project the input independently of acceptance. Only a client finish
; is carried by this adapter. In particular a local administrative
; decision has no corresponding network receipt here.
(defun ec12-receive (cmd at)
  (and (eq (car cmd) :open)
       (tx-note at "RequestReceived" "server" '("server0" "route0" nil) nil)))

; Use the complete transition on the submitted input. A refused command
; alone does not establish a frame: check the resulting state separately.
(defun ec12-stutter (q cmd now before)
  (let ((post (g7-step q cmd now before)))
    (and (equal post before)
         (equal (g7-budget (g7-work post)) (g7-budget (g7-work before)))
         (not (g7-output q cmd now before))
         (not (g7-change q cmd now before)))))
(defun ec12-decision (q cmd now before)
  (list (g7-step q cmd now before) (g7-request-ok q cmd now before)))
(defun ec12-deliver (q cmd now before at rx)
  (let ((receipt (ec12-receive cmd at)) (decision (ec12-decision q cmd now before)))
    (and receipt
         (cons receipt
               (and (not (cadr decision))
                    (let ((reason (cond ((g7-opaque q) "closed")
                                        ((g7-at :challenge (g7-work (car decision))) "refused")
                                        (t "expired"))))
                      (list (tx-event "Rejected" "server" "c0" (list rx "factor" reason)
                                      nil "rejected" reason (+ 1 at) nil))))))))
(defthm ec12-delivered-input
  (equal (car (ec12-deliver q cmd now before at rx)) (ec12-receive cmd at))
  :hints (("Goal" :in-theory (disable g7-request-ok g7-step g7-at g7-work ec12-receive))))
(defthm ec12-refusal-only
  (iff (cadr (ec12-deliver q cmd now before at rx))
       (and (ec12-receive cmd at) (not (g7-request-ok q cmd now before))))
  :hints (("Goal" :in-theory (disable g7-request-ok g7-step g7-at g7-work ec12-receive)))
  :rule-classes nil)
(defthm ec12-deliver-private
  (not (tx-frame (ec12-deliver q cmd now before at rx)))
  :hints (("Goal" :in-theory (e/d (tx-note) (g7-request-ok g7-step g7-at g7-work)))))

; Reuse the same logical assertion and run as the timely positive path.
; The assertion can be produced before the deadline. Deliver its finish
; only after the actual close in fw-expire. The deadline is exclusive.
(defun ec12-expiry-path (profile)
  (let* ((id (list profile :expired)) (q (fw-q id)) (r '(1 :ordinary 140))
         (issued (fw-issue q r (fw-initial q)))
         (mid (cadr issued)) (close (list :close q 1 r))
         (post (g7-step q close 110 mid))
         (cmd (cadr (fw-service-open q))))
    (list q cmd post mid)))
(defun ec12-expiry (profile)
  (let* ((path (ec12-expiry-path profile)))
    (ec12-deliver (car path) (cadr path) 111 (caddr path) 3 3)))
; Prefix correspondence and frame checks are separate from row emission.
(defun ec12-expiry-check (profile)
  (let* ((id (list profile :expired)) (path (ec12-expiry-path profile))
         (q (car path)) (cmd (cadr path)) (post (caddr path)) (mid (cadddr path)))
    (and (fw-expire id) (fw-open-ok id)
         (g7-request-ok q cmd 100 mid)
         (g7-current q cmd post)
         (not (g7-at :challenge (g7-work post)))
         (not (g7-at :pending (g7-work post)))
         (not (g7-at :session (g7-work post)))
         (ec12-stutter q cmd 111 post))))
(defthm ec12-expiry-state-preserved
  (and (ec12-expiry-check :platform) (ec12-expiry-check :managed))
  :rule-classes nil)
(defthm ec12-two-expiry-decisions
  (let ((rows (list (tx-note 3 "RequestReceived" "server" '("server0" "route0" nil) nil)
                    (tx-event "Rejected" "server" "c0" '(3 "factor" "expired")
                              nil "rejected" "expired" 4 nil))))
    (and (equal (ec12-expiry :platform) rows)
         (equal (ec12-expiry :managed) rows)))
  :rule-classes nil)
