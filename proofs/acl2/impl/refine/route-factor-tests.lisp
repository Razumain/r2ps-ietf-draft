;; W7.4. Exercise both profile projections on actual protected requests.
;; The profile flags here are hypothetical provider guarantees. Also
;; require rejection of the projected completion without those guarantees.
(in-package "ACL2")
(include-book "route-factor")
(include-book "route-tests")
(include-book "../handlers/fido-development")

(defun r9-factor-fixture (n wire)
  (let* ((cfg (r9-fixture-map (if (equal n 38) 8 n) wire))
         (update (equal n 38))
         (r (nth 3 cfg))
         (r (update-nth 6 (list :credential :s384
                                (if update *hfc-new-cred* *hfc-cred*)
                                (if update *hfd-new-public* *hfd-public*)) r))
         (r (update-nth 7 (list :client-ephemeral :s384 "ce"
                                 (ci-a-public :s384 *hfc-agreement-scalar*)) r))
         (r (update-nth 8 (list :server-ephemeral :s384 "se" (ci-a-public :s384 353)) r))
         (r (update-nth 9 (list :opaque :s384 "opaque" (if (equal n 8) *hd-gen1* *hd-gen0*)) r))
         (r (if update
                (update-nth 10 (list :direct :a256gcm *hfd-sid*
                                     (list :session *ci-context* 1 *ci-client* *hfd-sid*)) r)
              r)))
    (update-nth 3 r cfg)))

(defun r9-check-completion (row n size service)
  (let* ((wire (h-get :wire row)) (cfg (r9-factor-fixture n wire))
         (evidence (list (cons :wire wire) (cons :now (hc-time n))
                         (cons :provider (h-get :provider (h-get :obs row)))
                         (cons :device :de-pwd-s384)
                         (cons :opaque :opaque-3dh-p384-sha384-argon2id)
                         (cons :webauthn :validated-es384)))
         (tail (r9-factor-items row n cfg evidence))
         (rec (r9-receipt row n cfg tail)))
    (and (r9-completion row) (r9-bind row cfg)
         (r9-factor-map row cfg) (r9-profile-evidence row evidence)
         (equal (len tail) size)
         (equal (nth 5 rec) (nth 4 rec))
         (equal (nth 6 rec) (list :dispatch n 1 service))
         (not (r9-factor-items row n cfg nil))
         (not (nth 6 (r9-receipt row n cfg nil))))))

(defun r9-factors-run (ns st prior fido)
  (if (atom ns) t
    (let* ((n (car ns))
           (send (if fido (hfc-send n prior) (hc-send n prior)))
           (wire (wp-at 1 send)) (now (hc-time n))
           (obs (if fido
                    (h-observe *ci-client* (if (hfc-direct n) :2fa :1fa)
                               (and (hfc-direct n) (h-get :sid prior))
                               (hc-iv (+ 20 (nfix n))) (and (not (hfc-direct n)) (+ 200 (nfix n)))
                               (hfd-provider n wire))
                  (hd-observe n wire)))
           (row (r-step st wire now obs)) (reply (h-get :reply row))
           (client (if fido (hfc-receive (wp-at 0 send) reply now)
                     (hc-receive (wp-at 0 send) reply now))))
      (and client
           (case n
             ((2 6) (r9-check-completion row n 3 :create))
             (8 (r9-check-completion row n 2 :update))
             (32 (r9-check-completion row n 1 :register))
             (34 (r9-check-completion row n 4 :create))
             (38 (r9-check-completion row n 1 :update))
             (otherwise t))
           (r9-factors-run (cdr ns) (h-get :post row) client fido)))))

(assert-event (r9-factors-run '(1 2) (hd-init) nil nil))
(assert-event (r9-factors-run '(5 6 7 8) (hd-init) nil nil))
(assert-event (r9-factors-run '(31 32 33 34 37 38) (hfd-init) nil t))
