;; Every session of this mechanism projection was actually created by
;; a projected factor completion. The FI provenance premise is derived.
(in-package "ACL2")
(include-book "transfer")

(defun r-fi-only (tr)
  (if (atom tr) t
    (and (or (not (eq (caar tr) :establish)) (fi-created (car tr)))
         (r-fi-only (cdr tr)))))

(defthm r-fi-append
  (equal (r-fi-only (append a b)) (and (r-fi-only a) (r-fi-only b)))
  :hints (("Goal" :induct (r-fi-only a))))

(local
 (defthm r-fi-login-only
   (r-fi-only (r-login "fido2" c row clock tr))
   :hints (("Goal" :in-theory
            (e/d (r-login fi-created)
                 (fi-slot fi-token fi-outer fi-assertion fi-uv fi-ka r-n h-pending))))))

(local
 (defthm r-fi-block-only
   (r-fi-only (r-block "fido2" client c clock x tr))
   :hints (("Goal" :in-theory (e/d (r-block r-request) (r-n r-iv sp-box r-sign-row h-login))))))

(defthm r-fi-trace-only
  (r-fi-only (r-alpha "fido2" client c clock xs))
  :hints (("Goal" :induct (r-alpha "fido2" client c clock xs))))

(local
 (defthm r-fi-record
   (implies (and (r-fi-only tr) (car (sp-record sid tr)))
            (fi-created (car (sp-record sid tr))))
   :hints (("Goal" :induct (r-fi-only tr) :in-theory (e/d (sp-record) (fi-created))))))

(local
 (defthm r-fi-accept
   (implies (and (r-fi-only tr) (fi-step e tr) (eq (car e) :accept))
            (fi-created (car (sp-record (caddr e) tr))))
   :hints (("Goal" :use (fi-accept-step sp-accept-verified
                         (:instance r-fi-record (sid (caddr e))))
            :in-theory (e/d (sp-live) (sp-record r-fi-record fi-created r-fi-only fi-step
                              sp-accept-ok sp-frame ds-check sp-new sp-box))))
   :rule-classes nil))

(defthm r-fido-g1b-both
  (let* ((e (r-request :accept c row clock))
         (tr (r-accept-prefix "fido2" client c clock row xs)))
    (implies (r-point initial "fido2" client c clock row xs)
             (and (fp-server :platform e tr (r-calls :platform tr))
                  (fp-server :managed e tr (r-calls :managed tr)))))
  :hints (("Goal" :use ((:instance r-fido-g1b (p :platform))
                         (:instance r-fido-g1b (p :managed))
                         (:instance r-at-accept (mech "fido2"))
                         (:instance r-fi-accept (e (r-request :accept c row clock))
                           (tr (r-accept-prefix "fido2" client c clock row xs))))
           :in-theory (disable r-point r-alpha fi-valid fi-step sp-record fi-created
                               fp-server r-calls)))
  :rule-classes nil)
