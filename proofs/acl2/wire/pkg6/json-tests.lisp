;; Vectors from the cited RFCs followed by explicitly constructed cases.
(in-package "ACL2")
(include-book "receive")
(include-book "semantics")

;; RFC 3629 §7, first example.
(assert-event (equal (utf8=>ustring '(65 226 137 162 206 145 46))
                     '(65 8802 913 46)))
;; RFC 8259 §§7, 8.2, 8.3, 13 (longitude token from the second record).
(assert-event (equal (r2ps-read-json "\"\\uD834\\uDD1E\"")
                     (ascii '(240 157 132 158))))
(assert-event (not (r2ps-read-json "\"\\uDEAD\"")))
(assert-event (r2ps-json-equal (r2ps-read-json "\"a\\\\b\"")
                               (r2ps-read-json "\"a\\u005Cb\"")))
(assert-event (equal (r2ps-read-json "-122.026020") -122026020/1000000))
;; RFC 7515 Appendix A.1.1 header octets including CR LF space.
(assert-event
 (equal (r2ps-read-jose-header
         (ascii '(123 34 116 121 112 34 58 34 74 87 84 34 44 13 10 32
                  34 97 108 103 34 58 34 72 83 50 53 54 34 125)))
        '(:object (("typ" . "JWT") ("alg" . "HS256")))))
;; RFC 7516 Appendix A.1.1.
(assert-event
 (equal (r2ps-read-jose-header "{\"alg\":\"RSA-OAEP\",\"enc\":\"A256GCM\"}")
        '(:object (("alg" . "RSA-OAEP") ("enc" . "A256GCM")))))

;; All remaining cases are local policy checks, mutations or boundaries.
;; Overlong NUL, lone continuation, truncated prefix, encoded surrogate,
;; just above U+10FFFF, largest scalar, and a raw invalid byte in quotes.
(assert-event (not (r2ps-utf8p '(192 128))))
(assert-event (not (r2ps-utf8p '(128))))
(assert-event (not (r2ps-utf8p '(226 130))))
(assert-event (not (r2ps-utf8p '(237 160 128))))
(assert-event (not (r2ps-utf8p '(244 144 128 128))))
(assert-event (r2ps-utf8p '(244 143 191 191)))
(assert-event (not (r2ps-read-json (ascii '(34 255 34)))))
(assert-event (not (r2ps-read-json "\"\\uD800\"")))
(assert-event (not (r2ps-read-json (ascii '(239 187 191 123 125)))))
(assert-event (not (r2ps-read-json "{}null")))
(assert-event (not (r2ps-read-json "{\"a\":0,}")))
(assert-event (not (r2ps-read-jose-header "[]")))
(assert-event (not (r2ps-read-jose-header "{\"alg\":1,\"alg\":1}")))
(assert-event (not (r2ps-read-jose-header "{\"alg\":1,\"\\u0061lg\":2}")))
(assert-event
 (not (r2ps-read-json "{\"data\":{\"p_data\":{\"x\":[{\"k\":1,\"k\":2}]}}}")))
(assert-event (r2ps-read-jose-header "{\"alg\":1,\"Alg\":2}"))
(assert-event (r2ps-p-data-p (r2ps-read-json "null")))
(assert-event (r2ps-p-data-p (r2ps-read-json "\"\"")))
(assert-event (r2ps-p-data-p (r2ps-read-json "{\"x\":[1,null,true,false]}")))
(assert-event (not (r2ps-p-data-p (r2ps-read-json "[1]"))))
(assert-event (not (r2ps-json-valuep 1/3)))
(assert-event (r2ps-json-valuep 1/40))
(assert-event (r2ps-json-equal (r2ps-read-json "{\"b\":-0,\"a\":[1.25]}")
                               (r2ps-read-json "{\"a\":[125e-2],\"b\":0}")))
(assert-event (not (r2ps-json-equal (r2ps-read-json "[1,2]")
                                    (r2ps-read-json "[2,1]"))))
(assert-event (not (r2ps-json-equal (r2ps-read-json "{}")
                                    (r2ps-read-json "[]"))))
(assert-event (not (r2ps-json-equal (r2ps-read-json "\"\\u00E9\"")
                                    (r2ps-read-json "\"e\\u0301\""))))
