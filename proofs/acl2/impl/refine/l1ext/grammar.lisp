;; W7.4b. Disjoint service labels conservatively extend the original
;; :create-session and :sign symbolic request grammar. Keep *all* old
;; equations and proofs in scope, including the original witness books.
(in-package "ACL2")
(include-book "../../../model/response/joint")
(include-book "../../../model/response/injective")
(include-book "../../../wire/pkg12/facts")

;; The new branch has a string-valued service. Record exact request
;; bytes as a private label (slot 9), not as a purported plaintext JWS.
;; Slots 10..13 retain the pending profile, including the provisional
;; session and expected task only for create_session finalization.
(defund rx-confirming (svc phase)
  (and (equal svc "create_session") (equal phase "finalize")))

(defund rx-q (peer nonce mode sid svc mech phase wire issued provisional task)
  (let ((confirm (rx-confirming svc phase)))
    (list peer nonce mode sid svc wire
          (car (r2ps-compact-parse :jwe wire)) issued
          (list :csk (cadr peer) (caddr peer) (cadddr peer))
          (list :posted wire) mech phase
          (and confirm provisional) (and confirm task))))

(defund rx-scope (peer nonce mode sid svc mech phase wire issued)
  (and (ra-peer-p peer) (wp-nonce nonce)
       (if (eq mode :2fa) (stringp sid) (and (eq mode :1fa) (not sid)))
       (stringp svc) (wp-route-p :response mode svc mech phase)
       (stringp wire) (natp issued)))

(defund rx-old (q)
  (not (stringp (nth 4 q))))

(defund rx-request-p (q)
  (if (rx-old q) (ra-request-p q)
    (and (rx-scope (car q) (cadr q) (nth 2 q) (nth 3 q)
                   (nth 4 q) (nth 10 q) (nth 11 q) (nth 5 q) (nth 7 q))
         (equal q (rx-q (car q) (cadr q) (nth 2 q) (nth 3 q)
                        (nth 4 q) (nth 10 q) (nth 11 q) (nth 5 q) (nth 7 q)
                        (nth 12 q) (nth 13 q))))))

;; Use W6.6 directly on the full decoded data tree. No manufactured
;; type, phase or mechanism is added to the signed reply. Exact failure
;; has the same representation in both grammars.
(defund rx-data (d)
  (if (equal d *wp-failure*) '(:success nil) (list :success t :data d)))

(defund rx-body (data)
  (if (equal data '(:success nil)) *wp-failure* (nth 3 data)))

(defund rx-ok (mode svc mech phase provisional task d)
  (not (wp-service-error :response mode svc mech phase "P-384" provisional task d)))

(defund rx-schema (q data)
  (if (rx-old q) (ra-schema q data)
    (let ((d (rx-body data)))
      (and (rx-request-p q) (equal data (rx-data d))
           (rx-ok (nth 2 q) (nth 4 q) (nth 10 q) (nth 11 q) (nth 12 q) (nth 13 q) d)))))

(defthm rx-body-data
  (equal (rx-body (rx-data d)) d)
  :hints (("Goal" :in-theory (enable rx-body rx-data))))

(defthm rx-request-restriction
  (equal (and (rx-old q) (rx-request-p q)) (ra-request-p q))
  :hints (("Goal" :in-theory (enable rx-request-p rx-old ra-request-p)))
  :rule-classes nil)

(defthm rx-schema-restriction
  (equal (and (rx-old q) (rx-schema q data)) (ra-schema q data))
  :hints (("Goal" :in-theory (enable rx-schema rx-old ra-schema ra-request-p)))
  :rule-classes nil)

(defthm rx-schema-boolean
  (booleanp (rx-schema q data))
  :hints (("Goal" :in-theory (enable rx-schema rx-ok)))
  :rule-classes :type-prescription)

;; The original exact-success theorem still applies without change
;; on the old branch. Else the stated W6.6 profile, including the
;; protocol-specific p_data codec and the complete member set, applies.
(defthm rx-schema-success-exact
  (implies (and (rx-schema q data) (equal (ra-class data) :success))
           (if (rx-old q)
               (or (and (equal (nth 4 q) :create-session)
                        (stringp (nth 3 data)) (natp (nth 9 data))
                        (equal data (ra-created-data (nth 3 data) (nth 9 data))))
                   (and (equal (nth 4 q) :sign) (ra-label-p (nth 3 data))
                        (equal data (ra-signed-data (nth 3 data)))))
             (and (rx-request-p q)
                  (equal data (list :success t :data (rx-body data)))
                  (equal (wp-get "success" (rx-body data)) :true)
                  (rx-ok (nth 2 q) (nth 4 q) (nth 10 q) (nth 11 q)
                         (nth 12 q) (nth 13 q) (rx-body data)))))
  :hints (("Goal" :in-theory (enable rx-schema rx-data ra-class rx-ok)
           :use (ra-schema-success-exact
                 (:instance wp-response-failure-or-success
                            (mode (nth 2 q)) (svc (nth 4 q)) (mech (nth 10 q))
                            (phase (nth 11 q)) (curve "P-384")
                            (sid (nth 12 q)) (task (nth 13 q)) (d (rx-body data))))))
  :rule-classes nil)

(local
 (defthm rx-allowed
   (implies (and (rx-request-p q) (not (rx-old q)))
            (wp-route-p :response (nth 2 q) (nth 4 q) (nth 10 q) (nth 11 q)))
   :hints (("Goal" :in-theory (enable rx-request-p rx-scope)))
   :rule-classes nil))

(local
 (defthm rx-failure
   (implies (wp-route-p :response mode svc mech phase)
            (rx-ok mode svc mech phase p task *wp-failure*))
   :hints (("Goal" :in-theory (enable rx-ok wp-service-error)))))

(defthm rx-schema-error-exact
  (equal (and (rx-schema q data) (equal (ra-class data) :error))
         (and (rx-request-p q) (equal data '(:success nil))))
  :hints (("Goal" :cases ((rx-old q))
           :use (ra-schema-error-exact rx-allowed)
           :in-theory (enable rx-schema rx-request-p rx-data rx-body ra-class)))
  :rule-classes nil)

(defthm rx-error-no-session-id
  (implies (and (rx-schema q data) (equal (ra-class data) :error))
           (not (member-equal :session-id data)))
  :hints (("Goal" :use rx-schema-error-exact))
  :rule-classes nil)
