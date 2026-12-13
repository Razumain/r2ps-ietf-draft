;; G2. First receipt wins, even for an invalid parse. A decision never
;; decodes again. Inputs: (id unique q), q = (context identity mode type
;; session signed-input header-digest ...). The decoder and authenticator
;; are external. Keep the whole parse, not a reconstruction from a service.
(in-package "ACL2")
(include-book "../../spike/mode")

(defun sb-inbox (deliveries box)
  (if (atom deliveries) box
    (let ((rec (car deliveries)))
      (sb-inbox (cdr deliveries)
                (if (assoc-equal (car rec) box) box (cons rec box))))))

(defthm sb-receipt-stable
  (implies (assoc-equal id box)
           (equal (assoc-equal id (sb-inbox deliveries box))
                  (assoc-equal id box))))

;; Local snapshot is (context version handlers accepted live). Authentication
;; results are scoped to this receipt, version and full signed request.
(defund sb-gate (kind id box cfg verified)
  (let* ((rec (assoc-equal id box)) (q (caddr rec))
         (ver (cadr cfg)) (mode (caddr q)) (svc (cadddr q))
         (handler (cdr (assoc-equal svc (caddr cfg)))))
    (and (member-eq kind '(:dispatch :accept)) rec (cadr rec)
         (equal (car q) (car cfg)) (member-eq mode '(:1fa :2fa))
         (member-equal (list id ver q) verified)
         handler (member-equal mode (cdr (assoc-equal svc (cadddr cfg))))
         (or (eq mode :1fa)
             (and (nth 4 q) (member-equal (list (cadr q) (nth 4 q)) (nth 4 cfg))))
         (list kind id ver q handler))))

(defthm sb-gate-evidence
  (let* ((r (sb-gate kind id box cfg verified))
         (q (nth 3 r)) (svc (cadddr q)))
    (implies r
      (and (assoc-equal id box) (cadr (assoc-equal id box))
           (equal q (caddr (assoc-equal id box)))
           (equal (car r) kind) (equal (cadr r) id)
           (equal (caddr r) (cadr cfg)) (equal (car q) (car cfg))
           (member-equal (list id (cadr cfg) q) verified)
           (nth 4 r) (equal (nth 4 r) (cdr (assoc-equal svc (caddr cfg))))
           (member-equal (caddr q) (cdr (assoc-equal svc (cadddr cfg))))
           (implies (eq (caddr q) :2fa)
                    (member-equal (list (cadr q) (nth 4 q)) (nth 4 cfg))))))
  :hints (("Goal" :in-theory (enable sb-gate)))
  :rule-classes nil)

(defthm sb-deferred-binding
  (let ((first (sb-gate :dispatch id box c1 v1))
        (last (sb-gate :accept id (sb-inbox later box) c2 v2)))
    (implies (and first last)
      (and (equal (nth 3 first) (nth 3 last))
           (equal (caddr first) (cadr c1)) (equal (caddr last) (cadr c2)))))
  :hints (("Goal" :in-theory (disable sb-inbox)
           :use ((:instance sb-gate-evidence (kind :dispatch) (cfg c1) (verified v1))
                 (:instance sb-gate-evidence (kind :accept)
                            (box (sb-inbox later box)) (cfg c2) (verified v2)))))
  :rule-classes nil)

(defthm sb-unknown-or-forbidden
  (let* ((q (caddr (assoc-equal id box))) (service (cadddr q)))
    (implies (or (not (assoc-equal service (caddr cfg)))
                 (not (member-equal (caddr q) (cdr (assoc-equal service (cadddr cfg))))))
             (not (sb-gate kind id box cfg verified))))
  :hints (("Goal" :in-theory (enable sb-gate)))
  :rule-classes nil)

;; Specialize the dynamic map to the two V1 handlers.
(defund sb-slice-config (ctx ver live)
  (list ctx ver '((:sign . :sign-handler) (:create-session . :create-handler))
        '((:sign :2fa) (:create-session :1fa)) live))

(defthm sb-mode-refines-sp
  (let* ((cfg (sb-slice-config ctx ver live))
         (out (sb-gate kind id box cfg verified)) (q (cadddr out))
         (svc (cadddr q)) (mode (caddr q)))
    (implies out
       (equal (sp-dispatch mode svc (cadr (assoc-equal id box))
                           (member-equal (list id ver q) verified)
                           (member-equal (list (cadr q) (nth 4 q)) live))
              (nth 4 out))))
  :hints (("Goal" :in-theory (enable sb-gate sb-slice-config)))
  :rule-classes nil)

(defthm sb-rotation-test
  (let* ((q '(:c :alice :2fa :sign :sid :signed :digest))
         (box (list (list :rx t q))) (live '((:alice :sid)))
         (before (sb-slice-config :c 1 live)) (after (sb-slice-config :c 2 live))
         (v1 (list (list :rx 1 q))) (v2 (list (list :rx 2 q))))
    (and (sb-gate :dispatch :rx box before v1)
         (sb-gate :accept :rx (sb-inbox '((:rx t (:different))) box) after v2)
         (not (sb-gate :accept :rx box after v1))
         (not (sb-gate :accept :rx box (sb-slice-config :c 2 nil) v2))))
  :rule-classes nil)
