;; W7.4b. Recover the new logical grammar directly from accepted
;; client bytes. No fragment predicate, server row or trace assumption.
(in-package "ACL2")
(include-book "delivery")

;; W6.6 admits signed integer iat while ra-profile has a natural
;; label. Use a reversible labeling. Trusted receipt time is separate.
(defund rx-stamp (iat)
  (if (< (ifix iat) 0) (1- (* -2 (ifix iat))) (* 2 (ifix iat))))

(defthm rx-stamp-natural
  (natp (rx-stamp iat))
  :hints (("Goal" :in-theory (enable rx-stamp)))
  :rule-classes :type-prescription)

(local
 (defthm rx-not-half
   (implies (and (integerp x) (integerp y)
                 (equal (* 2 x) (+ -1 (* -2 y))))
            (equal (+ x y) -1/2))
   :rule-classes nil))

(defthm rx-stamp-injective
  (implies (and (integerp x) (integerp y))
           (equal (equal (rx-stamp x) (rx-stamp y)) (equal x y)))
  :hints (("Goal" :in-theory (enable rx-stamp)
           :use (rx-not-half (:instance rx-not-half (x y) (y x)))))
  :rule-classes nil)

(defund rx-extension-sent (x)
  (let ((c (r4-cfg x)))
    (rx-q *r4-peer* (wp-echo c) (wp-mode c) (r4-sid x)
          (wp-svc c) (wp-mech c) (wp-phase c) (h-get :send x)
          (r4-issued x) (wp-sid c) (wp-task c))))

(defund rx-answer (mode sid wire inner)
  (let ((msg (wp-payload inner)))
    (rx-a (wp-get "nonce" msg) mode sid (wp-get "data" msg)
          (rx-stamp (wp-get "iat" msg)) (r4-protected wire))))

(defund rx-delivered (x)
  (rx-answer (wp-mode (r4-cfg x)) (r4-sid x)
             (h-get :reply x) (h-get :inner x)))

(local
 (defthm rx-service-string
   (implies (wp-route-p :response mode svc mech phase)
            (stringp svc))
   :hints (("Goal" :in-theory (enable wp-route-p)))
   :rule-classes nil))

(local
 (defthm rx-wire-typed
   (let ((msg (wp-payload inner)))
     (implies (and (wp-alpha c wire inner) (rx-profile c n))
              (and (wp-nonce (wp-echo c)) (stringp (wp-svc c))
                   (equal (wp-get "nonce" msg) (wp-echo c))
                   (integerp (wp-get "iat" msg)) (not (wp-get "type" msg))
                   (wp-route-p :response (wp-mode c) (wp-svc c) (wp-mech c) (wp-phase c))
                   (or (eq (wp-mode c) :1fa) (eq (wp-mode c) :2fa))
                   (stringp (wp-recipient c))
                   (rx-ok (wp-mode c) (wp-svc c) (wp-mech c) (wp-phase c)
                          (wp-sid c) (wp-task c) (wp-get "data" msg))
                   (r4-protected wire) (stringp (r4-iv wire)))))
   :hints (("Goal"
            :in-theory (e/d (rx-profile wp-config-p wp-outer-error)
                             (r2ps-open-compact r2ps-compact-parse r2ps-utf8-stringp))
            :use ((:instance wp-alpha-fields (cfg c) (outer wire))
                  (:instance wp-alpha-payload (cfg c) (outer wire))
                  rx-opened
                  (:instance rx-service-string (mode (wp-mode c)) (svc (wp-svc c))
                             (mech (wp-mech c)) (phase (wp-phase c)))
                  (:instance rx-fixed-curve
                             (mode (wp-mode c)) (svc (wp-svc c)) (mech (wp-mech c))
                             (phase (wp-phase c)) (curve (wp-fido-curve c))
                             (provisional (wp-sid c)) (task (wp-task c))
                             (d (wp-get "data" (wp-payload inner)))))))
   :rule-classes nil))

(defthm rx-accepted-shape
  (let* ((x (rx-delivery kind n prior limit reply now))
         (q (rx-extension-sent x)) (a (rx-delivered x)) (c (r4-cfg x))
         (msg (wp-payload (h-get :inner x))))
    (implies x
             (and (rx-request-p q) (rx-match q a) (ra-profile a)
                  (ra-configured (r4-config (r4-sid x)) a)
                  (equal (car a) *r4-peer*) (equal (car q) *r4-peer*)
                  (equal (nth 5 q) (h-get :send x))
                  (equal (rx-body (nth 4 a)) (wp-get "data" msg))
                  (equal (wp-get "nonce" msg) (wp-echo c))
                  (equal (wp-get "nonce" msg) (hc-nonce n))
                  (not (wp-get "type" msg)) (integerp (wp-get "iat" msg))
                  (r4-protected reply) (stringp (r4-iv reply)))))
  :hints (("Goal" :use (rx-evidence rx-delivery-sent
                         (:instance rx-wire-typed
                           (c (r4-cfg (rx-delivery kind n prior limit reply now)))
                           (wire reply)
                           (inner (h-get :inner (rx-delivery kind n prior limit reply now))))
                         (:instance rx-shape
                            (nonce (wp-echo (r4-cfg (rx-delivery kind n prior limit reply now))))
                            (mode (wp-mode (r4-cfg (rx-delivery kind n prior limit reply now))))
                            (sid (r4-sid (rx-delivery kind n prior limit reply now)))
                            (svc (wp-svc (r4-cfg (rx-delivery kind n prior limit reply now))))
                            (mech (wp-mech (r4-cfg (rx-delivery kind n prior limit reply now))))
                            (phase (wp-phase (r4-cfg (rx-delivery kind n prior limit reply now))))
                            (wire (h-get :send (rx-delivery kind n prior limit reply now)))
                            (issued (r4-issued (rx-delivery kind n prior limit reply now)))
                            (provisional (wp-sid (r4-cfg (rx-delivery kind n prior limit reply now))))
                            (task (wp-task (r4-cfg (rx-delivery kind n prior limit reply now))))
                            (d (r4-data (h-get :inner (rx-delivery kind n prior limit reply now))))
                            (stamp (rx-stamp (wp-get "iat" (wp-payload (h-get :inner (rx-delivery kind n prior limit reply now))))))
                            (protected (r4-protected reply))))
           :in-theory (enable rx-extension-sent rx-delivered rx-answer rx-scope r4-sid
                              r4-issued hc-time rx-profile r4-data)))
  :rule-classes nil)

(defund rx-local-history (x)
  (r4-prefix (rx-extension-sent x) (rx-extension-sent x) (rx-delivered x)
             (r4-end x) (h-get :now x) (r4-iv (h-get :reply x)) nil))

(defund rx-accept (x sent-iv)
  (r4-event (rx-delivered x) (h-get :now x) sent-iv))

(defthm rx-g4a-bytes
  (let* ((x (rx-delivery kind n prior limit reply now))
         (cfg (r4-config (r4-sid x))) (tr (rx-local-history x))
         (a (rx-delivered x)) (e (rx-accept x nil)))
    (implies x
             (and (rx-valid t cfg tr)
                  (rx-step t cfg e tr)
                  (rx-local-result t cfg e tr)
                  (implies (rx-eligible other a now tr) (equal other 0))
                  (ra-closed 0 (cons e tr))
                  (not (h-get :pending (h-get :next x)))
                  (equal (rx-body (nth 4 a)) (r4-data (h-get :inner x)))
                  (equal (wp-get "nonce" (wp-payload (h-get :inner x)))
                         (hc-nonce n)))))
  :hints (("Goal"
           :in-theory (e/d (rx-local-history rx-accept r4-data)
                            (rx-local-result rx-eligible))
           :use (rx-evidence rx-accepted-shape
                 (:instance rx-extension-transfer
                            (q (rx-extension-sent (rx-delivery kind n prior limit reply now)))
                            (sq (rx-extension-sent (rx-delivery kind n prior limit reply now)))
                            (a (rx-delivered (rx-delivery kind n prior limit reply now)))
                            (cfg (r4-config (r4-sid (rx-delivery kind n prior limit reply now))))
                            (deadline (r4-end (rx-delivery kind n prior limit reply now)))
                            (iv (r4-iv reply))
                            (sent-iv nil)))))
  :rule-classes nil)
