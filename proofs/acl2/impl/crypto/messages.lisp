;; W2.5 gives derivation examples, not JOSE packets. Complete those
;; public S384 inputs locally with test-only CSK/SSK scalars 37 and 41,
;; distinct 12-byte IVs, fixture nonces, headers, payloads and selectors.
;; No live credentials. No claim that the OPAQUE placeholder is a KE1.
(in-package "ACL2")
(include-book "route")
(include-book "../../wire/pkg14/appendix-s384")

(defconst *ci-client* (ci-text *w66-s384-cid*))
(defconst *ci-context* (ci-text *w66-s384-ctx*))
(defconst *ci-csk* (ci-j-public-exec :csk "ES384" 37))
(defconst *ci-ssk* (ci-j-public-exec :ssk "ES384" 41))
(defconst *ci-nonce* "AAECAwQFBgcICQoLDA0ODw==")
(defconst *ci-iv1* '(0 1 2 3 4 5 6 7 8 9 10 11))
(defconst *ci-ivr* '(12 13 14 15 16 17 18 19 20 21 22 23))
(defconst *ci-iv2* '(24 25 26 27 28 29 30 31 32 33 34 35))

(defconst *ci-cfg1*
  (wp-config :request :1fa "create_session" "opaque" "evaluate"
             *ci-client* *ci-context* "sek" "P-384" "csk" "ES384" nil nil nil nil))
(defconst *ci-cfgr*
  (wp-config :response :1fa "create_session" "opaque" "evaluate"
             *ci-client* *ci-context* "cak" "P-384" "ssk" "ES384" nil *ci-nonce* nil nil))
(defconst *ci-cfg2*
  (wp-config :request :2fa "private" nil nil
             *ci-client* *ci-context* "sid-01" nil "csk" "ES384" nil nil nil nil))

(defun ci-test-1fa (p kid u v)
  (concatenate 'string
    "{\"typ\":\"r2ps-1fa\",\"cty\":\"jose\",\"alg\":\"ECDH-ES\",\"enc\":\"A256GCM\","
    "\"kid\":\"" kid "\",\"apu\":\"" u "\",\"apv\":\"" v "\","
    "\"epk\":{\"kty\":\"EC\",\"crv\":\"P-384\",\"x\":\""
    (r2ps-base64url-encode (ci-text (unpackbv 48 8 (car p)))) "\",\"y\":\""
    (r2ps-base64url-encode (ci-text (unpackbv 48 8 (cdr p)))) "\"}}"))

(defconst *ci-h1* (ci-test-1fa (ci-a-public :s384 #x11) "sek" "YzE" "Y2Fmw6k"))
(defconst *ci-hr* (ci-test-1fa (ci-a-public :s384 #x17) "cak" "Y2Fmw6k" "YzE"))
(defconst *ci-h2*
  "{\"typ\":\"r2ps-2fa\",\"alg\":\"dir\",\"enc\":\"A256GCM\",\"cty\":\"jose\",\"kid\":\"sid-01\"}")
(defconst *ci-jreq* "{\"typ\":\"r2ps-request+jws\",\"alg\":\"ES384\",\"kid\":\"csk\"}")
(defconst *ci-jrsp* "{\"typ\":\"r2ps-response+jws\",\"alg\":\"ES384\",\"kid\":\"ssk\"}")

;; Claim binds only the first segment. The recipient checks the actual
;; wire, not this sender-side placeholder.
(defun ci-test-body (header nonce fields)
  (concatenate 'string "{\"ver\":\"1.0\",\"iat\":42,\"nonce\":\"" nonce
               "\",\"jwe_hash\":\"" (ci-bind-exec (wp-print (list header "" "" "" "")))
               "\"," fields "}"))

(defconst *ci-req-data*
  "\"type\":\"create_session\",\"data\":{\"protocol\":\"opaque\",\"state\":\"evaluate\",\"p_data\":\"AQ==\"}")
(defconst *ci-private-data* "\"type\":\"private\",\"data\":{\"value\":\"example\"}")
(defconst *ci-b1* (ci-test-body *ci-h1* *ci-nonce* *ci-req-data*))
(defconst *ci-br* (ci-test-body *ci-hr* *ci-nonce*
                      "\"data\":{\"success\":true,\"session_id\":\"sid-01\",\"p_data\":\"Ag==\"}"))
(defconst *ci-b2* (ci-test-body *ci-h2* "EBESExQVFhcYGRobHB0eHw==" *ci-private-data*))
(defconst *ci-j1* (ci-jws-exec :csk "ES384" 37 *ci-jreq* *ci-b1*))
(defconst *ci-jr* (ci-jws-exec :ssk "ES384" 41 *ci-jrsp* *ci-br*))
(defconst *ci-j2* (ci-jws-exec :csk "ES384" 37 *ci-jreq* *ci-b2*))

(defconst *ci-k1* (ci-a-cek :s384 :request #x11 (ci-a-public :s384 #x13)
                            *w66-s384-cid* *w66-s384-ctx*))
(defconst *ci-kr* (ci-a-cek :s384 :response #x17 (ci-a-public :s384 #x1d)
                            *w66-s384-cid* *w66-s384-ctx*))
(defconst *ci-k2* (ci-d-opaque-exec :s384 *w66-s384-session* *w66-s384-salt*
                                    *w66-s384-ctx* *w66-s384-cid* (ci-bytes "sid-01")))

;; Equality to the independently pinned W2.5 derivations, which have
;; literal expected bytes in pkg14. No synthetic CEK bypass.
(assert-event
 (and (equal *ci-k1* (r2ps-jose-a256gcm-key *w66-s384-request-z*
                                            *w66-s384-cid* *w66-s384-ctx*))
      (equal *ci-kr* (r2ps-jose-a256gcm-key *w66-s384-response-z*
                                            *w66-s384-ctx* *w66-s384-cid*))
      (equal *ci-k2* (r2ps-hkdf-expand :sha384 *w66-s384-opaque-prk*
                                       *w66-s384-opaque-info* 32))))

(defconst *ci-w1* (ci-wrap-exec *ci-k1* *ci-iv1* *ci-h1* *ci-j1*))
(defconst *ci-wr* (ci-wrap-exec *ci-kr* *ci-ivr* *ci-hr* *ci-jr*))
(defconst *ci-w2* (ci-wrap-exec *ci-k2* *ci-iv2* *ci-h2* *ci-j2*))

(defun ci-test-trip (cfg role pk material wire expected-key inner payload)
  (let* ((out (ci-process :prior :test cfg role pk material wire nil))
         (m (cadr out)))
    (and (stringp wire) (stringp inner)
         (equal (ci-resolve cfg material wire) expected-key)
         (equal (car out) :parsed) (equal (caddr out) :prior)
         (wp-message-p cfg m) (equal (wp-gamma m) (list wire inner))
         (equal (wp-payload-text inner) payload)
         (equal (wp-at 11 (wp-at 3 m)) (r2ps-read-json payload)))))

(assert-event (ci-test-trip *ci-cfg1* :csk *ci-csk* #x13 *ci-w1* *ci-k1* *ci-j1* *ci-b1*))
(assert-event (ci-test-trip *ci-cfgr* :ssk *ci-ssk* #x1d *ci-wr* *ci-kr* *ci-jr* *ci-br*))
(assert-event (ci-test-trip *ci-cfg2* :csk *ci-csk* *ci-k2* *ci-w2* *ci-k2* *ci-j2* *ci-b2*))
