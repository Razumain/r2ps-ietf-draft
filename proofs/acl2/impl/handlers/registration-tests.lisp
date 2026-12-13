;; W7.3. Public S384 demonstration fixtures only. The client sends
;; signed, encrypted registration requests with the W7.1 keys, verifies
;; the returned SSK envelopes, and echoes the verified continuation.
;; OPAQUE messages and authorization validation use local observations.
(in-package "ACL2")
(include-book "client")
(include-book "handlers")

(defconst *hr-slot* (h-slot-id *ci-client* "opaque"))
(defconst *hr-gen* (repeat 32 91))
(defconst *hr-cont* "enrollment-1")
(defconst *hr-id* "offer-1")
(defconst *hr-auth* "AQ==")

(defund hr-start ()
  (declare (xargs :guard t))
  (let ((st (h-init *ci-context* "sek" #x13 "ssk" 41 *ci-client* "csk" *ci-csk*
                    "cak" (ci-a-public :s384 #x1d) nil nil (cons 3 6))))
    (h-grant st *hr-auth* *ci-client* "opaque" nil :enroll 500)))

; The two sends have distinct nonces, IVs and ephemeral scalars. No
; registration authorization appears in the evaluate request.
(defund hr-data (n cont)
  (declare (xargs :guard t))
  (if (equal n 9)
      "{\"protocol\":\"opaque\",\"state\":\"evaluate\",\"p_data\":\"BA==\"}"
    (concatenate 'string
      "{\"protocol\":\"opaque\",\"state\":\"finalize\",\"p_data\":{\"record\":"
      (h-quote *hc-record*) ",\"continuation\":" (h-quote cont)
      "},\"authorization\":" (h-quote *hr-auth*) "}")))

(defund hr-wire (n cont)
  (declare (xargs :guard t :guard-hints (("Goal" :in-theory (enable hc-time)))))
  (let* ((scalar (+ 100 (nfix n))) (header (hc-header :1fa scalar nil))
         (digest (ci-bind-exec (wp-print (list header "" "" "" ""))))
         (payload (concatenate 'string
                    "{\"ver\":\"1.0\",\"iat\":" (str::natstr (hc-time n))
                    ",\"nonce\":" (h-quote (hc-nonce n))
                    ",\"jwe_hash\":" (h-quote digest)
                    ",\"type\":\"2fa_registration\",\"data\":" (hr-data n cont) "}"))
         (inner (ci-jws-exec :csk "ES384" 37 *ci-jreq* payload))
         (key (ci-a-cek :s384 :request scalar (ci-a-public :s384 #x13)
                        (ci-bytes *ci-client*) (ci-bytes *ci-context*))))
    (ci-wrap-exec key (hc-iv n) header inner)))

(defund hr-obs (n wire)
  (declare (xargs :guard t))
  (let ((e (if (equal n 9)
               (h-evidence wire (hc-time n) :offer *hr-id*
                           (list (cons :independent t) (cons :new-gen *hr-gen*)
                                 (cons :response *hc-offer*) (cons :continuation *hr-cont*)))
             (h-evidence wire (hc-time n) :record *hr-id*
                         (list (cons :valid t) (cons :record *hc-record*)
                               (cons :continuation *hr-cont*))))))
    (h-observe *ci-client* :1fa nil (hc-iv (+ 20 (nfix n))) (+ 200 (nfix n)) e)))

; Resolve the reply using only client-held keys and the expected send.
(defund hr-response (n reply)
  (declare (xargs :guard t))
  (let* ((phase (if (equal n 9) "evaluate" "finalize"))
         (cfg (wp-config :response :1fa "2fa_registration" "opaque" phase
                         *ci-client* *ci-context* "cak" "P-384" "ssk" "ES384"
                         nil (hc-nonce n) nil nil))
         (out (ci-process :pending n cfg :ssk *ci-ssk* #x1d reply nil))
         (view (wp-at 3 (wp-at 1 out))))
    (and (eq (wp-at 0 out) :parsed) (eq (wp-at 0 view) :success)
         (wp-get "p_data" (wp-at 10 view)))))

(defconst *hr-first* (hr-wire 9 nil))

(assert-event
 (let* ((st (hr-start)) (obs (hr-obs 9 *hr-first*))
        (req (h-read st *hr-first* (hc-time 9) obs)))
   (and (stringp *hr-first*) (h-state-p st)
        (not (h-row :slots *hr-slot* st))
        (equal (h-get :svc req) "2fa_registration")
        (equal (h-get :phase req) "evaluate")
        (not (wp-get "authorization" (h-get :data req)))
        (not (h-authority-error st req (hc-time 9) :enroll-offer)))))

(defund hr-marked (n st)
  (declare (xargs :guard t :guard-hints (("Goal" :in-theory (enable hc-time)))))
  (equal (h-row :replay (list *ci-context* *ci-client* (hc-nonce n)) st)
         (+ (hc-time n) 60)))

(defund hr-offered (st data)
  (declare (xargs :guard t))
  (let ((run (h-row :runs (h-run-id *ci-client* "opaque" "2fa_registration") st)))
    (and (h-state-p st) (hr-marked 9 st)
         (equal (h-get :id run) *hr-id*)
         (not (h-get :gen run))
         (equal (h-get :new-gen run) *hr-gen*)
         (h-row :used-gens *hr-gen* st)
         (not (h-get :sessions st)) (not (h-get :install st))
         (not (h-row :slots *hr-slot* st))
         (not (h-row :spent *hr-auth* st))
         (equal (h-row :policy *hr-slot* st) (h-initial))
         (equal (ci-bytes (wp-binary (wp-get "response" data))) *hc-offer*)
         (equal (wp-get "continuation" data) *hr-cont*)
         (equal (h-get :continuation run) (wp-get "continuation" data)))))

(defund hr-installed (post)
  (declare (xargs :guard t))
  (and (h-state-p post) (hr-marked 9 post) (hr-marked 10 post)
       (not (h-get :sessions post)) (not (h-get :runs post))
       (not (h-row :grants *hr-auth* post))
       (equal (h-row :spent *hr-auth* post) t)
       (equal (h-row :slots *hr-slot* post) (h-slot *hr-gen* *hc-record*))
       (equal (h-get :install post)
              (list *ci-client* "opaque" nil *hr-gen* *hc-record*))
       (equal (h-row :policy *hr-slot* post) (h-initial))))

(defund hr-refused (pre wire obs)
  (declare (xargs :guard t))
  (let* ((result (h-handle pre wire (hc-time 10) obs))
         (post (wp-at 0 result)))
    (and (eq (wp-at 1 result) :registration)
         (h-state-p post) (hr-marked 10 post)
         (equal (h-get :slots post) (h-get :slots pre))
         (equal (h-get :grants post) (h-get :grants pre))
         (equal (h-get :spent post) (h-get :spent pre))
         (not (h-get :install post)) (not (h-get :sessions post)))))

;; Each branch below starts just after the same authenticated offer.
;; All finalize receipts carry the same bytes and matched record evidence.
;; Only the authorization snapshot changes. The expiry boundary is strict.
(assert-event
 (let* ((first (h-handle (hr-start) *hr-first* (hc-time 9) (hr-obs 9 *hr-first*)))
        (pre (wp-at 0 first)) (offer (hr-response 9 (wp-at 1 first)))
        (wire (hr-wire 10 (wp-get "continuation" offer)))
        (obs (hr-obs 10 wire))
        (last (h-handle pre wire (hc-time 10) obs))
        (expired (h-grant pre *hr-auth* *ci-client* "opaque" nil :enroll (hc-time 10)))
        (spent (h-store :spent *hr-auth* t pre))
        (stale (h-grant pre *hr-auth* *ci-client* "opaque" (repeat 32 92) :enroll 500))
        (occupied (h-store :slots *hr-slot* (h-slot (repeat 32 93) "existing") pre)))
   (and (hr-offered pre offer)
        (stringp wire)
        (hr-installed (wp-at 0 last))
        (eq (hr-response 10 (wp-at 1 last)) :null)
        (hr-refused expired wire obs)
        (hr-refused spent wire obs)
        (hr-refused stale wire obs)
        (hr-refused occupied wire obs))))
