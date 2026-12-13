;; W7.4b. The old language is exactly the no-string-service
;; restriction of the enlarged language. Restrict only requests. A
;; restriction on replies or successful outcomes is not a premise.
(in-package "ACL2")
(include-book "injective")

(defund rx-legacy-event (e)
  (if (member-eq (car e) '(:send :request)) (rx-old (cadr e)) t))

(defun rx-legacy (tr)
  (if (atom tr) t
    (and (rx-legacy-event (car tr)) (rx-legacy (cdr tr)))))

(local
 (defthm rx-old-at
   (implies (and (rx-legacy tr)
                 (or (eq (car (ra-at i tr)) :send)
                     (eq (car (ra-at i tr)) :request)))
            (rx-old (cadr (ra-at i tr))))
   :hints (("Goal" :induct (ra-at i tr)
            :in-theory (e/d (ra-at rx-legacy-event) (ra-at-preserved))))))

(local
 (defthm rx-old-pending
   (implies (and (rx-legacy tr) (ra-pending i tr))
            (rx-old (cadr (ra-at i tr))))
   :hints (("Goal" :in-theory (enable ra-pending)))))

(local
 (defthm rx-old-schema
   (implies (rx-old q)
            (and (equal (rx-request-p q) (ra-request-p q))
                 (equal (rx-schema q data) (ra-schema q data))
                 (equal (rx-match q a) (ra-match q a))))
   :hints (("Goal" :in-theory (enable rx-request-p rx-schema rx-match ra-match)))))

(local
 (defthm rx-checks
   (implies (rx-legacy tr)
            (and (equal (rx-extension-emission fix cfg e tr) (ra-emission fix cfg e tr))
                 (equal (rx-client fix cfg e tr) (ra-client fix cfg e tr))
                 (equal (rx-eligible id a now tr) (ra-eligible id a now tr))
                 (equal (rx-emitted cfg j tr) (ra-emitted cfg j tr))))
   :hints (("Goal" :in-theory (e/d (rx-extension-emission ra-emission rx-client ra-client
                                               rx-eligible ra-eligible rx-emitted ra-emitted)
                                    (ra-profile ra-open ra-at ra-match rx-match))))))

(defthm rx-results-restriction
  (implies (rx-legacy tr)
           (and (equal (rx-local-result fix cfg e tr) (ra-local-result fix cfg e tr))
                (equal (rx-peer-result cfg e tr) (ra-peer-result cfg e tr))
                (equal (rx-eligible id a now tr) (ra-eligible id a now tr))
                (equal (rx-extension-emission fix cfg e tr) (ra-emission fix cfg e tr))
                (equal (rx-client fix cfg e tr) (ra-client fix cfg e tr))
                (equal (rx-emitted cfg j tr) (ra-emitted cfg j tr))))
  :hints (("Goal" :in-theory (e/d (rx-local-result ra-local-result rx-peer-result
                                                   ra-peer-result)
                                  (rx-eligible rx-emitted))))
  :rule-classes nil)

(defthm rx-step-restriction
  (implies (rx-legacy tr)
           (equal (and (rx-legacy-event e) (rx-step fix cfg e tr))
                  (ra-step fix cfg e tr)))
  :hints (("Goal" :in-theory (enable rx-legacy-event rx-step ra-step)
           :use ((:instance rx-request-restriction (q (cadr e))))))
  :rule-classes nil)

(defthm rx-valid-restriction
  (equal (and (rx-legacy tr) (rx-valid fix cfg tr)) (ra-valid fix cfg tr))
  :hints (("Goal" :induct (len tr)
           :in-theory (enable rx-valid ra-valid))
          ("Subgoal *1/1" :use ((:instance rx-step-restriction
                                           (e (car tr)) (tr (cdr tr))))))
  :rule-classes nil)

;; The original positive corpus still runs, unchanged, through the
;; extended grammar. The general restriction theorem covers every trace.
(assert-event (and (ra-valid t *ra-cfg* *ra-run*)
                   (rx-valid t *ra-cfg* *ra-run*)
                   (rx-legacy *ra-run*)))
