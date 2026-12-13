; W7.4. Project the W7.3 FIDO2 registration and update examples. All
; WebAuthn observations still come from the deterministic provider.
(in-package "ACL2")
(include-book "install-tests")
(include-book "../handlers/fido-development")

(defun r7-fido-round (n st client)
  (let* ((send (hfc-send n client)) (wire (wp-at 1 send)) (now (hc-time n))
         (obs (h-observe *ci-client* (if (hfc-direct n) :2fa :1fa)
                         (and (hfc-direct n) (h-get :sid client))
                         (hc-iv (+ 20 (nfix n)))
                         (and (not (hfc-direct n)) (+ 200 (nfix n)))
                         (hfd-provider n wire)))
         (row (r-step st wire now obs))
         (next (hfc-receive (wp-at 0 send) (h-get :reply row) now)))
    (list row next)))

(assert-event
 (let* ((a (r7-fido-round 31 (hfd-init) nil))
        (b (r7-fido-round 32 (h-get :post (car a)) (cadr a)))
        (c (r7-fido-round 33 (h-get :post (car b)) (cadr b)))
        (d (r7-fido-round 34 (h-get :post (car c)) (cadr c)))
        (e (r7-fido-round 37 (h-get :post (car d)) (cadr d)))
        (f (r7-fido-round 38 (h-get :post (car e)) (cadr e))))
   (and (r7-example (car b) 0 :enrol)
        (hfd-installed (list (h-get :post (car b)) (cadr b)))
        (r7-example (car f) 1 :update)
        (hfd-updated (list (h-get :post (car f)) (cadr f))))))
