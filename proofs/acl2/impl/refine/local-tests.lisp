(in-package "ACL2")
(include-book "local-transfer")
(include-book "hd")
(include-book "sign-fixture")

(defun rx-dispatch-cut (xs)
  (if (atom xs) nil
    (if (and (eq (caar xs) :rx) (r9-changed (cadar xs))) xs
      (rx-dispatch-cut (cdr xs)))))

(defconst *rx-h* (rx-dispatch-cut *r-hd*))
(defconst *rx-f* (rx-dispatch-cut *rs-signed*))

(defun rx-trial (initial clock cut)
  (let ((row (cadar cut)) (xs (cdr cut)))
    (and (consp cut) (eq (caar cut) :rx)
         (rx-good initial row xs :c1 clock)
         (rh-completed (rx-completion row xs))
         (rx-l1-result row xs :managed) (rx-l1-result row xs :platform))))

(assert-event (rx-trial (hd-init) *r-clock* *rx-h*))
(assert-event (rx-trial (hfd-init) *rs-clock* *rx-f*))

(defthm rx-byte-examples
  (and (rx-l1-result (cadar *rx-h*) (cdr *rx-h*) :platform)
       (rx-l1-result (cadar *rx-f*) (cdr *rx-f*) :platform)
       (rx-l1-result (cadar *rx-f*) (cdr *rx-f*) :managed)
       (equal (rx-mech (cadar *rx-h*)) "opaque")
       (equal (rx-mech (cadar *rx-f*)) "fido2"))
  :rule-classes nil)
