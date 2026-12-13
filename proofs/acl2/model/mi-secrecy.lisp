; Server secrecy for sealed replies. Restrict to a passive history.
; These symbols remain sorted independently from V1 role labels.
(in-package "ACL2")
(include-book "mi-origin")

(defun mi-private-form (x)
  (or (consp (car x)) (member-eq (car x) '(:ssk :dir :ecdh-es :opaque))))
(defthm mi-service-private
  (implies (and (mi-private-form x)
                (not (member-equal '(:server-control :ctx) tr))
                (sp-shapes events) (subsetp-equal events tr))
           (not (member-equal x (sp-views events tr))))
  :hints (("Goal" :induct (sp-views events tr)
           :in-theory (e/d (dy-sign dy-seal sp-box sp-view sp-views sp-data sp-key sp-shape sp-shapes)
                           (sp-lost)))))
(defthm mi-join-private
  (implies (and (mi-frame f) (sp-shapes tr) (mi-private-form x)
                (not (member-equal '(:server-control :ctx) tr)))
           (not (derivable-p x (mi-join f tr))))
  :hints (("Goal" :use (mi-join-exact (:instance mi-service-private (events tr)))
           :in-theory (e/d (ds-check ds-op dy-old mi-join sp-frame)
                           (mi-service-private))))
  :rule-classes nil)
(defthm mi-join-wrapping-key
  (implies (and (mi-frame f) (sp-shapes tr))
           (not (derivable-p (mi-rkey a) (mi-join f tr))))
  :hints (("Goal" :use ((:instance mi-join-exact (x (mi-rkey a)))
                         (:instance mi-extra-hidden (x (mi-rkey a))))
           :in-theory (e/d (mi-rkey ra-wrap-key dy-old ds-op)
                           (ra-cak mi-extra-hidden))))
  :rule-classes nil)
(defthm mi-response-secrecy
  (implies (and (fi-valid xs) (ra-valid fix cfg tr)
                (not (member-equal '(:server-control :ctx) xs))
                (ra-safe (ra-field 0 a) tr))
           (let ((obs (mi-join (mi-public xs tr) xs)))
             (and (not (derivable-p (ra-ssk (ra-field 0 a)) obs))
                  (not (derivable-p (ra-input fix a) obs))
                  (not (derivable-p (mi-rkey a) obs)))))
  :hints (("Goal" :use (mi-public-frame
                         (:instance mi-join-private (x (ra-ssk (ra-field 0 a)))
                                    (f (mi-public xs tr)) (tr xs))
                         (:instance mi-join-private (x (ra-input fix a))
                                    (f (mi-public xs tr)) (tr xs))
                         (:instance mi-join-wrapping-key
                                    (f (mi-public xs tr)) (tr xs)))
           :in-theory (e/d (ra-ssk ra-input mi-rkey ra-wrap-key)
                           (ra-digest ra-field ra-cak))))
  :rule-classes nil)
