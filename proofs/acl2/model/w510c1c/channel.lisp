;; Axis U. Keep CX's scoped cells and ideal authenticated terms. Replace
;; the fixed signing and agreement descriptors at BOTH endpoints. The
;; operation observer reads the delivered label and local provider inputs.
(in-package "ACL2")
(include-book "../w510c/links")

(defun du-config (mixed) (if mixed *g9-mixed* *g9-primary*))
(defun du-plan (id m kind op f)
  (let* ((stage (case op ((:open :finalize) :complete)
                        ((:begin :reserve) :start) (t :none)))
         (service (case op ((:begin :finalize) :register)
                          ((:reserve :open) :create)
                          (:private :sign) (:public :public))))
    (list id :v1 m kind service (if (eq stage :none) :none f) stage)))

;; The sender has its own provisioning. A 1FA ephemeral is scoped to
;; its send, even when two public tests reuse point coordinates.
(defun du-seal (q a m kind n data mixed)
  (let* ((req (eq kind :request)) (direct (eq m :2fa))
         (c (wb-context q)) (x (wb-client q))
         (role (if req :csk :ssk)) (alg (if (and req mixed) :s256 :s384))
         (outer (cond (direct *g9-dir*) (req *g9-first*) (t *wc-reply*)))
         (inner (g9-sign-fixture (if (eq alg :s256) "ES256" "ES384") req))
         (key (if direct (cx-cek c x (cadr q) (nth 4 a))
                (list :ecdh-es c x (if req :sak :cak) :s384
                      (list n kind (g9-sample-point :s384)) (cx-info req c x)))))
    (list outer inner key (list :verified c x role alg kind n data outer)
          (and direct (j-sid a)))))

(defun du-provider (id packet op f req direct mixed)
  (let* ((alg (nth 4 (cadddr packet))) (small (eq alg :s256))
         (verify (wc-ec id :verify (if req :csk :ssk)
                        (if req :client-sign :server-sign) (if req "csk" "ssk")
                        (list :jws (if small "ES256" "ES384")
                              (if req :jwe-hash-sha256 :response)) small)))
    (append (wc-outer-log id req direct)
            (cons verify (wc-provider-factor id op f mixed)))))

;; Stage checks are gates. The caller cannot supply a log or verdict.
;; Recover signed data from this delivery before running J-NEXT.
(defun du-check (packet q a m kind n op db mixed)
  (let* ((req (eq kind :request)) (direct (eq m :2fa))
         (c (wb-context q)) (x (wb-client q)) (f (cadr q))
         (id (list n kind)) (sid (and direct (j-sid a)))
         (body (nth 7 (cadddr packet)))
         (p (du-plan id m kind op f))
         (cfg (du-config mixed))
         (rows (du-provider id packet op f req direct mixed))
         (obs (list p cfg (car packet) (cadr packet) rows))
         (result (wc-terminal obs))
         (view (wb-view q (and direct a) m n kind db))
         (log (sb-lookups c x (sb-receipt-cells x m kind sid n) view)))
    (and (or (not direct) a)
         (cx-exchange c x m kind sid f (and direct (nth 4 a)) n (sb-cache log))
         (equal (caddr result) (list :dispatch id :v1 (nth 4 p)))
         (equal (cadddr result) rows)
         (equal packet (du-seal q a m kind n body mixed))
         (list (list m n body log) obs))))

(defun du-step (seed i inst db mixed)
  (let* ((q (car inst)) (op (cadr inst)) (now (nth 4 inst))
         (command (wb-command q op (caddr inst) (cadddr inst) now db))
         (m (wb-mode command op)) (a (j-old q db)) (n (list seed :nonce i))
         (packet (du-seal q a m :request n (list command now) mixed))
         (request (du-check packet q a m :request n op db mixed))
         (x (wb-invoke q op (car request) db))
         (tag (and x (j-tag q x now *j-map* db)))
         (post (if x (j-next q x now db) db))
         (kind (if (eq (nth 5 inst) :error) :error :success))
         (reply (and (j-ok tag) (du-seal q a m kind n (list tag (nth 6 inst)) mixed)))
         (response (and reply (du-check reply q a m kind n op db mixed)))
         (route (list (wb-context q) (wb-client q)))
         (r (list inst i q x now db post tag (list packet i (+ now 2) a m n route)
                  (wb-receive route packet) (car request)
                  (and response (list reply (wb-receive route reply) now (car response))) nil)))
    (list r (cadr request) (cadr response))))

(defun du-run (seed i todo db mixed)
  (if (atom todo) nil
    (let ((step (du-step seed i (car todo) db mixed)))
      (cons step (du-run seed (1+ (nfix i)) (cdr todo) (nth 6 (car step)) mixed)))))

(defun du-case (key mixed)
  (let ((spec (assoc-equal key *wb-cases*)))
    (du-run (nth 4 spec) 1 (cadddr spec) (wb-init (caddr spec)) mixed)))

(defun du-agrees (runs old)
  (if (atom runs) (atom old)
    (let* ((z (car runs)) (r (car z)) (s (car old)))
      (and (consp old) (equal (take 8 r) (take 8 s)) (wb-safe-row r)
           (equal (nth 10 r) (nth 10 s))
           (equal (cadddr (nth 11 r)) (cadddr (nth 11 s)))
           (wc-suite-ok (cadr z)) (wc-suite-ok (caddr z))
           (du-agrees (cdr runs) (cdr old))))))

(defun du-checked (keys mixed)
  (if (atom keys) t
    (let ((runs (du-case (car keys) mixed)))
      (and (consp runs) (du-agrees runs (wb-by-key (car keys)))
           (du-checked (cdr keys) mixed)))))

(defconst *du-s384* '(
    "G9envelope/one/success/s384"
    "G9envelope/one/error/s384"
    "G9envelope/opq/success/s384"
    "G9envelope/opq/error/s384"
    "G9envelope/platform/success/s384"
    "G9envelope/platform/error/s384"
    "G9envelope/managed/success/s384"
    "G9envelope/managed/error/s384"
    "G9factor/opq/s384"
    "G9factor/platform/s384"
    "G9factor/managed/s384"))
(defconst *du-mixed* '(
    "G9envelope/one/success/mixed"
    "G9envelope/one/error/mixed"
    "G9envelope/opq/success/mixed"
    "G9envelope/opq/error/mixed"
    "G9envelope/platform/success/mixed"
    "G9envelope/platform/error/mixed"
    "G9envelope/managed/success/mixed"
    "G9envelope/managed/error/mixed"
    "G9factor/opq/mixed"
    "G9factor/platform/mixed"
    "G9factor/managed/mixed"))

(defthm du-matrix
  (and (du-checked *du-s384* nil) (du-checked *du-mixed* t))
  :rule-classes nil)

(defthm du-role-control
  (let* ((q *jf-o*) (db (wb-init nil)) (data '(:test 100))
         (w (du-seal q nil :1fa :request :n data t))
         (r (du-seal q nil :1fa :success :n data t)))
    (and (equal (nth 4 (cadddr w)) :s256)
         (equal (nth 4 (cadddr r)) :s384)
         (du-check w q nil :1fa :request :n :public db t)
         (not (du-check w q nil :1fa :request :n :public db nil))
         (not (du-check (update-nth 1 (cadr r) w) q nil :1fa :request :n :public db t))
         (not (du-check (update-nth 0 *g9-dir* w) q nil :1fa :request :n :public db t))))
  :rule-classes nil)
