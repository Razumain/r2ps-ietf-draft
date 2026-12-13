;; W6.6 p_data fixtures. All examples check wire syntax only.
(in-package "ACL2")
(include-book "pdata")

;; Five D608-614, D626-637, D641-645, D686-690 and D694-700 JSON
;; examples from 0d6f046, minified with typed substitutions for the
;; angle-bracket metavariables. Login and creation challenges are the
;; octets 00..0f and 10..1f in hex. The token is "t:1" on both legs.
;; client_epub and server_epub use 04 followed by 64 copies of 01 and
;; 02 respectively, for the P-256 framing check. Other binary fields
;; are one-octet stand-ins 01..07 in printed order, standard base64.
;; These values carry no claim of randomness, point validity, or actual
;; WebAuthn, authenticator, server token or OPAQUE semantics.
(defconst *wp-p-login-challenge*
  "{\"challenge\":\"AAECAwQFBgcICQoLDA0ODw==\",\"token\":\"t:1\",\"user_verification\":\"required\"}")
(defconst *wp-p-login-assertion*
  "{\"token\":\"t:1\",\"assertion\":{\"client_epub\":\"BAEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQE=\",\"credential_id\":\"AQ==\",\"authenticator_data\":\"Ag==\",\"client_data\":\"Aw==\",\"signature\":\"BA==\"}}")
(defconst *wp-p-login-reply*
  "{\"server_epub\":\"BAICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgI=\"}")
(defconst *wp-p-creation-challenge*
  "{\"challenge\":\"EBESExQVFhcYGRobHB0eHw==\"}")
(defconst *wp-p-creation-request*
  "{\"credential_id\":\"BQ==\",\"attestation_object\":\"Bg==\",\"client_data\":\"Bw==\"}")

;; Local OPAQUE transport fixtures. KE1..3 are single octets 01..03.
;; Registration request, response and record use 04..06. The same
;; opaque text is returned on the second leg.
(defconst *wp-p-offer* "{\"response\":\"BQ==\",\"continuation\":\"c:1\"}")
(defconst *wp-p-record* "{\"record\":\"Bg==\",\"continuation\":\"c:1\"}")

;; Each assertion checks parsing as well as dispatch and field validation.
(defun wp-p-example (service protocol phase dir curve text)
  (declare (xargs :guard t))
  (wp-pdata-error service protocol phase dir curve (r2ps-read-json text)))

;; create_session / opaque, D522-558.
(assert-event
 (equal (wp-p-example "create_session" "opaque" "evaluate" :request "P-256"
                      "\"AQ==\"")
        nil))
(assert-event
 (equal (wp-p-example "create_session" "opaque" "evaluate" :response "P-256"
                      "\"Ag==\"")
        nil))
(assert-event
 (equal (wp-p-example "create_session" "opaque" "finalize" :request "P-256"
                      "\"Aw==\"")
        nil))
(assert-event
 (equal (wp-p-example "create_session" "opaque" "finalize" :response "P-256"
                      "null")
        nil))

;; create_session / fido2, D597-718.
(assert-event
 (equal (wp-p-example "create_session" "fido2" "challenge" :request "P-256"
                      "null")
        nil))
(assert-event
 (equal (wp-p-example "create_session" "fido2" "challenge" :response "P-256"
                      *wp-p-login-challenge*)
        nil))
(assert-event
 (equal (wp-p-example "create_session" "fido2" "finalize" :request "P-256"
                      *wp-p-login-assertion*)
        nil))
(assert-event
 (equal (wp-p-example "create_session" "fido2" "finalize" :response "P-256"
                      *wp-p-login-reply*)
        nil))

;; 2fa_registration / opaque, D522-558.
(assert-event
 (equal (wp-p-example "2fa_registration" "opaque" "evaluate" :request "P-256"
                      "\"BA==\"")
        nil))
(assert-event
 (equal (wp-p-example "2fa_registration" "opaque" "evaluate" :response "P-256"
                      *wp-p-offer*)
        nil))
(assert-event
 (equal (wp-p-example "2fa_registration" "opaque" "finalize" :request "P-256"
                      *wp-p-record*)
        nil))
(assert-event
 (equal (wp-p-example "2fa_registration" "opaque" "finalize" :response "P-256"
                      "null")
        nil))

;; 2fa_registration / fido2, D597-718.
(assert-event
 (equal (wp-p-example "2fa_registration" "fido2" "challenge" :request "P-256"
                      "null")
        nil))
(assert-event
 (equal (wp-p-example "2fa_registration" "fido2" "challenge" :response "P-256"
                      *wp-p-creation-challenge*)
        nil))
(assert-event
 (equal (wp-p-example "2fa_registration" "fido2" "finalize" :request "P-256"
                      *wp-p-creation-request*)
        nil))
(assert-event
 (equal (wp-p-example "2fa_registration" "fido2" "finalize" :response "P-256"
                      "null")
        nil))

;; 2fa_update / opaque, D522-558.
(assert-event
 (equal (wp-p-example "2fa_update" "opaque" "evaluate" :request "P-256"
                      "\"BA==\"")
        nil))
(assert-event
 (equal (wp-p-example "2fa_update" "opaque" "evaluate" :response "P-256"
                      *wp-p-offer*)
        nil))
(assert-event
 (equal (wp-p-example "2fa_update" "opaque" "finalize" :request "P-256"
                      *wp-p-record*)
        nil))
(assert-event
 (equal (wp-p-example "2fa_update" "opaque" "finalize" :response "P-256"
                      "null")
        nil))

;; 2fa_update / fido2, D597-718.
(assert-event
 (equal (wp-p-example "2fa_update" "fido2" "challenge" :request "P-256"
                      "null")
        nil))
(assert-event
 (equal (wp-p-example "2fa_update" "fido2" "challenge" :response "P-256"
                      *wp-p-creation-challenge*)
        nil))
(assert-event
 (equal (wp-p-example "2fa_update" "fido2" "finalize" :request "P-256"
                      *wp-p-creation-request*)
        nil))
(assert-event
 (equal (wp-p-example "2fa_update" "fido2" "finalize" :response "P-256"
                      "null")
        nil))

;; Exact widths for the other two curves. Order of object members
;; is irrelevant, including for the continuation and the login challenge.
(assert-event
 (equal (wp-p-example "create_session" "fido2" "finalize" :response "P-384"
                      "{\"server_epub\":\"BAMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAw==\"}")
        nil))
(assert-event
 (equal (wp-p-example "create_session" "fido2" "finalize" :response "P-521"
                      "{\"server_epub\":\"BAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBA==\"}")
        nil))
(assert-event
 (equal (wp-p-example "2fa_registration" "opaque" "evaluate" :response "P-256"
                      "{\"continuation\":\"c:1\",\"response\":\"+/8=\"}")
        nil))
(assert-event
 (equal (wp-p-example "create_session" "fido2" "challenge" :response "P-256"
                      "{\"token\":\"t:1\",\"challenge\":\"AAECAwQFBgcICQoLDA0ODw==\",\"user_verification\":\"required\"}")
        nil))

;; Absent and JSON null differ even where no protocol bytes are needed.
(assert-event (equal (wp-pdata-error "create_session" "fido2" "challenge"
                                     :request "P-256" nil) :p-data-missing))
(assert-event
 (equal (wp-p-example "create_session" "fido2" "challenge" :request "P-256"
                      "{}")
        :p-data-null-required))
(assert-event
 (equal (wp-p-example "2fa_registration" "fido2" "challenge" :request "P-256"
                      "{}")
        :p-data-null-required))
(assert-event
 (equal (wp-p-example "2fa_update" "fido2" "challenge" :request "P-256"
                      "{}")
        :p-data-null-required))
(assert-event
 (equal (wp-p-example "2fa_registration" "fido2" "finalize" :response "P-256"
                      "\"null\"")
        :p-data-null-required))
(assert-event
 (equal (wp-p-example "create_session" "opaque" "finalize" :response "P-256"
                      "{}")
        :p-data-null-required))
(assert-event
 (equal (wp-p-example "create_session" "fido2" "finalize" :response "P-256"
                      "null")
        :p-data-unexpected-null))
(assert-event
 (equal (wp-p-example "2fa_update" "opaque" "evaluate" :request "P-256"
                      "[]")
        :p-data-type))
(assert-event
 (equal (wp-p-example "create_session" "fido2" "evaluate" :request "P-256"
                      "null")
        :p-data-route))
(assert-event
 (equal (wp-p-example "2fa_registration" "opaque" "challenge" :request "P-256"
                      "null")
        :p-data-route))
(assert-event
 (equal (wp-p-example "unlisted" "opaque" "finalize" :response "P-256"
                      "null")
        :p-data-route))
(assert-event
 (equal (wp-p-example "2fa_registration" "unknown" "finalize" :response "P-256"
                      "null")
        :p-data-route))
(assert-event
 (equal (wp-p-example "create_session" "fido2" "challenge" :other "P-256"
                      "null")
        :p-data-route))

;; Empty, omitted padding, nonzero pad bits, whitespace and URL alphabet.
(assert-event
 (equal (wp-p-example "create_session" "opaque" "evaluate" :request "P-256"
                      "\"\"")
        :p-data-base64))
(assert-event
 (equal (wp-p-example "create_session" "opaque" "evaluate" :request "P-256"
                      "\"AQ\"")
        :p-data-base64))
(assert-event
 (equal (wp-p-example "create_session" "opaque" "evaluate" :request "P-256"
                      "\"AR==\"")
        :p-data-base64))
(assert-event
 (equal (wp-p-example "create_session" "opaque" "evaluate" :request "P-256"
                      "\"AQ== \"")
        :p-data-base64))
(assert-event
 (equal (wp-p-example "create_session" "opaque" "evaluate" :request "P-256"
                      "\"-_8=\"")
        :p-data-base64))

;; Registration/update offer shape, including missing and unexpected fields.
(assert-event
 (equal (wp-p-example "2fa_registration" "opaque" "evaluate" :response "P-256"
                      "{\"response\":\"BQ==\"}")
        :offer-fields))
(assert-event
 (equal (wp-p-example "2fa_update" "opaque" "finalize" :request "P-256"
                      *wp-p-offer*)
        :offer-fields))
(assert-event
 (equal (wp-p-example "2fa_update" "opaque" "finalize" :request "P-256"
                      "{\"record\":\"Bg==\",\"continuation\":\"c:1\",\"extra\":1}")
        :offer-fields))
(assert-event
 (equal (wp-p-example "2fa_registration" "opaque" "finalize" :request "P-256"
                      "{\"record\":\"Bg==\",\"continuation\":null}")
        :continuation))
(assert-event
 (equal (wp-p-example "2fa_registration" "opaque" "evaluate" :response "P-256"
                      "{\"response\":\"BQ==\",\"continuation\":\"\"}")
        :continuation))
(assert-event
 (equal (wp-p-example "2fa_update" "opaque" "finalize" :request "P-256"
                      "{\"record\":\"Bg\",\"continuation\":\"c:1\"}")
        :offer-base64))

;; Challenge length, token, exact UV spelling and shape.
(assert-event
 (equal (wp-p-example "2fa_registration" "fido2" "challenge" :response "P-256"
                      "{\"challenge\":\"AAAAAAAAAAAAAAAAAAAA\"}")
        :challenge))
(assert-event
 (equal (wp-p-example "2fa_update" "fido2" "challenge" :response "P-256"
                      *wp-p-login-challenge*)
        :challenge-fields))
(assert-event
 (equal (wp-p-example "create_session" "fido2" "challenge" :response "P-256"
                      *wp-p-creation-challenge*)
        :challenge-fields))
(assert-event
 (equal (wp-p-example "create_session" "fido2" "challenge" :response "P-256"
                      "{\"challenge\":\"AAECAwQFBgcICQoLDA0ODw==\",\"token\":\"\",\"user_verification\":\"required\"}")
        :token))
(assert-event
 (equal (wp-p-example "create_session" "fido2" "challenge" :response "P-256"
                      "{\"challenge\":\"AAECAwQFBgcICQoLDA0ODw==\",\"token\":\"t:1\",\"user_verification\":\"preferred\"}")
        :user-verification))

;; Finalize shape and binary field checks at both nesting levels.
(assert-event
 (equal (wp-p-example "create_session" "fido2" "finalize" :request "P-256"
                      "{\"assertion\":{}}")
        :finalize-fields))
(assert-event
 (equal (wp-p-example "create_session" "fido2" "finalize" :request "P-256"
                      "{\"token\":\"t:1\",\"assertion\":{}}")
        :assertion-fields))
(assert-event
 (equal (wp-p-example "create_session" "fido2" "finalize" :request "P-256"
                      "{\"token\":\"t:1\",\"assertion\":{\"client_epub\":\"BAEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQE=\",\"credential_id\":\"AQ==\",\"authenticator_data\":\"Ag==\",\"client_data\":\"Aw==\",\"signature\":\"BA==\",\"user_handle\":\"AQ==\"}}")
        :assertion-fields))
(assert-event
 (equal (wp-p-example "create_session" "fido2" "finalize" :request "P-384"
                      *wp-p-login-assertion*)
        :client-epub))
(assert-event
 (equal (wp-p-example "create_session" "fido2" "finalize" :request "P-256"
                      "{\"token\":\"t:1\",\"assertion\":{\"client_epub\":\"BAEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQE=\",\"credential_id\":\"!\",\"authenticator_data\":\"Ag==\",\"client_data\":\"Aw==\",\"signature\":\"BA==\"}}")
        :credential-id))
(assert-event
 (equal (wp-p-example "create_session" "fido2" "finalize" :request "P-256"
                      "{\"token\":\"t:1\",\"assertion\":{\"client_epub\":\"BAEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQE=\",\"credential_id\":\"AQ==\",\"authenticator_data\":\"!\",\"client_data\":\"Aw==\",\"signature\":\"BA==\"}}")
        :authenticator-data))
(assert-event
 (equal (wp-p-example "create_session" "fido2" "finalize" :request "P-256"
                      "{\"token\":\"t:1\",\"assertion\":{\"client_epub\":\"BAEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQE=\",\"credential_id\":\"AQ==\",\"authenticator_data\":\"Ag==\",\"client_data\":\"!\",\"signature\":\"BA==\"}}")
        :client-data))
(assert-event
 (equal (wp-p-example "create_session" "fido2" "finalize" :request "P-256"
                      "{\"token\":\"t:1\",\"assertion\":{\"client_epub\":\"BAEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQE=\",\"credential_id\":\"AQ==\",\"authenticator_data\":\"Ag==\",\"client_data\":\"Aw==\",\"signature\":\"!\"}}")
        :signature))
(assert-event
 (equal (wp-p-example "create_session" "fido2" "finalize" :response "P-256"
                      "{\"server_epub\":\"AwEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQE=\"}")
        :server-epub))
(assert-event
 (equal (wp-p-example "create_session" "fido2" "finalize" :response "P-256"
                      "{\"server_epub\":\"BA==\"}")
        :server-epub))
(assert-event
 (equal (wp-p-example "create_session" "fido2" "finalize" :response "unsupported"
                      *wp-p-login-reply*)
        :server-epub))
(assert-event
 (equal (wp-p-example "2fa_registration" "fido2" "finalize" :request "P-256"
                      "{\"credential_id\":\"BQ==\",\"attestation_object\":\"AA=\",\"client_data\":\"Bw==\"}")
        :attestation-object))
(assert-event
 (equal (wp-p-example "2fa_update" "fido2" "finalize" :request "P-256"
                      "{\"client_data\":\"AQ==\"}")
        :creation-fields))

;; Duplicate decoded member names are rejected by pkg6 before lookup.
(assert-event
 (not (r2ps-read-json "{\"assertion\":{\"signature\":\"AQ==\",\"\\u0073ignature\":\"Ag==\"}}")))
