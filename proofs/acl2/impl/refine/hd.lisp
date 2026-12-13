(in-package "ACL2")
(include-book "witness")

(r-freeze *r-hd* (r-hd))

(defthm r-hd-symbolic
  (let ((tr (r-view "opaque" *r-hd*)))
    (and (r-check "opaque" *r-hd*) (sp-trace-p tr)
         (equal (len *r-hd*) 19) (equal (len tr) 17)
         (equal (len (sp-map tr)) 1)
         (eq (h-get :op (cadar *r-hd*)) :early)
         (eq (h-get :op (cadadr *r-hd*)) :install)))
  :rule-classes nil)

(assert-event (r-concrete (hd-init) *r-hd*))
