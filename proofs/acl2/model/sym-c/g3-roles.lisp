; G3s roles, GOALS 706-714 and 733. A service operation comes from a
; sender step, not an arbitrary message presented to a receiver.
(in-package "ACL2")
(include-book "g3-observer")

(defun g3-wrap-ok (used root exported)
  (and (equal used (mi-cek root)) (not (equal used root))
       (not (equal used (list :export-key exported)))))

(defthm g3-send-wrap
  (implies (and (sp-step-p e tr) (eq (car e) :send))
           (let* ((sid (caddr e))
                  (packet (car (sp-view e (cons e tr)))))
             (and (sp-honest (cadr e))
                  (g3-wrap-ok (ds-key packet) (sp-key sid) exported))))
  :hints (("Goal" :use ((:instance mi-service-wrap
                          (c (cadr e)) (sid (caddr e)) (d (cadddr e))
                          (n (nth 4 e)) (iv (nth 5 e)))
                         (:instance mi-cek-separate (x (sp-key (caddr e)))
                                    (y exported)))
           :in-theory (e/d (sp-step-p sp-view)
                           (sp-live sp-unused-iv sp-lost sp-box dy-sp-box
                            sp-key mi-cek ds-key))))
  :rule-classes nil)

(defthm g3-reply-wrap
  (implies (and (ra-step fix cfg e tr) (eq (car e) :reply)
                (equal a (caddr e)) (eq (ra-field 2 a) :2fa))
           (let* ((p (ra-field 0 a))
                  (root (list :opaque (ra-field 1 p) (ra-field 2 p)
                              (ra-field 3 p) (ra-field 3 a))))
             (g3-wrap-ok (ds-key (cadddr e)) root exported)))
  :hints (("Goal" :use (ra-server-step
                         (:instance mi-reply-wrap (iv (ra-iv (cadddr e))))
                         (:instance mi-cek-separate
                           (x (list :opaque (ra-field 1 (ra-field 0 a))
                                       (ra-field 2 (ra-field 0 a))
                                       (ra-field 3 (ra-field 0 a)) (ra-field 3 a)))
                           (y exported)))
           :in-theory (e/d (ra-emission)
                           (ra-step ra-iv ra-at ra-match ra-profile ra-configured
                            ra-wire ra-field ds-key mi-cek))))
  :rule-classes nil)

(in-theory (disable sp-frame sp-views sp-shapes sp-cek sp-key sp-lost
                    g3-outputs g3-frame g3-extra mi-frame mi-rkey
                    derivable-p ds-check ra-input ra-field ra-digest))

(defthm g3-no-input
  (implies (and (g3-outputs xs) (consp (car x))) (not (member-equal x xs)))
  :hints (("Goal" :use g3-output-member
           :in-theory (e/d (g3-output mi-entry) (g3-output-member dy-old)))))

(defthm g3-private-input
  (implies (and (sp-shapes tr) (g3-outputs xs) (consp (car x))
                (not (member-equal '(:server-control :ctx) tr)))
           (not (derivable-p x (g3-frame xs tr))))
  :hints (("Goal" :use (g3-exact (:instance mi-service-private (events tr)))
           :in-theory (e/d (mi-private-form ds-op dy-old ds-check g3-frame sp-frame)
                           (mi-service-private))))
  :rule-classes nil)

(defthm g3-rkey
  (implies (and (sp-shapes tr) (g3-outputs xs))
           (not (derivable-p (mi-rkey a) (g3-frame xs tr))))
  :hints (("Goal" :use ((:instance g3-exact (x (mi-rkey a)))
                         (:instance g3-hidden-wrap (k (mi-rkey a))))
           :in-theory (e/d (mi-rkey ra-wrap-key mi-protected-key dy-old ds-op)
                           (ra-cak g3-hidden-wrap))))
  :rule-classes nil)

; Both 1FA and 2FA signed service responses. The private term here is
; the entire native response signing input, not every subcomponent.
(defthm g3-reply
  (implies (and (ra-valid fix cfg responses)
                (sp-shapes tr) (not (member-equal '(:server-control :ctx) tr))
                (g3-outputs effects))
           (let ((obs (g3-observer effects s prior device (mi-public tr responses) tr)))
             (and (not (derivable-p (mi-rkey a) obs))
                  (not (derivable-p (ra-input fix a) obs)))))
  :hints (("Goal" :use ((:instance mi-public-frame (xs tr) (tr responses))
                         (:instance g3-rkey
                           (xs (g3-extra effects s prior device (mi-public tr responses))))
                         (:instance g3-private-input (x (ra-input fix a))
                           (xs (g3-extra effects s prior device (mi-public tr responses)))))
           :in-theory (e/d (ra-input g3-observer) (mi-public ra-ssk ra-valid))))
  :rule-classes nil)

; Ordinary FIDO2 shares the joined service publication proof. FIDO2
; authenticated ephemeral agreement is a separate premise of fi-valid.
(defthm g3-fi-ordinary
  (implies (and (fi-valid tr) (ra-valid fix cfg responses)
                (not (sp-lost sid tr)) (g3-outputs effects))
           (let ((obs (g3-observer effects s prior device (mi-public tr responses) tr)))
             (and (not (derivable-p (sp-key sid) obs))
                  (not (derivable-p (sp-cek sid) obs))
                  (implies (not (eq (car d) :public))
                           (not (derivable-p (sp-data sid d) obs))))))
  :hints (("Goal" :use ((:instance mi-public-frame (xs tr) (tr responses))
                         (:instance g3-prefix
                           (xs (g3-extra effects s prior device (mi-public tr responses)))))
           :in-theory (e/d (g3-observer) (fi-valid ra-valid mi-public sp-data))))
  :rule-classes nil)
