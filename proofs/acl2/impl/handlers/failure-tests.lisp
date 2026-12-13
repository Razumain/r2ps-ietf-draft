;; W7.3. Alternative continuations of the same public fixture.
;; Each branch starts from the indicated immutable snapshot. The
;; encrypted request is unchanged. Local provider and policy responses
;; are inputs to this test, not assertions read out of a request.
(in-package "ACL2")
(include-book "development")

;; Independent expected N=3,K=6 ledger values. A release costs one.
;; Failed verification and timeout keep the cost. Verified completion
;; advances the interval even if the admission gate then refuses.
(defconst *hf-released* '(0 0 1 0 (1 0 1 :released)))
(defconst *hf-failed*   '(0 0 1 0 (1 0 1 nil)))
(defconst *hf-verified* '(1 0 0 0 (0 0 1 nil)))

(defund hf-protected-refusal (pending reply now)
  (declare (xargs :guard t))
  (let* ((cfg (h-get :cfg pending)) (n (h-get :pending pending))
         (out (ci-process pending n cfg :ssk *ci-ssk* #x1d reply nil))
         (view (wp-at 3 (wp-at 1 out)))
         (payload (wp-at 11 view)))
    (and (stringp reply) (natp now) (h-future now (h-get :deadline pending))
         (eq (wp-at 0 out) :parsed)
         (eq (wp-at 0 view) :refusal)
         (equal (wp-get "nonce" payload) (hc-nonce n))
         (equal (wp-get "jwe_hash" payload) (ci-bind-exec reply))
         (equal (wp-get "data" payload) '(:object (("success" . :false))))
         ;; The success-only fixture cannot advance on an authenticated refusal.
         (not (hc-receive pending reply now)))))

;; None of the earlier replay entries expires in this fixture. Compare
;; the entire post-state, including retained id rows, against the new
;; replay row and, only on settlement, the cleared run and new ledger.
(defund hf-expected (st n close-ledger)
  (declare (xargs :guard t :guard-hints (("Goal" :in-theory (enable hc-time)))))
  (let ((seen (h-store :replay (list *ci-context* *ci-client* (hc-nonce n))
                       (+ (hc-time n) 60) st)))
    (if close-ledger
        (h-store :policy *hd-slot* close-ledger (h-put :runs nil seen))
      seen)))

(defund hf-branch (st send now obs close-ledger diagnostic)
  (declare (xargs :guard t))
  (let* ((pending (wp-at 0 send)) (wire (wp-at 1 send)) (n (h-get :pending pending))
         (out (h-handle st wire now obs)) (post (wp-at 0 out)) (reply (wp-at 1 out)))
    (and (stringp wire) (h-state-p post)
         (equal post (hf-expected st n close-ledger))
         (not (h-get :sessions post))
         (if diagnostic (equal reply diagnostic)
           (hf-protected-refusal pending reply now))
         (equal (h-handle post wire now obs) (list post :replay)))))

(defund hf-check ()
  (declare (xargs :guard t))
  (let* ((init (hd-init)) (first (hc-send 1 nil))
         (wire1 (wp-at 1 first)) (obs1 (hd-observe 1 wire1))
         (one (h-handle init wire1 42 obs1))
         (st (wp-at 0 one)) (client (hc-receive (wp-at 0 first) (wp-at 1 one) 42))
         (last (hc-send 2 client)) (wire2 (wp-at 1 last)) (obs2 (hd-observe 2 wire2))
         (provider (h-get :provider obs2))
         (run (h-row :runs (list *ci-client* "opaque" "create_session") st)))
    (cond
     ;; S3 before KE2 leaves no ticket. S3 at finalize preserves the
     ;; live run and its already released ticket for independent expiry.
     ((not (hf-branch init first 42 (h-put :allow nil obs1) nil nil)) :early-policy)
     ((not (and (hd-post 1 st client)
                (equal (h-row :policy *hd-slot* st) *hf-released*)
                (equal (h-get :expires run) 87)
                (equal (h-get :id run) (h-get :id provider))
                (equal (h-get :valid provider) t))) :setup)
     ((not (hf-branch st last 43 (h-put :allow nil obs2) nil nil)) :late-policy)
     ((not (hf-branch st last 43
                      (h-put :provider (h-put :valid nil provider) obs2)
                      *hf-failed* nil)) :invalid-ke3)
     ((not (hf-branch st last 43 (h-put :admit nil obs2) *hf-verified* nil)) :admission)
     ;; The request is still in the replay window. At the run's exact
     ;; deadline, lazy expiry settles before S2. No live run matches.
     ((not (hf-branch st last 87
                      (h-put :provider (h-put :now 87 provider) obs2)
                      *hf-failed* :unmatched)) :expiry)
     (t :done))))

(assert-event
 (let ((result (hf-check)))
   (prog2$ (cw "W7.3 refusal branches ~x0~%" result) (eq result :done))))
