; Check the original producer at its position, independently of any
; later exposure. No conclusion is inferred from receipt of ciphertext.
(in-package "ACL2")
(include-book "projection-prefix")

(local (in-theory (disable sp-step-p sp-trace-p fi-step fi-valid ra-valid
                           ra-step p4g-lane p4g-cut p4g-schedule sp-view
                           mi-fi-view p4g-raw g3-wrap-ok sp-honest sp-key
                           ds-key ra-wire ra-iv ra-field ra-input mi-cek
                           ra-profile ra-at ra-configured ra-match)))
(defthm p4g-earlier
  (implies (p4g-checked fix cfg xs)
           (p4g-checked fix cfg (nthcdr n xs)))
  :hints (("Goal" :induct (nthcdr n xs) :in-theory (disable p4g-checked))))
(local
 (defthm p4g-send-step
   (implies (and (p4g-checked fix cfg cut)
                 (eq (caar cut) :service) (equal (cdr cut) past) (equal (cdar cut) e)
                 (eq (car e) :send))
            (sp-step-p e (p4g-lane :service past)))
   :hints (("Goal" :expand ((:free (kind) (p4g-lane kind cut))) :in-theory (enable p4g-lane sp-trace-p fi-valid fi-step
                                      fi-spike-step fi-authenticated fi-created)))
   :rule-classes nil))

(defthm p4g-sender
  (let* ((cut (nthcdr n xs)) (e (cdar cut)) (tr (p4g-lane :service cut))
         (packet (car (p4g-view s prior cut))))
    (implies (and (p4g-checked fix cfg xs) (eq (caar cut) :service)
                  (eq (car e) :send))
             (and (sp-step-p e (p4g-lane :service (cdr cut)))
                  (sp-honest (cadr e))
                  (equal packet (sp-box (cadr e) (caddr e) (cadddr e) (nth 4 e) (nth 5 e)))
                  (equal packet (car (sp-view e tr)))
                  (g3-wrap-ok (ds-key packet) (sp-key (caddr e)) exported))))
  :hints (("Goal" :use (p4g-earlier
                         (:instance p4g-send-step (cut (nthcdr n xs)) (past (cdr (nthcdr n xs)))
                                    (e (cdar (nthcdr n xs))))
                         (:instance g3-send-wrap (e (cdar (nthcdr n xs)))
                                    (tr (p4g-lane :service (cdr (nthcdr n xs))))))
           :expand ((:free (tr) (p4g-raw s prior (nthcdr n xs) tr))
                    (p4g-lane :service (nthcdr n xs)))
           :in-theory (e/d (sp-view) (p4g-checked sp-box sp-lost sp-data sp-sig))))
  :rule-classes nil)

(local
 (defthm p4g-reply-step
   (implies (and (p4g-checked fix cfg cut) (eq (caar cut) :response)
                 (equal (cdr cut) past) (equal (cdar cut) e))
            (ra-step fix cfg e (p4g-lane :response past)))
   :hints (("Goal" :expand ((:free (kind) (p4g-lane kind cut))) :in-theory (enable p4g-lane ra-valid)))
   :rule-classes nil))
(defun p4g-root (a)
  (let ((p (ra-field 0 a)))
    (list :opaque (ra-field 1 p) (ra-field 2 p)
          (ra-field 3 p) (ra-field 3 a))))
(defthm p4g-reply
  (let* ((cut (nthcdr n xs)) (e (cdar cut)) (a (caddr e))
         (packet (car (p4g-view s prior cut)))
         (tr (p4g-lane :response (cdr cut))))
    (implies (and (p4g-checked fix cfg xs) (eq (caar cut) :response)
                  (eq (car e) :reply))
             (and (ra-step fix cfg e tr)
                  (ra-emission fix cfg e tr)
                  (equal packet (cadddr e))
                  (equal packet (ra-wire fix a (ra-iv packet)))
                  (implies (eq (ra-field 2 a) :2fa)
                           (g3-wrap-ok (ds-key packet) (p4g-root a) exported))
                  (implies (eq (ra-field 2 a) :1fa)
                           (equal (ds-key packet)
                                  (list :ecdh-es (ra-cak (ra-field 0 a))
                                        (ra-field 3 (ra-field 6 a))))))))
  :hints (("Goal" :use (p4g-earlier
                         (:instance p4g-reply-step (cut (nthcdr n xs)) (past (cdr (nthcdr n xs)))
                                    (e (cdar (nthcdr n xs))))
                         (:instance ra-server-step (e (cdar (nthcdr n xs)))
                                    (tr (p4g-lane :response (cdr (nthcdr n xs)))))
                         (:instance g3-reply-wrap (e (cdar (nthcdr n xs)))
                                    (tr (p4g-lane :response (cdr (nthcdr n xs))))
                                    (a (caddr (cdar (nthcdr n xs))))))
           :expand ((:free (tr) (p4g-raw s prior (nthcdr n xs) tr)))
           :in-theory (e/d (ra-emission ra-wire ra-wrap-key ra-seal ds-key)
                           (p4g-checked ra-cak ra-jws))))
  :rule-classes nil)
