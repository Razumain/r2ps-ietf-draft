;; Syntax-only exchanges using the five draft templates in pdata-tests.
;; Dummy JOSE values and simulated trusted observations for parser testing.
(in-package "ACL2")
(include-book "../pkg12/receive")
(include-book "../pkg12/facts")
(include-book "../pkg11/header-tests")
(include-book "../pkg11/pdata-tests")

(defconst *wp-echo* "AAECAwQFBgcICQoLDA0ODw==")
(defconst *wp-reply* "{\"kid\":\"ssk\",\"alg\":\"ES384\",\"typ\":\"r2ps-response+jws\"}")
(defconst *wp-one-reply* (wp-h-test-agreement "cak" *wp-h-point* "Y2Fmw6k" "YzE"))
(defconst *wp-denied* "{\"success\":false}")

(defun wp-fixture (dir svc mech phase)
  (let ((req (eq dir :request))
        (direct (or (equal svc "private") (equal svc "2fa_update"))))
    (wp-config dir (if direct :2fa :1fa) svc mech phase "c1" *wp-h-context*
               (if direct "sid" (if req "sek" "cak")) "P-256"
               (if req "csk" "ssk") (if req "ES256" "ES384") "P-256"
               (and (not req) *wp-echo*) "new" "read")))

(defun wp-wire (cfg)
  (cond ((eq (wp-mode cfg) :2fa) *wp-h-outer-2*)
        ((eq (wp-dir cfg) :request) *wp-h-outer-1*)
        (t *wp-one-reply*)))

(defun wp-body (cfg data extra digest nonce)
  (concatenate 'string
    "{\"ver\":\"1.0\",\"iat\":12,\"nonce\":\"" nonce "\",\"jwe_hash\":\""
    digest "\",\"data\":" data
    (if (eq (wp-dir cfg) :request)
        (concatenate 'string ",\"type\":\"" (wp-svc cfg) "\"") "")
    extra "}"))

(defun wp-sample-inner (cfg text)
  (if (eq (wp-dir cfg) :request)
      (wp-h-test-jws *wp-h-request* text 64)
    (wp-h-test-jws *wp-reply* text 96)))

(defun wp-from-data (cfg data)
  (wp-sample-inner cfg (wp-body cfg data "" (r2ps-jwe-hash (wp-wire cfg)) *wp-echo*)))

(defun wp-simulate (cfg w i)
  (wp-receive :unchanged :run cfg w (wp-opened :run cfg w i)
              (wp-signed :run cfg w i) (wp-verified :run cfg w i)))

(defun wp-try (cfg data tag)
  (let* ((w (wp-wire cfg)) (i (wp-from-data cfg data))
         (out (wp-simulate cfg w i)) (m (cadr out)))
    (and (equal (car out) :parsed) (equal (caddr out) :unchanged)
         (equal (wp-at 0 (wp-at 3 m)) tag)
         (wp-message-p cfg m)
         (equal (wp-gamma m) (list w i))
         (equal (wp-alpha cfg (car (wp-gamma m)) (cadr (wp-gamma m))) m))))

(defun wp-exchange (svc mech phase req options resp results)
  (let ((c (wp-fixture :request svc mech phase))
        (s (wp-fixture :response svc mech phase)))
    (and (wp-try c (concatenate 'string "{\"protocol\":\"" mech
                                "\",\"state\":\"" phase "\",\"p_data\":" req options "}")
                 :request)
         (wp-try s (concatenate 'string "{\"success\":true,\"p_data\":" resp results "}")
                 :success)
         (wp-try s *wp-denied* :refusal))))

(assert-event
 (wp-exchange "create_session" "opaque" "evaluate"
              "\"AQ==\"" ",\"task\":\"read\",\"session_duration\":30"
              "\"Ag==\"" ",\"session_id\":\"new\""))

(assert-event
 (wp-exchange "create_session" "opaque" "finalize"
              "\"Aw==\"" ""
              "null" ",\"session_id\":\"new\",\"session_expiration_time\":42,\"task\":\"read\""))

(assert-event
 (wp-exchange "create_session" "fido2" "challenge"
              "null" ",\"task\":\"read\",\"session_duration\":30"
              *wp-p-login-challenge* ",\"session_id\":\"new\""))

(assert-event
 (wp-exchange "create_session" "fido2" "finalize"
              *wp-p-login-assertion* ""
              *wp-p-login-reply* ",\"session_id\":\"new\",\"session_expiration_time\":42,\"task\":\"read\""))

(assert-event
 (wp-exchange "2fa_registration" "opaque" "evaluate"
              "\"BA==\"" ""
              *wp-p-offer* ""))

(assert-event
 (wp-exchange "2fa_registration" "opaque" "finalize"
              *wp-p-record* ",\"authorization\":\"Ag==\",\"authorization_type\":\"otp\""
              "null" ""))

(assert-event
 (wp-exchange "2fa_registration" "fido2" "challenge"
              "null" ""
              *wp-p-creation-challenge* ""))

(assert-event
 (wp-exchange "2fa_registration" "fido2" "finalize"
              *wp-p-creation-request* ",\"authorization\":\"Ag==\",\"authorization_type\":\"otp\""
              "null" ""))

(assert-event
 (wp-exchange "2fa_update" "opaque" "evaluate"
              "\"BA==\"" ""
              *wp-p-offer* ""))

(assert-event
 (wp-exchange "2fa_update" "opaque" "finalize"
              *wp-p-record* ""
              "null" ""))

(assert-event
 (wp-exchange "2fa_update" "fido2" "challenge"
              "null" ""
              *wp-p-creation-challenge* ""))

(assert-event
 (wp-exchange "2fa_update" "fido2" "finalize"
              *wp-p-creation-request* ""
              "null" ""))

(defconst *wp-c* (wp-fixture :request "private" nil nil))
(defconst *wp-s* (wp-fixture :response "private" nil nil))
(defconst *wp-example* "{\"value\":\"a\"}")
(assert-event
 (and (wp-try *wp-c* *wp-example* :request)
      (wp-try *wp-s* "{\"success\":true,\"value\":\"b\"}" :success)
      (wp-try *wp-s* *wp-denied* :refusal)))
