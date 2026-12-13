; Origin uses C2 and a valid trace. Deduction alone cannot supply
; occurrence order, selected authority or a server emission.
(in-package "ACL2")
(include-book "mi-joined")
(defthm mi-reply-visible
  (implies (eq (car (ra-at j tr)) :reply)
           (member-equal (cadddr (ra-at j tr)) (mi-public xs tr)))
  :hints (("Goal" :induct (ra-at j tr)
           :in-theory (enable ra-at))))
(defthm mi-observed
  (implies (member-equal x f)
           (and (dy-derives x f) (derivable-p x f)))
  :hints (("Goal" :use ((:instance dy-iff (frame f))
                         (:instance dy-given (raw f)))
           :in-theory (disable dy-given)))
  :rule-classes nil)
(in-theory (disable ra-step ra-valid ra-c2 ra-safe ra-origin ra-peer-result
                    ra-local-result ra-at ra-iv ra-ssk ra-jws ra-field
                    ra-match ra-profile ra-configured mi-public mi-join
                    fi-valid fi-step fi-chain sp-record fi-created sp-box
                    dy-seal dy-sign dy-verify mi-rkey))
(defthm mi-reply-knowledge
  (implies (ra-peer-result cfg e tr)
           (let* ((a (cadddr e)) (j (ra-origin t (cadr e) tr))
                  (w (cadddr (ra-at j tr)))
                  (obs (mi-join (mi-public xs tr) xs)))
             (and (natp j) (< j (cadr e)) (< (cadr e) (len tr))
                  (equal w (ra-wire t a (ra-iv w)))
                  (derivable-p w obs) (dy-derives w obs))))
  :hints (("Goal" :use ((:instance mi-reply-visible (j (ra-origin t (cadr e) tr)))
                         (:instance mi-observed
                                    (x (cadddr (ra-at (ra-origin t (cadr e) tr) tr)))
                                    (f (mi-join (mi-public xs tr) xs))))
           :in-theory (e/d (ra-peer-result ra-emitted mi-join)
                           (mi-reply-visible ra-scope ra-class))))
  :rule-classes nil)
(defthm mi-g4b-origin
  (implies (and (ra-valid t cfg tr) (ra-step t cfg e tr)
                (equal (car e) :accept)
                (ra-c2 t tr) (ra-safe (car (cadddr e)) tr))
           (let* ((a (cadddr e)) (j (ra-origin t (cadr e) tr))
                  (w (cadddr (ra-at j tr)))
                  (obs (mi-join (mi-public xs tr) xs)))
             (and (ra-local-result t cfg e tr) (ra-peer-result cfg e tr)
                  (natp j) (< j (cadr e)) (< (cadr e) (len tr))
                  (equal w (dy-seal (mi-rkey a) (ra-iv w) (ra-field 6 a)
                                    (dy-sign (ra-ssk (ra-field 0 a)) (ra-input t a))))
                  (derivable-p w obs) (dy-derives w obs))))
  :hints (("Goal" :use (ra-g4b-origin mi-reply-knowledge
                         (:instance mi-response-operations (fix t) (a (cadddr e))
                                    (iv (ra-iv (cadddr (ra-at (ra-origin t (cadr e) tr) tr))))))))
  :rule-classes nil)
(defthm mi-check-extension
  (implies (ds-check x f) (ds-check x (append extra f)))
  :hints (("Goal" :induct (ds-check x f)
           :in-theory (enable ds-check)))
  :rule-classes nil)
(defthm mi-service-extension
  (implies (and (mi-frame f) (fi-valid xs) (dy-old x)
                (derivable-p x (sp-frame xs)))
           (derivable-p x (mi-join f xs)))
  :hints (("Goal" :use ((:instance mi-fi-exact (tr xs))
                         (:instance mi-check-extension (f (sp-frame xs)) (extra f))
                         (:instance mi-join-exact (tr xs)))
           :in-theory (enable mi-join)))
  :rule-classes nil)
(defthm mi-g1b-origin
  (implies (and (fi-valid xs) (fi-step e xs) (eq (car e) :accept)
                (fi-created (car (sp-record (caddr e) xs)))
                (ra-valid fix cfg tr))
           (let ((obs (mi-join (mi-public xs tr) xs)))
             (and (fi-chain (cadr e) (caddr e) xs)
                  (derivable-p (nth 6 e) obs) (dy-derives (nth 6 e) obs))))
  :hints (("Goal" :use (mi-public-frame
                         (:instance mi-fi-origin (tr xs))
                         (:instance mi-fi-checked-old (pkt (nth 6 e)) (c (cadr e))
                                    (sid (caddr e)) (d (cadddr e)) (n (nth 4 e))
                                    (iv (nth 5 e)))
                         (:instance mi-service-extension (f (mi-public xs tr))
                                    (x (nth 6 e)))
                         (:instance dy-iff (frame (mi-join (mi-public xs tr) xs))
                                    (x (nth 6 e))))
           :in-theory (disable mi-fi-checked-old sp-verify)))
  :rule-classes nil)
(defthm mi-integrated-preserves
  (implies (and (fi-valid xs) (ra-valid fix cfg tr) (not (sp-lost sid xs)))
           (let ((obs (mi-join (mi-public xs tr) xs)))
             (and (not (derivable-p (sp-key sid) obs))
                  (implies (not (eq (car d) :public))
                           (not (derivable-p (sp-data sid d) obs)))
                  (not (derivable-p (dy-opaque kind obj) obs)))))
  :hints (("Goal" :use (mi-public-frame
                         (:instance mi-join-preserves (f (mi-public xs tr)) (tr xs)))))
  :rule-classes nil)
