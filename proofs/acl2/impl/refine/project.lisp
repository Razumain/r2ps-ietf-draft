;; Service projection per mechanism and registration. The same byte rows
;; feed the separate lifecycle, accounting, route and reply projections.
;; Concrete histories are newest first. An :emit is independently logged
;; by the endpoint. Reading an :rx never manufactures a sender.
(in-package "ACL2")
(include-book "rows")
(include-book "enabled")

(defun r-iv (wire)
  (and (stringp wire) (nth 2 (r2ps-compact-split wire))))

(defun r-header (wire)
  (and (stringp wire) (car (r2ps-compact-split wire))))

;; Preserve the concrete signing input as well as the G1 matching fields.
;; Do not require equal signature randomness, IV or ciphertext.
(defund r-label (row)
  (let* ((req (h-get :req row)) (st (h-get :pre row))
         (inner (h-get :inner req)) (reg (h-registered st req)))
    (list :signed (h-get :ctx st) (h-get :version st) (h-get :client req)
          (h-get :csk-id reg) (h-get :csk reg) (h-get :sid req)
          (h-get :mode req) (h-get :svc req) (h-get :nonce req)
          (h-get :iat req) (h-get :data req)
          (wp-get "jwe_hash" (wp-payload inner))
          (and (stringp inner) (take 2 (r2ps-compact-split inner))))))

;; clock is a fixed map from concrete signed seconds to logical instants.
(defun r-n (row clock)
  (let ((req (h-get :req row)))
    (list (or (h-get (h-get :iat req) clock) 0) (h-get :nonce req))))

(defund r-request (tag c row clock)
  (let* ((req (h-get :req row)) (sid (h-get :sid req)) (d (r-label row))
         (n (r-n row clock)) (iv (r-iv (h-get :wire row))))
    (if (eq tag :send) (list :send c sid d n iv)
      (list :accept c sid d n iv (sp-box c sid d n iv)))))

(defun r-sign-row (mech client row)
  (let* ((req (h-get :req row))
         (session (h-row :sessions (h-get :sid req) (h-get :pre row))))
    (and (equal (h-get :client req) client)
         (equal (h-get :mech session) mech)
         (equal (h-get :svc req) "private") (eq (h-get :mode req) :2fa))))

(defun r-touch (c row clock)
  (let ((e (r-request :accept c row clock)))
    (list (list :close (caddr e)) e (list :received (nth 6 e)))))

;; The service model names its sole usable capability :sign. For a
;; non-service task retire the abstract capability in the SAME chunk.
;; The lifecycle projection keeps the actual task and old-key authority.
(defun r-task-view (session sid block)
  (if (and session (not (equal (h-get :task session) "sign")))
      (cons (list :close sid) block)
    block))

;; W7.4b. The SP policy needs a positive, strictly increasing run
;; label. The NK reopening epoch is distinct from the success interval.
(defun r-opaque-start (row c clock tr)
  (let* ((n (r-n row clock)) (run (h-get :args (h-get :plan row)))
         (serial (+ 1 (len tr))) (epoch (nk-epoch (h-ledger (h-get :before row) (h-get :req row)))))
    (list (list :response c (list :reply (r-header (h-get :reply row)) (h-get :id run)) n)
          (list :account c (list :release epoch serial t))
          (list :account c (list :evaluate-request epoch serial t))
          (list :request c (list :request (r-header (h-get :wire row))) n))))

(defun r-opaque-finish (row c tr)
  (let* ((plan (h-get :plan row)) (session (h-get :session (h-get :args plan)))
         (run (h-pending (h-get :before row) (h-get :req row)))
         (sid (h-get :sid run)) (phase (sp-phase c tr)) (serial (caddr phase))
         (epoch (nk-epoch (h-get :ledger run))))
    (if session
        (r-task-view session sid
          (list (list :establish c sid :sign (h-get :expires session)
                      (list :success epoch serial t))
                (list :confirm c serial (cadr phase) :ke3-ok)))
      ;; A decline after successful KE3 also leaves no live V1 session.
      ;; Q and the actual interval change remain in the accounting view.
      (let* ((req (h-get :req row))
             (p (h-provider req (h-get :now row) (h-get :obs row) :ke3))
             (terminal (if (eq (h-get :valid p) t) :cancel :fail)))
        (list (list :account c (list terminal epoch serial t)))))))

(defun r-fido-start (row c clock tr)
  (let* ((run (h-get :args (h-get :plan row))) (ch (h-get :challenge run))
         (i (len tr)) (n (r-n row clock)))
    (list (list :fi-issue c ch i i (fi-token c ch i) n
                (fi-outer c :challenge :fido n)))))

(defun r-fido-finish (row c clock tr)
  (let* ((args (h-get :args (h-get :plan row)))
         (run (h-pending (h-get :before row) (h-get :req row)))
         (session (h-get :session args)) (sid (and session (h-get :sid run)))
         (ch (h-get :challenge run)) (i (cadddr (car (fi-slot c tr))))
         (token (fi-token c ch i)) (n (r-n row clock))
         (valid (eq (h-get :terminal args) :consumed))
         (a (and valid (fi-assertion c ch (fi-uv c ch))))
         (proof (fi-outer c :finalize (list token a) n)))
    (cond ((not valid) (list (list :fi-fail c ch i token n proof nil)))
          (t (r-task-view session sid
               (list (list (if session :establish :fi-decline) c sid
                           (and session :sign) (h-get :expires session)
                           (list :fido ch i i token a (and session (fi-ka c ch i sid))
                                 n proof))))))))

(defun r-expiry-view (mech c row tr)
  (let* ((req (h-get :req row)) (run (h-pending (h-get :pre row) req)))
    (if (and run (not (h-pending (h-get :before row) req)))
        (if (equal mech "opaque")
            (list (list :account c (list :expire (nk-epoch (h-get :ledger run))
                                        (caddr (sp-phase c tr)) t)))
          (list (list :fi-cancel c (h-get :challenge run)
                      (cadddr (car (fi-slot c tr))))))
      nil)))

(defund r-login (mech c row clock tr)
  (let* ((expiry (r-expiry-view mech c row tr)) (mid (append expiry tr))
         (opaque (equal mech "opaque")))
    (append
     (case (h-get :op row)
       (:start (if opaque (r-opaque-start row c clock mid) (r-fido-start row c clock mid)))
       (:finish (if opaque (r-opaque-finish row c mid) (r-fido-finish row c clock mid)))
       (otherwise nil))
     expiry)))

;; Client name c is the injective label of client in this context.
;; Control observations are explicit in the concrete trace.
(defund r-block (mech client c clock x tr)
  (let* ((row (cadr x)) (req (h-get :req row)))
    (case (car x)
      (:emit (and (r-sign-row mech client row)
                  (list (r-request :send c row clock))))
      (:rx (cond ((and (eq (h-get :op row) :sign) (r-sign-row mech client row))
                  (r-touch c row clock))
                 ((and (h-login req) (equal (h-get :client req) client)
                       (equal (h-get :mech req) mech))
                  (r-login mech c row clock tr))
                 (t nil)))
      ((:sign-access :extract-device :leak-factor)
       (and (equal client (cadr x)) (list (list (car x) c))))
      ((:reveal-session :close) (list (list (car x) (cadr x))))
      (:server-control (list '(:server-control :ctx)))
      (otherwise nil))))

(defun r-alpha (mech client c clock xs)
  (if (atom xs) nil
    (let ((tr (r-alpha mech client c clock (cdr xs))))
      (append (r-block mech client c clock (car xs) tr) tr))))
