;; W7.4c. A single concrete S384 OPAQUE fixture, in newest-first
;; order. Only public W7.3 development draws and local provider
;; observations. No end-user inputs or live provider are involved.
(in-package "ACL2")
(include-book "../core")
(include-book "../../handlers/boundary-tests")

(defund wf-init ()
  (declare (xargs :guard t))
  (h-put :params '(2 . 6) (hd-init)))

(defund wf-ledger (st)
  (declare (xargs :guard t))
  (h-row :policy *hd-slot* st))

(defund wf-permit (st)
  (declare (xargs :guard t))
  (hb-permit st :unlock (list *hd-slot* *hd-gen0* (wf-ledger st))))

;; W7.3's first two login sends and their matching continuations.
;; The first provider explicitly reports failed KE3 verification.
;; The second KE3, signed at 47, arrives after run expiry at 91
;; but within the 60-unit request window. S1 runs before S2.
(defund wf-start (st n)
  (declare (xargs :guard t))
  (let ((wire (wp-at 1 (hc-send n nil))))
    (r-step st wire (hc-time n) (hd-observe n wire))))

(defund wf-end (start n m now)
  (declare (xargs :guard t))
  (let* ((client (hc-receive (wp-at 0 (hc-send n nil)) (h-get :reply start) (hc-time n)))
         (wire (wp-at 1 (hc-send m client)))
         (obs (hd-observe m wire))
         (provider (if (equal m 2)
                       (h-evidence wire now :ke3 "login-1" (list (cons :valid nil)))
                     (h-put :now now (h-get :provider obs)))))
    (r-step (h-get :post start) wire now (h-put :provider provider obs))))

;; Two fresh draws extend the finite development client. The new
;; KE1, KE2 and KE3 labels are public octets 53, 55 and 54. Reuse
;; the W7.3 protected header and payload encoders and W7.1 wrappers.
(defconst *wf-run* "login-3")
(defconst *wf-sid* "sid-third")
(defconst *wf-secret* (repeat 48 63))

(defund wf-wire (n)
  (declare (xargs :guard t))
  (let* ((scalar (+ 100 (nfix n)))
         (header (hc-header :1fa scalar nil))
         (data (if (equal n 53)
                   (concatenate 'string
                    "{\"protocol\":\"opaque\",\"state\":\"evaluate\","
                    "\"p_data\":\"NQ==\",\"session_duration\":120,\"task\":\"sign\"}")
                 "{\"protocol\":\"opaque\",\"state\":\"finalize\",\"p_data\":\"Ng==\"}"))
         (body (hc-payload n header data))
         (inner (ci-jws-exec :csk "ES384" 37 *ci-jreq* body))
         (key (ci-a-cek :s384 :request scalar (ci-a-public :s384 #x13)
                        (ci-bytes *ci-client*) (ci-bytes *ci-context*))))
    (ci-wrap-exec key (hc-iv n) header inner)))

(defund wf-third (st n)
  (declare (xargs :guard t))
  (let* ((wire (wf-wire n)) (now (hc-time n))
         (provider (if (equal n 53)
                       (h-evidence wire now :ke2 *wf-run*
                                   (list (cons :sid *wf-sid*) (cons :ke2 '(55))))
                     (h-evidence wire now :ke3 *wf-run*
                                 (list (cons :valid t) (cons :secret *wf-secret*)))))
         (obs (h-observe *ci-client* :1fa nil (hc-iv (+ 20 (nfix n)))
                         (+ 200 (nfix n)) provider)))
    (r-step st wire now obs)))

(defund wf-third-data (row n sid)
  (declare (xargs :guard t))
  (let* ((cfg (wp-config :response :1fa "create_session" "opaque"
                         (if (equal n 53) "evaluate" "finalize")
                         *ci-client* *ci-context* "cak" "P-384" "ssk" "ES384"
                         nil (hc-nonce n) sid "sign"))
         (out (ci-process :pending n cfg :ssk *ci-ssk* #x1d (h-get :reply row) nil))
         (view (wp-at 3 (wp-at 1 out))))
    (and (eq (wp-at 0 out) :parsed) (eq (wp-at 0 view) :success)
         (wp-at 10 view))))

(defund wf-path ()
  (declare (xargs :guard t))
  (let* ((a (wf-start (wf-init) 1))
         (b (wf-end a 1 2 43))
         (c (wf-start (h-get :post b) 5))
         (d (wf-end c 5 6 92))
         (old (h-get :post d))
         (permit (wf-permit old))
         (opened (h-unlock old *ci-client* 93 permit))
         (e (wf-third opened 53))
         (ke2 (wf-third-data e 53 nil))
         (f (and (equal (wp-get "session_id" ke2) *wf-sid*)
                 (equal (ci-bytes (wp-binary (wp-get "p_data" ke2))) '(55))
                 (wf-third (h-get :post e) 54))))
    (list (list :rx f) (list :rx e) (list :unlock 93 permit)
          (list :rx d) (list :rx c) (list :rx b) (list :rx a))))
