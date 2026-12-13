;; Compact-serialization examples from RFC 7515 §3.1 and RFC 7516 A.1.
;; RFC line wrapping removed. These are framing checks, not verification
;; of the cryptography or acceptance of those algorithms by R2PS.
(in-package "ACL2")

(include-book "header")

(defconst *r2ps-rfc7515-jws*
  "eyJ0eXAiOiJKV1QiLA0KICJhbGciOiJIUzI1NiJ9.eyJpc3MiOiJqb2UiLA0KICJleHAiOjEzMDA4MTkzODAsDQogImh0dHA6Ly9leGFtcGxlLmNvbS9pc19yb290Ijp0cnVlfQ.dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk")

(assert-event
 (equal (r2ps-compact-parse :jws *r2ps-rfc7515-jws*)
        (list (str::explode "eyJ0eXAiOiJKV1QiLA0KICJhbGciOiJIUzI1NiJ9")
              (str::explode "eyJpc3MiOiJqb2UiLA0KICJleHAiOjEzMDA4MTkzODAsDQogImh0dHA6Ly9leGFtcGxlLmNvbS9pc19yb290Ijp0cnVlfQ")
              (str::explode "dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk"))))

(assert-event
 (equal (r2ps-jws-signing-input *r2ps-rfc7515-jws*)
        (chars=>nats
         (str::explode
          "eyJ0eXAiOiJKV1QiLA0KICJhbGciOiJIUzI1NiJ9.eyJpc3MiOiJqb2UiLA0KICJleHAiOjEzMDA4MTkzODAsDQogImh0dHA6Ly9leGFtcGxlLmNvbS9pc19yb290Ijp0cnVlfQ"))))

(defconst *r2ps-rfc7516-jwe*
  "eyJhbGciOiJSU0EtT0FFUCIsImVuYyI6IkEyNTZHQ00ifQ.OKOawDo13gRp2ojaHV7LFpZcgV7T6DVZKTyKOMTYUmKoTCVJRgckCL9kiMT03JGeipsEdY3mx_etLbbWSrFr05kLzcSr4qKAq7YN7e9jwQRb23nfa6c9d-StnImGyFDbSv04uVuxIp5Zms1gNxKKK2Da14B8S4rzVRltdYwam_lDp5XnZAYpQdb76FdIKLaVmqgfwX7XWRxv2322i-vDxRfqNzo_tETKzpVLzfiwQyeyPGLBIO56YJ7eObdv0je81860ppamavo35UgoRdbYaBcoh9QcfylQr66oc6vFWXRcZ_ZT2LawVCWTIy3brGPi6UklfCpIMfIjf7iGdXKHzg.48V1_ALb6US04U3b.5eym8TW_c8SuK0ltJ3rpYIzOeDQz7TALvtu6UG9oMo4vpzs9tX_EFShS8iB7j6jiSdiwkIr3ajwQzaBtQD_A.XFBoMYUZodetZdvTiFvSkQ")

(assert-event
 (let ((parts (r2ps-compact-parse :jwe *r2ps-rfc7516-jwe*)))
   (and (equal (len parts) 5)
        (equal (r2ps-compact-join parts) *r2ps-rfc7516-jwe*))))

;; RFC 7516 A.1.5 AAD octets.
(assert-event
 (equal (r2ps-jwe-aad *r2ps-rfc7516-jwe*)
        '(101 121 74 104 98 71 99 105 79 105 74 83 85 48 69
          116 84 48 70 70 85 67 73 115 73 109 86 117 89 121 73
          54 73 107 69 121 78 84 90 72 81 48 48 105 102 81)))

;; Local oracle derived from the RFC header, not an RFC hash vector.
;; printf %s eyJhbGciOiJSU0EtT0FFUCIsImVuYyI6IkEyNTZHQ00ifQ |
;;   openssl dgst -sha256 -binary | openssl base64
(defconst *r2ps-rfc7516-header-hash* "GxJLLljCIChEbm83torkENAao9zG5cqvtiX7sNJk4E8=")

(assert-event
 (equal (r2ps-jwe-hash *r2ps-rfc7516-jwe*) *r2ps-rfc7516-header-hash*))

;; Local mutation: omit encrypted-key octets only, for a direct-shaped
;; frame. Its RSA header is still unsuitable for R2PS content validation.
(defconst *r2ps-direct-shaped*
  "eyJhbGciOiJSU0EtT0FFUCIsImVuYyI6IkEyNTZHQ00ifQ..48V1_ALb6US04U3b.5eym8TW_c8SuK0ltJ3rpYIzOeDQz7TALvtu6UG9oMo4vpzs9tX_EFShS8iB7j6jiSdiwkIr3ajwQzaBtQD_A.XFBoMYUZodetZdvTiFvSkQ")

(assert-event (not (r2ps-direct-jwe-p *r2ps-rfc7516-jwe*)))
(assert-event (r2ps-direct-jwe-p *r2ps-direct-shaped*))
(assert-event (r2ps-check-jwe-hash *r2ps-direct-shaped* *r2ps-rfc7516-header-hash*))
(assert-event
 (not (r2ps-check-jwe-hash *r2ps-direct-shaped*
                           "AxJLLljCIChEbm83torkENAao9zG5cqvtiX7sNJk4E8=")))

;; Local boundary cases, using RFC 4648 §10 encodings without padding.
;; Preserve empty initial, internal and trailing fields at the split layer.
(assert-event
 (equal (r2ps-compact-split ".Zg..Zm8.")
        (list nil (str::explode "Zg") nil (str::explode "Zm8") nil)))
(assert-event (not (r2ps-direct-jwe-p ".Zg..Zm8.")))
(assert-event (not (r2ps-compact-parse :jwe "Zg.Zg.Zg.Zg")))
(assert-event (not (r2ps-compact-parse :jwe "Zg...Zg.Zg.Zg")))
(assert-event (not (r2ps-compact-parse :jws "Zg.Zg")))
(assert-event (not (r2ps-compact-parse :jws "Zg.Zg.Zg.")))
(assert-event (not (r2ps-compact-parse :jws "Zg.Zg.Zg==")))
(assert-event (not (r2ps-compact-parse :jws "Zg.Zh.Zg")))
(assert-event (not (r2ps-compact-parse :jws "Zg.Zg.Z")))
(assert-event (not (r2ps-compact-parse :jwe "Zg..Zg.Zg.+/8")))
(assert-event (not (r2ps-compact-parse :jwe "Zg..Zg. Zg.Zg")))
(assert-event (not (r2ps-compact-parse :jwe nil)))

;; RFC headers through the combined compact, base64url and JSON layers.
(assert-event
 (equal (car (r2ps-open-compact :jws *r2ps-rfc7515-jws*))
        '(:object (("typ" . "JWT") ("alg" . "HS256")))))
(assert-event
 (equal (car (r2ps-open-compact :jwe *r2ps-rfc7516-jwe*))
        '(:object (("alg" . "RSA-OAEP") ("enc" . "A256GCM")))))
;; Local mutation: even a well-framed JWS cannot have duplicate alg.
(assert-event
 (let ((wire (str::cat (r2ps-base64url-encode "{\"alg\":1,\"\\u0061lg\":2}")
                       ".Zg.Zg")))
   (and (r2ps-compact-parse :jws wire)
        (not (r2ps-open-compact :jws wire)))))
