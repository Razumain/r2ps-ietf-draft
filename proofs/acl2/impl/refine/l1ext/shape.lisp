;; W7.4b. Rules for constructing exact typed exchanges. Data is
;; reconstructed from the received JSON, including the task, new
;; session, offer, credential or challenge fields whenever present.
(in-package "ACL2")
(include-book "frame")

(defund rx-a (nonce mode sid d stamp protected)
  (list *r4-peer* nonce mode sid (rx-data d) stamp
        (ra-header *r4-peer* mode sid protected)))

(local
 (defthm rx-normal-form
   (let ((confirm (rx-confirming svc phase)))
     (equal (rx-ok mode svc mech phase (and confirm provisional) (and confirm task) d)
            (rx-ok mode svc mech phase provisional task d)))
   :hints (("Goal" :in-theory (e/d (rx-ok rx-confirming wp-service-error wp-session-error)
                                    (r2ps-json-valuep))))
   :rule-classes nil))

(local
 (defthm rx-creates
   (let ((q (rx-q *r4-peer* nonce mode sid svc mech phase wire issued provisional task)))
     (implies (and (rx-scope *r4-peer* nonce mode sid svc mech phase wire issued)
                   (rx-ok mode svc mech phase provisional task d))
              (and (rx-request-p q) (rx-schema q (rx-data d)))))
   :hints (("Goal" :in-theory (e/d (rx-q rx-request-p rx-schema rx-old
                                         rx-scope)
                                    (r2ps-compact-parse))
            :use rx-normal-form))
   :rule-classes nil))

(local
 (defthm rx-nonce-present
   (implies (wp-nonce nonce) nonce)
   :hints (("Goal" :cases ((not nonce))))
   :rule-classes nil))

(defthm rx-shape
  (let ((q (rx-q *r4-peer* nonce mode sid svc mech phase wire issued provisional task))
        (a (rx-a nonce mode sid d stamp protected)))
    (implies (and (rx-scope *r4-peer* nonce mode sid svc mech phase wire issued)
                  (rx-ok mode svc mech phase provisional task d)
                  (natp stamp) protected)
             (and (rx-request-p q) (rx-match q a) (ra-profile a)
                  (ra-configured (r4-config sid) a)
                  (equal (car a) *r4-peer*) (equal (car q) *r4-peer*)
                  (equal (nth 4 a) (rx-data d))
                  (equal (rx-body (nth 4 a)) d)
                  (equal (nth 5 q) wire))))
  :hints (("Goal" :use (rx-creates rx-nonce-present)
           :in-theory (e/d (rx-q rx-a rx-match rx-scope r4-config
                                 ra-profile ra-configured ra-scope ra-ssk ra-field)
                            (r2ps-compact-parse))))
  :rule-classes nil)

;; W7.3's opaque/private clients leave the unused FIDO2 curve nil.
;; A FIDO2 profile instead needs the S384 curve check on server_epub.
(defthm rx-fixed-curve
  (implies (and (or (not (equal mech "fido2")) (equal curve "P-384"))
                (not (wp-service-error :response mode svc mech phase curve
                                       provisional task d)))
           (rx-ok mode svc mech phase provisional task d))
  :hints (("Goal" :in-theory (e/d (rx-ok wp-service-error wp-pdata-error wp-route-p)
                                   (r2ps-json-valuep wp-p-offer-error
                                    wp-p-challenge-error wp-p-server-error))))
  :rule-classes nil)
