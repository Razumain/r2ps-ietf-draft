;; Alternate continuations of the actual login and update bytes.
(in-package "ACL2")
(include-book "boundary")
(include-book "coverage")
(include-book "hd")
(include-book "fd")

(defun rb-tail (n xs)
  (if (atom xs) nil
    (if (and (eq (caar xs) :rx) (not (eq (h-get :op (cadar xs)) :early))
             (equal (h-get :nonce (h-get :req (cadar xs))) (hc-nonce n)))
        xs
      (rb-tail n (cdr xs)))))

(defun rb-branch (n kind)
  (let* ((cut (rb-tail n *r-hd*)) (row (cadar cut)) (st (h-get :pre row))
         (wire (h-get :wire row)) (obs (h-get :obs row))
         (p (h-get :provider obs))
         (changed (case kind
                    (:fail (h-put :provider (h-put :valid nil p) obs))
                    (:decline (h-put :admit nil obs))
                    (:deny (h-put :allow nil obs))
                    (:timeout (h-put :provider (h-put :now 87 p) obs))
                    (:lost (h-put :iv nil obs))
                    (otherwise obs)))
         (now (if (eq kind :timeout) 87 (h-get :now row))))
    (cons (list :rx (r-step st wire now changed)) (cdr cut))))

(defun rb-check (xs op)
  (and (eq (h-get :op (cadar xs)) op)
       (r-concrete (hd-init) xs)
       (r-check "opaque" xs) (sp-trace-p (r-view "opaque" xs))
       (rc-paid (rc-events xs))))

(assert-event
 (and (rb-check (rb-branch 1 :deny) :deny)
      (rb-check (rb-branch 2 :deny) :deny)
      (rb-check (rb-branch 2 :fail) :finish)
      (rb-check (rb-branch 2 :decline) :finish)
      (rb-check (rb-branch 2 :timeout) :deny)))

(assert-event
 (let ((lost (rb-branch 8 :lost)))
   (and (rb-check lost :install)
        (eq (h-get :reply (cadar lost)) :transmit)
        (equal (h-get :post (cadar lost)) (h-get :post (cadar (rb-tail 8 *r-hd*)))))))

(assert-event
 (and (equal (len (rc-events *r-hd*)) 2)
      (rc-paid (rc-events *r-hd*))
      (not (rc-events *r-fd*)) (not (rc-events *r-reg*))))

;; Occurrence controls do not retroactively revoke a past agreement.
(defthm rb-exposures
  (let ((tr (r-view "opaque" (list* '(:reveal-session "sid-sign")
                                     (list :extract-device *ci-client*) *r-hd*))))
    (and (sp-trace-p tr)
         (not (sp-protected :c1 tr))
         (sp-lost "sid-sign" tr)
         (not (sp-live :c1 "sid-sign" tr))
         (equal (len (sp-map tr)) 1)))
  :rule-classes nil)
