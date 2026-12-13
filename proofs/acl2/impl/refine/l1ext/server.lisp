;; W7.4b. Recover the independent server emission from the actual
;; accepted request and the associated server plan. C1 and C2 are the
;; same pairwise wire premises as W7.4.
(in-package "ACL2")
(include-book "client")

(defund rx-server-answer (row)
  (let ((req (h-get :req row)))
    (rx-answer (h-get :mode req) (h-get :sid req)
               (h-get :reply row) (r4-server-inner row))))

(defund rx-server-request (row)
  (let* ((req (h-get :req row)) (run (h-pending (h-get :pre row) req)))
    (rx-q *r4-peer* (h-get :nonce req) (h-get :mode req) (h-get :sid req)
          (h-get :svc req) (h-get :mech req) (h-get :phase req)
          (h-get :wire row) (h-get :iat req) (h-get :sid run) (h-get :task run))))

(defthm rx-exact-reply
  (let* ((x (rx-delivery kind n prior limit reply now)) (msg (wp-payload (h-get :inner x))))
    (implies (and x (r4-server row) (r4-c2 row x) (r4-c1 row x))
             (and (equal (wp-dir (r4-cfg x)) :response)
                  (equal (h-get :nonce (h-get :req row)) (wp-echo (r4-cfg x)))
                  (equal (wp-get "iat" msg) (h-get :now row))
                  (equal (r4-protected (h-get :reply row)) (r4-protected reply))
                  (equal (r4-data (h-get :inner x))
                         (r2ps-read-json (h-get :body (h-get :plan row)))))))
  :hints (("Goal"
           :use (r4-emission-checked rx-evidence
                 (:instance wp-alpha-payload (outer reply)
                            (cfg (r4-cfg (rx-delivery kind n prior limit reply now)))
                            (inner (h-get :inner (rx-delivery kind n prior limit reply now))))
                 (:instance r4-c2-octets (x (rx-delivery kind n prior limit reply now))))
           :in-theory (enable r4-c1 r4-data)))
  :rule-classes nil)

(defthm rx-agreement
  (let* ((x (rx-delivery kind n prior limit reply now)) (req (h-get :req row)))
    (implies (and x (r4-server row)
                  (r4-scope row x) (r4-c2 row x) (r4-c1 row x))
             (and (equal (h-get :nonce req) (wp-echo (r4-cfg x)))
                  (equal (r4-protected (h-get :reply row)) (r4-protected reply))
                  (equal (r4-data (h-get :inner x))
                         (r2ps-read-json (h-get :body (h-get :plan row))))
                  (equal (rx-server-answer row) (rx-delivered x)))))
  :hints (("Goal" :use (rx-exact-reply rx-evidence
                        (:instance r4-c2-octets (x (rx-delivery kind n prior limit reply now))))
           :in-theory (enable r4-c1 r4-scope rx-server-answer rx-delivered rx-answer r4-data)))
  :rule-classes nil)

(local
 (defthm rx-route-from-data
   (implies (rx-ok mode svc mech phase provisional task d)
            (wp-route-p :response mode svc mech phase))
   :hints (("Goal" :in-theory (e/d (rx-ok wp-service-error)
                                    (r2ps-json-valuep))))
   :rule-classes nil))

(local
 (defthm rx-server-data
   (let* ((req (h-get :req row)) (run (h-pending (h-get :pre row) req))
          (mode (h-get :mode req)) (svc (h-get :svc req))
          (mech (h-get :mech req)) (phase (h-get :phase req))
          (msg (wp-payload (r4-server-inner row))))
     (implies (r4-server row)
              (and (wp-route-p :response mode svc mech phase)
                   (rx-ok mode svc mech phase (h-get :sid run) (h-get :task run)
                          (wp-get "data" msg))
                   (equal (wp-get "nonce" msg) (h-get :nonce req)))))
   :hints (("Goal"
            :in-theory (enable h-reply-schema rx-ok)
            :use (r4-emission-checked
                  (:instance rx-route-from-data
                             (mode (h-get :mode (h-get :req row)))
                             (svc (h-get :svc (h-get :req row)))
                             (mech (h-get :mech (h-get :req row)))
                             (phase (h-get :phase (h-get :req row)))
                             (provisional (h-get :sid (h-pending (h-get :pre row) (h-get :req row))))
                             (task (h-get :task (h-pending (h-get :pre row) (h-get :req row))))
                             (d (wp-get "data" (wp-payload (r4-server-inner row))))))))
   :rule-classes nil))

(local
 (defthm rx-server-inputs
   (let ((req (h-get :req row)))
     (implies (and (r4-server row) (natp (h-get :iat req)))
              (rx-scope *r4-peer* (h-get :nonce req) (h-get :mode req) (h-get :sid req)
                        (h-get :svc req) (h-get :mech req) (h-get :phase req)
                        (h-get :wire row) (h-get :iat req))))
   :hints (("Goal" :in-theory (enable r4-server r-enter rx-scope r2ps-utf8-stringp)
            :use (r4-emission-checked rx-server-data
                  (:instance h-read-projections (st (h-get :pre row))
                             (wire (h-get :wire row)) (now (h-get :now row)) (obs (h-get :obs row)))
                  (:instance h-read-candidate (st (h-get :pre row))
                             (wire (h-get :wire row)) (now (h-get :now row)) (obs (h-get :obs row))))))
   :rule-classes nil))

(defthm rx-server-shape
  (let ((sq (rx-server-request row)) (a (rx-server-answer row)))
    (implies (and (r4-server row) (natp (h-get :iat (h-get :req row)))
                  (r4-protected (h-get :reply row)))
             (and (rx-request-p sq) (rx-match sq a) (ra-profile a)
                  (equal (nth 5 sq) (h-get :wire row)))))
  :hints (("Goal" :in-theory (enable rx-server-request rx-server-answer rx-answer)
           :use (rx-server-data rx-server-inputs
                 (:instance rx-shape
                            (nonce (h-get :nonce (h-get :req row)))
                            (mode (h-get :mode (h-get :req row)))
                            (sid (h-get :sid (h-get :req row)))
                            (svc (h-get :svc (h-get :req row)))
                            (mech (h-get :mech (h-get :req row)))
                            (phase (h-get :phase (h-get :req row)))
                            (wire (h-get :wire row))
                            (issued (h-get :iat (h-get :req row)))
                            (provisional (h-get :sid (h-pending (h-get :pre row) (h-get :req row))))
                            (task (h-get :task (h-pending (h-get :pre row) (h-get :req row))))
                            (d (wp-get "data" (wp-payload (r4-server-inner row))))
                            (stamp (rx-stamp (wp-get "iat" (wp-payload (r4-server-inner row)))))
                            (protected (r4-protected (h-get :reply row)))))))
  :rule-classes nil)
