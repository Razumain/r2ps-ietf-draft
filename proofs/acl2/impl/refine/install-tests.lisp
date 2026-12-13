; W7.4. Exercise the refinement with the W7.3 deterministic protected
; byte messages. Provider results retain the W7.3 local trust boundary.
(in-package "ACL2")
(include-book "install-transfer")
(include-book "../handlers/registration-tests")
(include-book "../handlers/development-inputs")

(defun r7-example (row g kind)
  (let* ((v (r7-view row g)) (q (car v)) (e (cadr v))
         (now (caddr v)) (s (cadddr v))
         (next (g7-step q e now s)) (notice (g7-change q e now s)))
    (and (r7-cut row g)
         (not (equal (h-get :slots (h-get :post row)) (h-get :slots (h-get :pre row))))
         (g7-authorized q e now s)
         (equal (nth 2 notice) kind)
         (equal (g7-write q s next) (r7-store-view row g))
         (equal (g7-observed-write notice) (r7-notice-view row g))
         (equal (r7-store-view row g) (r7-notice-view row g))
         (not (g7-work next)))))

; First enrollment. Echo the actual verified continuation. In a separate
; history with spent authorization there is no corresponding write.
(assert-event
 (let* ((first (r-step (hr-start) *hr-first* (hc-time 9) (hr-obs 9 *hr-first*)))
        (pre (h-get :post first)) (offer (hr-response 9 (h-get :reply first)))
        (wire (hr-wire 10 (wp-get "continuation" offer))) (obs (hr-obs 10 wire))
        (final (r-step pre wire (hc-time 10) obs))
        (refused (r-step (h-store :spent *hr-auth* t pre) wire (hc-time 10) obs)))
   (and (hr-offered pre offer)
        (r7-example final 0 :enrol)
        (hr-installed (h-get :post final))
        (eq (hr-response 10 (h-get :reply final)) :null)
        (not (r7-event refused))
        (equal (h-get :slots (h-get :post refused)) (h-get :slots pre))
        (eq (h-get :reply refused) :registration))))

(defun r7-round (n st client)
  (let* ((send (hc-send n client)) (wire (wp-at 1 send)) (now (hc-time n))
         (row (r-step st wire now (hd-observe n wire)))
         (next (hc-receive (wp-at 0 send) (h-get :reply row) now)))
    (list row next)))

; Update under the session produced by the first two login messages.
(assert-event
 (let* ((a (r7-round 5 (hd-init) nil))
        (b (r7-round 6 (h-get :post (car a)) (cadr a)))
        (c (r7-round 7 (h-get :post (car b)) (cadr b)))
        (d (r7-round 8 (h-get :post (car c)) (cadr c))))
   (and (r7-example (car d) 1 :update)
        (equal (h-get :confirmed (cadr d)) *hc-record*))))
