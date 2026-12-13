(in-package "ACL2")
(include-book "witness")

(r-freeze *r-fd* (r-fd))
(r-freeze *r-reg* (r-reg))

(defthm r-fd-symbolic
  (let ((tr (r-view "fido2" *r-fd*)))
    (and (r-check "fido2" *r-fd*) (fi-valid tr)
         (fp-valid :platform tr (r-calls :platform tr))
         (fp-valid :managed tr (r-calls :managed tr))
         (equal (len *r-fd*) 12) (equal (len tr) 3)
         (eq (caar tr) :close) (fi-created (cadr tr))
         (eq (h-get :op (cadar *r-fd*)) :install)))
  :rule-classes nil)

(defthm r-reg-symbolic
  (and (equal (len *r-reg*) 4)
       (eq (h-get :op (cadar *r-reg*)) :install)
       (r-check "opaque" *r-reg*) (null (r-view "opaque" *r-reg*)))
  :rule-classes nil)

(assert-event (and (r-concrete (hfd-init) *r-fd*)
                   (r-concrete (hr-start) *r-reg*)))
