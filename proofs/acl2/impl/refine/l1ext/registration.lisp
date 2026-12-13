;; W7.4b. W7.3's enrollment demonstration has hr-wire and hr-response
;; but no client pending registry. Supply one single-flight adapter.
;; Its deadline is a local input. Both protected requests and the
;; positive reply parser are precisely the original W7.3 functions.
(in-package "ACL2")
(include-book "../reply")
(include-book "../../handlers/registration-tests")

(defund rx-reg-config (n)
  (wp-config :response :1fa "2fa_registration" "opaque"
             (if (equal n 9) "evaluate" "finalize")
             *ci-client* *ci-context* "cak" "P-384" "ssk" "ES384"
             nil (hc-nonce n) nil nil))

(defund rx-reg-send (n prior deadline)
  (let ((cont (h-get :continuation prior)))
    (and (natp deadline) (< (hc-time n) deadline)
         (case n
           (9 (not prior))
           (10 (and (equal (h-get :stage prior) 9)
                    (not (h-get :pending prior)) (wp-p-text cont)))
           (otherwise nil))
         (stringp (hr-wire n cont))
         (list (list (cons :pending n) (cons :cfg (rx-reg-config n))
                     (cons :deadline deadline))
               (hr-wire n cont)))))

(defund rx-reg-receive (pending reply now)
  (let ((n (h-get :pending pending)) (limit (h-get :deadline pending)))
    (and (natp now) (natp limit) (< now limit)
         (equal (h-get :cfg pending) (rx-reg-config n))
         (member-equal n '(9 10))
         (let ((d (hr-response n reply)))
           (if (equal n 9)
               (and (equal (ci-bytes (wp-binary (wp-get "response" d))) *hc-offer*)
                    (wp-p-text (wp-get "continuation" d))
                    (list (cons :stage 9) (cons :continuation (wp-get "continuation" d))))
             (and (equal d :null) (list (cons :stage 10) (cons :confirmed *hc-record*))))))))

(defthm rx-reg-one-shot
  (let ((next (rx-reg-receive pending reply now)))
    (and (not (h-get :pending next))
         (not (rx-reg-receive next other later))
         (implies next
                  (and (hr-response (h-get :pending pending) reply)
                       (natp now) (natp (h-get :deadline pending))
                       (< now (h-get :deadline pending))))))
  :hints (("Goal" :in-theory (enable rx-reg-receive h-get h-map)))
  :rule-classes nil)

(defund rx-reg-delivery (n prior deadline reply now)
  (let* ((send (rx-reg-send n prior deadline)) (p (wp-at 0 send))
         (next (rx-reg-receive p reply now)))
    (and next
         (list (cons :fido nil) (cons :send (wp-at 1 send))
               (cons :pending p) (cons :next next) (cons :now now)
               (cons :reply reply) (cons :inner (r4-inner nil p reply))))))

(local
 (defthm rx-tag
   (implies (eq (wp-at 0 out) :parsed) (eq (car out) :parsed))
   :hints (("Goal" :in-theory (enable wp-at)))))

(defthm rx-reg-authenticated
  (let* ((cfg (rx-reg-config n))
         (key (ci-resolve cfg #x1d reply))
         (inner (ci-decrypt-exec key reply)))
    (implies (hr-response n reply)
             (and key inner (ci-verify-inner cfg :ssk *ci-ssk* inner)
                  (wp-alpha cfg reply inner)
                  (equal (wp-get "jwe_hash" (wp-payload inner)) (ci-bind-exec reply)))))
  :hints (("Goal"
           :use ((:instance ci-process-checked
                            (prior :pending) (ticket n) (cfg (rx-reg-config n))
                            (role :ssk) (pk *ci-ssk*) (material #x1d)
                            (wire reply) (verifier nil))
                 (:instance rx-tag (out (ci-process :pending n (rx-reg-config n)
                                                     :ssk *ci-ssk* #x1d reply nil))))
           :in-theory (enable hr-response rx-reg-config wp-message-p wp-gamma
                              wp-alpha wp-error)))
  :rule-classes nil)

(local
 (defthm rx-reg-key
   (implies (rx-reg-receive p reply now)
            (and (equal (h-get :cfg p) (rx-reg-config (h-get :pending p)))
                 (equal (r4-inner nil p reply)
                        (ci-decrypt-exec
                         (ci-resolve (rx-reg-config (h-get :pending p)) #x1d reply)
                         reply))))
   :hints (("Goal" :in-theory (enable rx-reg-receive r4-inner r4-key
                                       rx-reg-config wp-at)))
   :rule-classes nil))

(defthm rx-reg-evidence
  (let ((x (rx-reg-delivery n prior deadline reply now)))
    (implies x
             (and (natp now) (natp (r4-end x)) (< now (r4-end x))
                  (equal (h-get :reply x) reply) (equal (h-get :now x) now)
                  (h-get :next x) (not (h-get :pending (h-get :next x)))
                  (wp-alpha (r4-cfg x) reply (h-get :inner x))
                  (ci-verify-inner (r4-cfg x) :ssk *ci-ssk* (h-get :inner x))
                  (equal (wp-get "jwe_hash" (wp-payload (h-get :inner x)))
                         (ci-bind-exec reply)))))
  :hints (("Goal" :in-theory (enable rx-reg-delivery r4-cfg r4-end h-get h-map)
           :use ((:instance rx-reg-one-shot (pending (wp-at 0 (rx-reg-send n prior deadline))))
                 (:instance rx-reg-key (p (wp-at 0 (rx-reg-send n prior deadline))))
                 (:instance rx-reg-authenticated
                            (n (h-get :pending (wp-at 0 (rx-reg-send n prior deadline))))))))
  :rule-classes nil)
