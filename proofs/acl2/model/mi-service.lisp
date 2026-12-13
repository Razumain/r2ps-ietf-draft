; Integration of the FIDO2 service prefix with the W4.7 decision.
(in-package "ACL2")
(include-book "dy-spike")
(include-book "fido/server")

(defthm mi-fi-shape
  (implies (fi-step e tr) (sp-shape e))
  :hints (("Goal" :use (sp-step-shaped (:instance sp-step-shaped (tr (fi-opaque tr))))
           :in-theory (e/d (fi-step fi-authenticated fi-created fi-spike-step sp-shape)
                           (sp-step-p sp-step-shaped sp-new)))))
(defthm mi-fi-shapes
  (implies (fi-valid tr) (sp-shapes tr))
  :hints (("Goal" :induct (fi-valid tr)
           :in-theory (e/d (fi-valid sp-shapes) (fi-step sp-shape)))))

(in-theory (disable sp-frame ds-check ds-derives dy-derives derivable-p
                    fi-valid fi-step sp-shapes sp-lost sp-key sp-data dy-old
                    sp-record fi-created fi-chain sp-verify sp-box))
(defthm mi-fi-exact
  (implies (and (fi-valid tr) (dy-old x))
           (and (iff (derivable-p x (sp-frame tr)) (ds-derives x (sp-frame tr)))
                (iff (derivable-p x (sp-frame tr)) (ds-check x (sp-frame tr)))))
  :hints (("Goal" :use (sp-decision dy-sp-exact)))
  :rule-classes nil)
(defthm mi-fi-preserves
  (implies (and (fi-valid tr) (not (sp-lost sid tr)))
           (and (not (derivable-p (sp-key sid) (sp-frame tr)))
                (implies (not (eq (car d) :public))
                         (not (derivable-p (sp-data sid d) (sp-frame tr))))))
  :hints (("Goal" :use dy-sp-preserves))
  :rule-classes nil)
(defthm mi-fi-checked-old
  (implies (sp-verify pkt c sid d n iv) (dy-old pkt))
  :hints (("Goal" :in-theory (enable sp-verify sp-box sp-key dy-old ds-op))))

(defthm mi-fi-origin
  (implies (and (fi-valid tr) (fi-step e tr) (eq (car e) :accept)
                (fi-created (car (sp-record (caddr e) tr))))
           (let ((c (cadr e)) (sid (caddr e)) (pkt (nth 6 e)))
             (and (fi-chain c sid tr)
                  (member-equal (list :received pkt) tr)
                  (sp-verify pkt c sid (cadddr e) (nth 4 e) (nth 5 e))
                  (derivable-p pkt (sp-frame tr))
                  (dy-derives pkt (sp-frame tr)))))
  :hints (("Goal" :use (fi-g1b-fido2
                         (:instance mi-fi-checked-old (pkt (nth 6 e)) (c (cadr e))
                                    (sid (caddr e)) (d (cadddr e)) (n (nth 4 e))
                                    (iv (nth 5 e)))
                         (:instance mi-fi-exact (x (nth 6 e)))
                         (:instance dy-iff (x (nth 6 e)) (frame (sp-frame tr))))
           :in-theory (disable mi-fi-checked-old sp-hits sp-current sp-earlier)))
  :rule-classes nil)
