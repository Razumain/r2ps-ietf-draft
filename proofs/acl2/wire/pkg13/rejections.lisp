;; Negative controls and spelling preservation on full compact inputs.
(in-package "ACL2")
(include-book "exchanges")

(defun wp-refuses (cfg i why)
  (let ((w (wp-wire cfg)))
    (and (not (wp-alpha cfg w i))
         (equal (wp-simulate cfg w i) (list :reject why :unchanged)))))

(defun wp-bad-data (cfg text why)
  (wp-refuses cfg (wp-from-data cfg text) why))

(defun wp-extras (cfg extra nonce digest)
  (wp-sample-inner cfg
                   (wp-body cfg (if (eq (wp-dir cfg) :request) *wp-example* *wp-denied*)
                            extra digest nonce)))

(defconst *wp-digest* (r2ps-jwe-hash *wp-h-outer-2*))

(assert-event
 (and (wp-refuses *wp-c* (wp-extras *wp-c* "" "AQ==" *wp-digest*) :nonce)
      (wp-refuses *wp-s* (wp-extras *wp-s* "" "EBESExQVFhcYGRobHB0eHw==" *wp-digest*)
                  :nonce-echo)
      (wp-refuses *wp-c* (wp-extras *wp-c* "" *wp-echo* (r2ps-jwe-hash *wp-h-outer-1*))
                  :header-digest)
      (wp-refuses *wp-s* (wp-extras *wp-s* "" *wp-echo* (r2ps-jwe-hash *wp-h-outer-1*))
                  :header-digest)
      (wp-refuses *wp-s* (wp-extras *wp-s* ",\"type\":\"private\"" *wp-echo* *wp-digest*)
                  :response-fields)
      (wp-refuses *wp-c* (wp-extras *wp-c* ",\"extra\":1" *wp-echo* *wp-digest*)
                  :request-fields)))

(assert-event
 (and (wp-alpha *wp-c* *wp-h-outer-2*
                (wp-extras *wp-c*
                           ",\"compliance_token\":\"t\",\"compliance_token_type\":\"x\",\"compliance_proof\":\"p\""
                           *wp-echo* *wp-digest*))
      (wp-refuses *wp-c* (wp-extras *wp-c* ",\"compliance_proof\":\"p\"" *wp-echo* *wp-digest*)
                  :compliance)
      (wp-refuses *wp-s* (wp-extras *wp-s* ",\"compliance_token\":\"t\"" *wp-echo* *wp-digest*)
                  :response-fields)))

;; Gap 9, escaped aliases and nested objects inside an array.
(assert-event
 (and (wp-refuses *wp-c* (wp-extras *wp-c* ",\"\\u0076er\":\"1.0\"" *wp-echo* *wp-digest*)
                  :payload-object)
      (wp-bad-data *wp-c* "{\"value\":\"a\",\"valu\\u0065\":\"b\"}" :payload-object)
      (wp-bad-data *wp-c* "{\"value\":[{\"k\":1,\"\\u006b\":2}]}" :payload-object)
      (wp-refuses *wp-c* (wp-sample-inner *wp-c* "{} xx") :payload-object)))

;; Same decoded JSON, distinct signed octets. Neither printer normalizes.
(assert-event
 (let* ((a (wp-from-data *wp-c* *wp-example*))
        (b (wp-from-data *wp-c* " { \"value\" : \"\\u0061\" } "))
        (m (wp-alpha *wp-c* *wp-h-outer-2* a))
        (n (wp-alpha *wp-c* *wp-h-outer-2* b)))
   (and m n (equal (wp-at 3 m) (wp-at 3 n)) (not (equal m n))
        (not (equal (r2ps-jws-signing-input a) (r2ps-jws-signing-input b)))
        (equal (cadr (wp-gamma m)) a) (equal (cadr (wp-gamma n)) b))))

(defconst *wp-start* (wp-fixture :request "create_session" "fido2" "challenge"))
(defconst *wp-final* (wp-fixture :response "create_session" "opaque" "finalize"))
(defconst *wp-reg* (wp-fixture :request "2fa_registration" "opaque" "finalize"))
(defconst *wp-up* (wp-fixture :request "2fa_update" "fido2" "challenge"))

(assert-event
 (and (wp-bad-data *wp-start* "{\"protocol\":\"fido2\",\"state\":\"challenge\"}" :p-data-missing)
      (wp-bad-data *wp-start* "{\"protocol\":\"fido2\",\"state\":\"challenge\",\"p_data\":{}}"
                   :p-data-null-required)
      (wp-bad-data *wp-up* "{\"protocol\":\"fido2\",\"state\":\"challenge\",\"p_data\":\"null\"}"
                   :p-data-null-required)
      (wp-bad-data *wp-up*
                   "{\"protocol\":\"fido2\",\"state\":\"challenge\",\"p_data\":null,\"authorization\":\"AQ==\"}"
                   :request-parameters)
      (wp-bad-data *wp-reg* "{\"protocol\":\"opaque\",\"state\":\"finalize\",\"p_data\":null}"
                   :missing-authorization)
      (wp-bad-data *wp-start* "{\"protocol\":\"opaque\",\"state\":\"challenge\",\"p_data\":null}"
                   :protocol)
      (wp-bad-data *wp-start* "{\"protocol\":\"fido2\",\"state\":\"finalize\",\"p_data\":null}"
                   :phase)))

(assert-event
 (and (wp-bad-data *wp-final* "{\"success\":false,\"p_data\":null}" :failure-members)
      (wp-bad-data *wp-final* "{\"success\":false,\"session_id\":\"new\"}" :failure-members)
      (wp-bad-data *wp-final* "{\"success\":\"false\"}" :success-flag)
      (wp-bad-data *wp-final* "{\"success\":true,\"p_data\":null}" :session-id)
      (wp-bad-data *wp-final* "{\"success\":true,\"p_data\":null,\"session_id\":\"old\"}"
                   :session-changed)
      (wp-bad-data *wp-final* "{\"success\":true,\"p_data\":null,\"session_id\":\"new\"}"
                   :task-confirmation)
      (wp-bad-data *wp-final*
                   "{\"success\":true,\"p_data\":null,\"session_id\":\"new\",\"task\":\"read\"}"
                   :expiration)))

;; Total even outside the byte and configuration domains.
(assert-event
 (and (equal (wp-receive 7 nil '(x . y) 12 nil 'bad 3) '(:reject :configuration 7))
      (equal (wp-receive 9 'run *wp-c* nil nil nil nil) '(:reject :jwe-framing 9))
      (wp-refuses *wp-c* 8 :jws-framing)
      (equal (wp-envelope-error (update-nth 1 :1fa *wp-up*) *wp-h-outer-1*) :configuration)))

(defconst *wp-get-cfg* (wp-fixture :request "create_session" "fido2" "finalize"))
(defconst *wp-get-inner*
  (wp-from-data *wp-get-cfg*
                (concatenate 'string "{\"protocol\":\"fido2\",\"state\":\"finalize\",\"p_data\":"
                             *wp-p-login-assertion* "}")))

(assert-event
 (let* ((cfg *wp-get-cfg*) (w *wp-h-outer-1*) (i *wp-get-inner*)
        (o (wp-opened :run cfg w i)) (s (wp-signed :run cfg w i))
        (v (wp-verified :run cfg w i)))
   (and (equal (wp-at 4 (wp-verifier-input cfg i)) (ascii '(2)))
        (equal (wp-receive 1 :run cfg w nil s v) '(:reject :opening 1))
        (equal (wp-receive 1 :run cfg w o (wp-signed :run cfg w "other") v)
               '(:reject :signature 1))
        (equal (wp-receive 1 :run cfg w o s nil) '(:reject :webauthn 1))
        (equal (wp-receive 1 :run cfg w o s (wp-verified :other cfg w i))
               '(:reject :webauthn 1))
        (equal (wp-receive 1 :run cfg w o s (update-nth 0 :webauthn-v0 v))
               '(:reject :webauthn 1))
        (equal (car (wp-receive 1 :run cfg w o s v)) :parsed))))

;; Build directly from lexical and binary components, then parse.
(assert-event
 (let* ((text (wp-body *wp-c* *wp-example* "" *wp-digest* *wp-echo*))
        (m (wp-construct *wp-c* *wp-h-direct* (wp-h-test-zeros 12) "c"
                         (wp-h-test-zeros 16) *wp-h-request* text (wp-h-test-zeros 64))))
   (and m (equal (wp-gamma m) (list *wp-h-outer-2* (wp-sample-inner *wp-c* text)))
        (equal (wp-alpha *wp-c* (car (wp-gamma m)) (cadr (wp-gamma m))) m)
        (not (wp-message-p *wp-c* (update-nth 3 nil m))))))
