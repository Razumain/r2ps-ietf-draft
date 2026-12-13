;; W7.4. One S384 registration, login with task "sign", private
;; operation and verified result. All actors and draws are public test
;; fixtures. The two provider views are projections of the same trace.
;; WebAuthn and service outcomes are observations as in W7.3.
(in-package "ACL2")
(include-book "witness")
(include-book "agreement")

(defconst *rs-sid* "fido2-sign")
(defconst *rs-clock* '((74 . 0) (75 . 1) (80 . 4)))

;; Reuse both W7.3 registration messages and its assertion body.
;; The login offer requests signing, and the final private operation
;; has its own nonce, signed time and fresh IV.
(defun rs-wire (n prior)
  (case n
    ((31 32) (wp-at 1 (hfc-send n prior)))
    (33 (let* ((header (hc-header :1fa 133 nil))
               (data (concatenate 'string
                       "{\"protocol\":\"fido2\",\"state\":\"challenge\",\"p_data\":null,"
                       "\"task\":\"sign\",\"session_duration\":120}"))
               (body (hc-payload 33 header data))
               (inner (ci-jws-exec :csk "ES384" 37 *ci-jreq* body))
               (key (ci-a-cek :s384 :request 133 (ci-a-public :s384 #x13)
                              (ci-bytes *ci-client*) (ci-bytes *ci-context*))))
          (and (hfc-ready 33 prior) (ci-wrap-exec key (hc-iv 33) header inner))))
    (34 (and (eq (h-get :state prior) :authenticating)
             (equal (h-get :task prior) "sign") (hfc-wire 34 prior)))
    (39 (let* ((header (hc-header :2fa nil (h-get :sid prior)))
               (hash (ci-bind-exec (wp-print (list header "" "" "" ""))))
               (body (concatenate 'string
                       "{\"ver\":\"1.0\",\"iat\":" (str::natstr (hc-time 39))
                       ",\"nonce\":" (h-quote (hc-nonce 39))
                       ",\"jwe_hash\":" (h-quote hash)
                       ",\"type\":\"private\",\"data\":" (hc-data 3 prior) "}"))
               (inner (ci-jws-exec :csk "ES384" 37 *ci-jreq* body)))
          (and (eq (h-get :state prior) :established)
               (equal (h-get :task prior) "sign")
               (h-future (hc-time 39) (h-get :expires prior))
               (ci-wrap-exec (h-get :key prior) (hc-iv 39) header inner))))
    (otherwise nil)))

(defun rs-observation (n prior wire)
  (case n
    (33 (h-observe *ci-client* :1fa nil (hc-iv 53) 233
          (h-evidence wire (hc-time 33) :challenge *hfd-login-id*
            (list (cons :challenge *hfd-login*) (cons :sid *rs-sid*)
                  (cons :token *hfd-token*)))))
    (39 (h-observe *ci-client* :2fa (h-get :sid prior) (hc-iv 59) nil
          (h-evidence wire (hc-time 39) :sign (h-get :sid prior)
                      (list (cons :result *hc-result*)))))
    (otherwise (r-fd-obs n prior wire))))

(defun rs-config (n prior)
  (if (equal n 39)
      (wp-config :response :2fa "private" nil nil *ci-client* *ci-context*
                 (h-get :sid prior) nil "ssk" "ES384" nil (hc-nonce n)
                 (h-get :sid prior) "sign")
    (hfc-config n prior)))

(defun rs-receive (n prior reply)
  (let* ((cfg (rs-config n prior)) (now (hc-time n))
         (material (if (equal n 39) (h-get :key prior) #x1d))
         (pending (list (cons :pending n) (cons :cfg cfg) (cons :prior prior)
                        (cons :deadline (+ 30 now))))
         (out (ci-process pending n cfg :ssk *ci-ssk* material reply nil))
         (view (wp-at 3 (wp-at 1 out))) (data (wp-at 10 view)) (p (wp-get "p_data" data)))
    (and (eq (wp-at 0 out) :parsed) (eq (wp-at 0 view) :success)
         (case n
           (33 (and (wp-p-challenge (wp-get "challenge" p))
                    (equal (wp-get "user_verification" p) "required")
                    (wp-p-text (wp-get "session_id" data)) (wp-p-text (wp-get "token" p))
                    (list (cons :state :authenticating) (cons :task "sign")
                          (cons :challenge (wp-get "challenge" p))
                          (cons :sid (wp-get "session_id" data))
                          (cons :token (wp-get "token" p)))))
           (39 (and (equal (wp-get "value" data) *hc-result*)
                    (list (cons :delivered (wp-get "value" data)))))
           (otherwise (hfc-success n prior cfg data now))))))

;; Compare the independently derived client CEK to the *actual* live
;; session immediately before the private request. Never take the
;; client's key from the server state.
(defun rs-ready (st client)
  (let ((session (h-row :sessions *rs-sid* st)))
    (and (eq (h-get :state client) :established)
         (equal (h-get :sid client) *rs-sid*)
         (equal (h-get :task client) "sign")
         (equal (h-get :task session) "sign")
         (eq (h-get :status session) :live)
         (equal (h-get :slot session) *hfd-slot*)
         (equal (h-get :gen session) *hfd-generation*)
         (equal (h-get :expires client) (h-get :expires session))
         (equal (len (h-get :key client)) 32)
         (equal (h-get :key client) (h-get :key session))
         (eq (h-get :status (h-row :challenges *hfd-login-id* st)) :consumed))))

(defun rs-loop (ns st prior xs)
  (if (atom ns) xs
    (let* ((n (car ns)) (wire (rs-wire n prior))
           (row (r-step st wire (hc-time n) (rs-observation n prior wire)))
           (next (rs-receive n prior (h-get :reply row))))
      (and (stringp wire) next
           (or (not (equal n 39))
               (and (rs-ready st prior)
                    (eq (h-get :op row) :sign)
                    (h-session-ok st (h-get :req row) (hc-time 39))
                    (equal (h-get :delivered next) *hc-result*)
                    (not (h-row :sessions *rs-sid* (h-get :post row)))))
           (rs-loop (cdr ns) (h-get :post row) next (r-append-step row xs))))))

(r-freeze *rs-signed* (rs-loop '(31 32 33 34 39) (hfd-init) nil nil))

;; Keep the execution of the attached policy separate from the
;; fixed-value theorem. Check the actual preconditions of the transfer.
(assert-event
 (let* ((row (cadar *rs-signed*)) (xs (cdr *rs-signed*))
        (ev (r-request :accept :c1 row *rs-clock*))
        (tr (r-accept-prefix "fido2" *ci-client* :c1 *rs-clock* row xs)))
   (and (equal (len *rs-signed*) 10)
        (equal *rs-signed* (cons (list :rx row) xs))
        (r-point (hfd-init) "fido2" *ci-client* :c1 *rs-clock* row xs)
        (sp-target ev tr))))

(defthm rs-symbolic
  (let* ((row (cadar *rs-signed*)) (xs (cdr *rs-signed*))
         (all (r-alpha "fido2" *ci-client* :c1 *rs-clock* *rs-signed*))
         (e (r-request :accept :c1 row *rs-clock*))
         (tr (r-accept-prefix "fido2" *ci-client* :c1 *rs-clock* row xs)))
    (and (r-coupled "fido2" *ci-client* :c1 *rs-clock* *rs-signed*)
         (r-accepted "fido2" *ci-client* :c1 row)
         (equal (len all) 6)
         (equal (len (sp-map all)) 1)
         (equal (cadr all) e) (equal (cddr all) tr)
         (sp-target e tr)
         (r-earlier "fido2" *ci-client* row xs)
         (r-corresponds e tr)
         (fp-valid :platform tr (r-calls :platform tr))
         (fp-valid :managed tr (r-calls :managed tr))
         (fp-agreement :platform e tr (r-calls :platform tr))
         (fp-agreement :managed e tr (r-calls :managed tr))
         (fp-server :platform e tr (r-calls :platform tr))
         (fp-server :managed e tr (r-calls :managed tr))))
  :rule-classes nil)

;; Instantiate the transfer itself at this signing receipt. The
;; checked r-point includes r-concrete from hfd-init. The two provider
;; profiles label the same occurrence, not two physical providers.
(defthm rs-transfer
  (let* ((row (cadar *rs-signed*)) (xs (cdr *rs-signed*))
         (ev (r-request :accept :c1 row *rs-clock*))
         (tr (r-accept-prefix "fido2" *ci-client* :c1 *rs-clock* row xs)))
    (implies (and (r-point (hfd-init) "fido2" *ci-client* :c1 *rs-clock* row xs)
                  (sp-target ev tr))
             (and (r-earlier "fido2" *ci-client* row xs)
                  (r-corresponds ev tr)
                  (fp-agreement :platform ev tr (r-calls :platform tr))
                  (fp-agreement :managed ev tr (r-calls :managed tr))
                  (fp-server :platform ev tr (r-calls :platform tr))
                  (fp-server :managed ev tr (r-calls :managed tr)))))
  :hints (("Goal"
           :in-theory (union-theories (theory 'minimal-theory) '((:executable-counterpart fp-profile)))
           :use ((:instance r-byte-g1a (initial (hfd-init)) (mech "fido2")
                            (client *ci-client*) (c :c1) (clock *rs-clock*)
                            (row (cadar *rs-signed*)) (xs (cdr *rs-signed*)))
                 (:instance r-mapped-agreement (initial (hfd-init)) (mech "fido2") (p :platform)
                            (client *ci-client*) (c :c1) (clock *rs-clock*)
                            (row (cadar *rs-signed*)) (xs (cdr *rs-signed*)))
                 (:instance r-mapped-agreement (initial (hfd-init)) (mech "fido2") (p :managed)
                            (client *ci-client*) (c :c1) (clock *rs-clock*)
                            (row (cadar *rs-signed*)) (xs (cdr *rs-signed*)))
                 (:instance r-fido-g1b-both (initial (hfd-init))
                            (client *ci-client*) (c :c1) (clock *rs-clock*)
                            (row (cadar *rs-signed*)) (xs (cdr *rs-signed*))))))
  :rule-classes nil)
