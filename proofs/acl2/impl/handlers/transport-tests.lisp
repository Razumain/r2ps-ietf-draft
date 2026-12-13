;; Reuse the public W7.1 fixtures. Exercise B0-B5 and T only.
;; The OPAQUE placeholder in *ci-w1* is not a protocol proof.
(in-package "ACL2")
(include-book "transport")
(include-book "../crypto/messages")

(defconst *h-t-reg*
  (list (cons :active t) (cons :csk-id "csk") (cons :csk *ci-csk*)
        (cons :cak-id "cak") (cons :cak (ci-a-public :s384 #x1d))))

(defconst *h-t-session*
  (list (cons :status :live) (cons :ctx *ci-context*) (cons :version 1)
        (cons :expires 70) (cons :binding *h-t-reg*)
        (cons :key *ci-k2*) (cons :client *ci-client*) (cons :csk-id "csk")))

(defconst *h-t-st*
  (list (cons :ctx *ci-context*) (cons :version 1)
        (cons :regs (list (cons *ci-client* *h-t-reg*)))
        (cons :sek-id "sek") (cons :sek #x13)
        (cons :ssk-id "ssk") (cons :ssk 41)
        (cons :sessions (list (cons "sid-01" *h-t-session*)))))

(defconst *h-t-obs1*
  (list (cons :client *ci-client*) (cons :mode :1fa) (cons :sid nil)
        (cons :iv *ci-ivr*) (cons :ephemeral #x17)))
(defconst *h-t-obs2*
  (list (cons :client *ci-client*) (cons :mode :2fa) (cons :sid "sid-01")
        (cons :iv '(36 37 38 39 40 41 42 43 44 45 46 47))))

(defconst *h-t-req1* (h-read *h-t-st* *ci-w1* 42 *h-t-obs1*))
(defconst *h-t-req2* (h-read *h-t-st* *ci-w2* 42 *h-t-obs2*))

(assert-event
 (and (consp *h-t-req1*) (equal (h-get :inner *h-t-req1*) *ci-j1*)
      (equal (h-get :nonce *h-t-req1*) *ci-nonce*)
      (equal (h-get :svc *h-t-req1*) "create_session")
      (equal (h-get :mech *h-t-req1*) "opaque")
      (equal (h-get :phase *h-t-req1*) "evaluate")
      (consp *h-t-req2*) (equal (h-get :inner *h-t-req2*) *ci-j2*)
      (equal (h-get :sid *h-t-req2*) "sid-01")
      (equal (h-get :svc *h-t-req2*) "private")
      (equal (wp-get "value" (h-get :data *h-t-req2*)) "example")))

;; Same draws and time must reproduce all five original response segments.
(assert-event
 (equal (h-send *h-t-st* *h-t-req1* 42 *h-t-obs1*
                "{\"success\":true,\"session_id\":\"sid-01\",\"p_data\":\"Ag==\"}")
        *ci-wr*))

;; Protect a service refusal with the request's original direct key.
(assert-event
 (let* ((wire (h-send *h-t-st* *h-t-req2* 43 *h-t-obs2* "{\"success\":false}"))
        (inner (ci-decrypt-exec *ci-k2* wire))
        (nonce (h-get :nonce *h-t-req2*))
        (cfg (wp-config :response :2fa "private" nil nil *ci-client* *ci-context*
                        "sid-01" nil "ssk" "ES384" nil nonce nil nil)))
   (and (stringp wire) (stringp inner)
        (ci-verify-inner cfg :ssk *ci-ssk* inner)
        (not (wp-error cfg wire inner))
        (equal (wp-get "data" (wp-payload inner)) *wp-failure*))))

(assert-event
 (and (equal (h-read *h-t-st* *ci-w2* 70 *h-t-obs2*) :authority)
      (equal (h-read *h-t-st* *ci-w2* 71 *h-t-obs2*) :authority)
      (equal (h-read (h-store :sessions "sid-01"
                              (h-put :status :retired *h-t-session*) *h-t-st*)
                     *ci-w2* 42 *h-t-obs2*) :authority)
      (equal (h-read *h-t-st* "bad-frame" 42 *h-t-obs1*) :jwe-framing)
      (equal (h-read *h-t-st* *ci-w2* 42 (h-put :sid "absent" *h-t-obs2*))
             :session-binding)
      (equal (h-read *h-t-st* *ci-w2* 42 (cons (cons :mode :2fa) *h-t-obs2*))
             :configuration)
      (not (h-send *h-t-st* *h-t-req2* 43 *h-t-obs2* "[]"))))
