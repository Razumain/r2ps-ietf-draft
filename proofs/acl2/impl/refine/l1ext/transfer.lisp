;; W7.4b. Transfer G4b with independently computed observations.
;; As in W7.4, the provenance of the earlier honest row is external.
(in-package "ACL2")
(include-book "server")

(defund rx-linked (row x)
  (let ((a (rx-delivered x)) (b (rx-server-answer row)))
    (list (list :deliver :client :route (ra-wire t a (r4-iv (h-get :reply x))))
          (list :tick (h-get :now x))
          (list :reply 1 b (ra-wire t b (r4-iv (h-get :reply row))))
          (list :request (rx-server-request row))
          (list :send (rx-extension-sent x) (r4-end x)))))

(local
 (defthm rx-link
   (let ((sent-iv (r4-iv (h-get :reply row))))
     (implies (and (r4-scope row x) (equal (rx-server-answer row) (rx-delivered x)))
              (and sent-iv (natp (h-get :iat (h-get :req row)))
                   (equal (rx-linked row x)
                          (r4-prefix (rx-extension-sent x) (rx-server-request row) (rx-delivered x)
                                     (r4-end x) (h-get :now x) (r4-iv (h-get :reply x))
                                     sent-iv)))))
   :hints (("Goal" :in-theory (enable r4-scope rx-linked r4-prefix)))
   :rule-classes nil))

;; Confirmation is an actual signed field for a successful login,
;; independently checked at both boundaries. Refusals do not carry it.
(defthm rx-confirmation-fields
  (let ((d (rx-body (nth 4 a))))
    (implies (and (rx-match q a) (rx-confirming (nth 4 q) (nth 11 q))
                  (not (equal d *wp-failure*)))
             (and (equal (nth 12 q) (wp-get "session_id" d))
                  (equal (nth 13 q) (wp-get "task" d)))))
  :hints (("Goal" :in-theory (e/d (rx-match rx-schema rx-old rx-confirming rx-ok
                                             wp-service-error wp-session-error)
                                    (r2ps-json-valuep))))
  :rule-classes nil)

;; Historical identity is stronger than origin. For that additional
;; assertion we check the exact posted request and send time. For a
;; refused login final, additionally check the pending run context.
(defund rx-request-binding (row x)
  (let* ((req (h-get :req row)) (run (h-pending (h-get :pre row) req))
         (cfg (r4-cfg x)))
    (and (equal (h-get :wire row) (h-get :send x))
         (equal (h-get :iat req) (r4-issued x))
         (implies (and (rx-confirming (wp-svc cfg) (wp-phase cfg))
                       (equal (rx-body (nth 4 (rx-delivered x))) *wp-failure*))
                  (and (equal (h-get :sid run) (wp-sid cfg))
                       (equal (h-get :task run) (wp-task cfg)))))))

(local
 (defthm rx-same-request-input
   (let ((a (rx-delivered x)))
     (implies (and (rx-request-binding row x) (r4-scope row x)
                   (equal (h-get :nonce (h-get :req row)) (wp-echo (r4-cfg x)))
                   (rx-match (rx-extension-sent x) a) (rx-match (rx-server-request row) a))
              (equal (rx-server-request row) (rx-extension-sent x))))
   :hints (("Goal" :in-theory (e/d (rx-request-binding r4-scope rx-extension-sent rx-server-request rx-q)
                                    (r2ps-compact-parse rx-match))
            :use ((:instance rx-confirmation-fields (q (rx-extension-sent x)) (a (rx-delivered x)))
                  (:instance rx-confirmation-fields (q (rx-server-request row))
                             (a (rx-delivered x))))))
   :rule-classes nil))

(defthm rx-g4b-bytes
  (let* ((x (rx-delivery kind n prior limit reply now)) (tr (rx-linked row x))
         (e (rx-accept x (r4-iv (h-get :reply row))))
         (cfg (r4-config (r4-sid x))))
    (implies (and x (r4-server row) (r4-scope row x) (r4-c2 row x) (r4-c1 row x))
             (and (rx-valid t cfg tr) (rx-step t cfg e tr)
                  (rx-local-result t cfg e tr)
                  (ra-closed 0 (cons e tr))
                  (rx-peer-result cfg e tr)
                  (equal (rx-server-answer row) (rx-delivered x))
                  (equal (h-get :nonce (h-get :req row)) (wp-echo (r4-cfg x)))
                  (equal (r4-data (h-get :inner x))
                         (r2ps-read-json (h-get :body (h-get :plan row))))
                  (implies (rx-request-binding row x)
                           (ra-same-request e tr)))))
  :hints (("Goal"
           :in-theory (e/d (rx-accept) (rx-local-result rx-peer-result rx-match
                                         rx-eligible ra-same-request))
           :use (rx-evidence rx-accepted-shape rx-agreement rx-server-shape
                 (:instance rx-link (x (rx-delivery kind n prior limit reply now)))
                 (:instance rx-same-request-input (x (rx-delivery kind n prior limit reply now)))
                 (:instance rx-extension-transfer
                            (q (rx-extension-sent (rx-delivery kind n prior limit reply now)))
                            (sq (rx-server-request row))
                            (a (rx-delivered (rx-delivery kind n prior limit reply now)))
                            (cfg (r4-config (r4-sid (rx-delivery kind n prior limit reply now))))
                            (deadline (r4-end (rx-delivery kind n prior limit reply now)))
                            (iv (r4-iv reply)) (other nil)
                            (sent-iv (r4-iv (h-get :reply row)))))))
  :rule-classes nil)
