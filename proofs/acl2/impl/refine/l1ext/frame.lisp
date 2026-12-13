;; W7.4b. Reuse W7.4's one-exchange prefix construction. Establish
;; validity, client acceptance and the optional earlier peer emission.
;; Identical requests additionally discharge the history premises.
(in-package "ACL2")
(include-book "conservative")
(include-book "../reply-model")

(local (in-theory (disable rx-eligible rx-local-result rx-peer-result
                           rx-emitted rx-match rx-step rx-valid)))

(local
 (defthm rx-frame-open
   (implies (and (ra-profile a) (rx-match q a) iv)
            (and (equal (ra-open t (car q) (nth 2 q) (nth 3 q)
                                 (ra-wire t a iv)) a)
                 a (equal (nth 2 a) (nth 2 q))
                 (equal (cadr a) (cadr q))
                 (rx-schema q (nth 4 a))))
   :hints (("Goal" :use (:instance ra-open-roundtrip (fix t))
            :in-theory (e/d (rx-match ra-scope ra-profile)
                            (ra-header-p rx-schema ra-scope-p))))
   :rule-classes nil))

(local
 (defthm rx-frame-wire
   (and (equal (ra-iv (ra-wire t a iv)) iv)
        (equal (ra-wire-input (ra-wire t a iv)) (ra-input t a)))
   :hints (("Goal" :in-theory (enable ra-wire ra-iv ra-wire-input ra-field)))))

(local
 (defthm rx-frame-valid
   (let ((tr (r4-prefix q sq a deadline now iv sent-iv))
         (e (r4-event a now sent-iv)))
     (implies (and (rx-request-p q) (rx-match q a) (ra-profile a)
                   (ra-configured cfg a) (equal (car q) *r4-peer*)
                   (rx-request-p sq) (rx-match sq a)
                   (natp deadline) (natp now) (< now deadline) iv)
              (and (rx-valid t cfg tr) (rx-step t cfg e tr)
                   (equal (car e) :accept))))
   :hints (("Goal" :use rx-frame-open
            :in-theory (enable rx-eligible r4-prefix r4-event rx-valid rx-step rx-extension-emission
                               rx-client ra-now ra-pending ra-at ra-disposition
                               ra-latest ra-closed)))
   :rule-classes nil))

(local
 (defthm rx-frame-origin
   (let ((tr (r4-prefix q sq a deadline now iv sent-iv)))
     (implies (and sent-iv (equal (car a) *r4-peer*))
              (and (ra-c2 t tr) (ra-safe (car a) tr))))
   :hints (("Goal" :in-theory (enable r4-prefix ra-c2 ra-safe ra-source)))
   :rule-classes nil))

(local
 (defthm rx-frame-results
   (let ((tr (r4-prefix q sq a deadline now iv sent-iv))
         (e (r4-event a now sent-iv)))
     (implies (and (rx-request-p q) (rx-request-p sq)
                   (rx-match q a) (rx-match sq a)
                   (ra-profile a) (ra-configured cfg a)
                   (equal (car q) *r4-peer*) (equal (car a) *r4-peer*)
                   (natp deadline) (natp now) (< now deadline) iv)
              (and (rx-valid t cfg tr)
                   (rx-step t cfg e tr)
                   (rx-local-result t cfg e tr)
                   (implies (rx-eligible other a now tr) (equal other 0))
                   (ra-closed 0 (cons e tr))
                   (implies sent-iv (rx-peer-result cfg e tr)))))
   :hints (("Goal"
            :use (rx-frame-valid rx-frame-origin
                  (:instance rx-g4a (fix t) (j nil)
                             (tr (r4-prefix q sq a deadline now iv sent-iv))
                             (e (r4-event a now sent-iv)))
                  (:instance rx-g4b-origin
                             (tr (r4-prefix q sq a deadline now iv sent-iv))
                             (e (r4-event a now sent-iv))))
            :in-theory (e/d (r4-event ra-closed)
                            (rx-peer-result rx-local-result rx-eligible))))
   :rule-classes nil))


(local
 (defthm rx-frame-history
   (let ((tr (r4-prefix q q a deadline now iv sent-iv)))
     (and (ra-unique (ra-scope a) tr)
          (ra-request-auth (ra-scope a) tr)))
   :hints (("Goal" :in-theory (enable r4-prefix ra-request-auth ra-unique
                                       ra-latest ra-sent)))
   :rule-classes nil))

(defthm rx-extension-transfer
  (let ((tr (r4-prefix q sq a deadline now iv sent-iv))
        (e (r4-event a now sent-iv)))
    (implies (and (rx-request-p q) (rx-request-p sq)
                  (rx-match q a) (rx-match sq a)
                  (ra-profile a) (ra-configured cfg a)
                  (equal (car q) *r4-peer*) (equal (car a) *r4-peer*)
                  (natp deadline) (natp now) (< now deadline) iv)
             (and (rx-valid t cfg tr)
                  (rx-step t cfg e tr)
                  (rx-local-result t cfg e tr)
                  (implies (rx-eligible other a now tr) (equal other 0))
                  (ra-closed 0 (cons e tr))
                  (implies sent-iv (rx-peer-result cfg e tr))
                  (implies (and sent-iv (equal q sq)) (ra-same-request e tr)))))
  :hints (("Goal" :use (rx-frame-results rx-frame-origin rx-frame-history
                         (:instance rx-g4b-full
                                    (tr (r4-prefix q sq a deadline now iv sent-iv))
                                    (e (r4-event a now sent-iv))))
           :in-theory (enable r4-event)))
  :rule-classes nil)
