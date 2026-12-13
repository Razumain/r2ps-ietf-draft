; W7.1. Public W2.5 tests use the fixed expected results checked in
; the corresponding W6.6 appendix books. Draft pin 0d6f046.
(in-package "ACL2")
(include-book "derive-hkdf")
(include-book "derive-curve")
(include-book "../../wire/pkg14/appendix-s256")
(include-book "../../wire/pkg14/appendix-s384")
(include-book "../../wire/pkg14/appendix-s521")

(defconst *ci-d-example* '(#x74 #x65 #x73 #x74 #x2d #xcf #x80))

(assert-event (equal (ci-d-dst :s256) *w66-s256-dst*))
(assert-event (equal (ci-d-h2c-exec :s256 *ci-d-example*) *w66-s256-point*))
(assert-event
 (equal (ci-d-de-exec :s256 *w66-s256-de-ikm* *w66-s256-ctx* *w66-s256-cid*)
        (r2ps-hkdf-expand :sha256 *w66-s256-de-prk* *w66-s256-de-info* 32)))

(assert-event (equal (ci-d-dst :s384) *w66-s384-dst*))
(assert-event (equal (ci-d-h2c-exec :s384 *ci-d-example*) *w66-s384-point*))
(assert-event
 (equal (ci-d-de-exec :s384 *w66-s384-de-ikm* *w66-s384-ctx* *w66-s384-cid*)
        (r2ps-hkdf-expand :sha384 *w66-s384-de-prk* *w66-s384-de-info* 32)))

(assert-event
 (equal (ci-d-context :s384 *w66-s384-ctx*) *w66-s384-opaque-context*))
(assert-event
 (equal (ci-d-opaque-info :s384 *w66-s384-ctx* *w66-s384-cid* (r2ps-kat-ascii "sid-01"))
        *w66-s384-opaque-info*))
(assert-event
 (equal (ci-d-opaque-exec :s384 *w66-s384-session* *w66-s384-salt*
                          *w66-s384-ctx* *w66-s384-cid* (r2ps-kat-ascii "sid-01"))
        (r2ps-hkdf-expand :sha384 *w66-s384-opaque-prk* *w66-s384-opaque-info* 32)))

(assert-event (equal (ci-d-dst :s521) *w66-s521-dst*))
(assert-event (equal (ci-d-h2c-exec :s521 *ci-d-example*) *w66-s521-point*))
(assert-event
 (equal (ci-d-de-exec :s521 *w66-s521-de-ikm* *w66-s521-ctx* *w66-s521-cid*)
        (r2ps-hkdf-expand :sha512 *w66-s521-de-prk* *w66-s521-de-info* 32)))

(assert-event
 (equal (ci-d-context :s521 *w66-s521-ctx*) *w66-s521-opaque-context*))
(assert-event
 (equal (ci-d-opaque-info :s521 *w66-s521-ctx* *w66-s521-cid* (r2ps-kat-ascii "sid-01"))
        *w66-s521-opaque-info*))
(assert-event
 (equal (ci-d-opaque-exec :s521 *w66-s521-session* *w66-s521-salt*
                          *w66-s521-ctx* *w66-s521-cid* (r2ps-kat-ascii "sid-01"))
        (r2ps-hkdf-expand :sha512 *w66-s521-opaque-prk* *w66-s521-opaque-info* 32)))

; Synthetic D650-659 transcript checks, not WebAuthn or ECDH test cases.
; The points and signature stand only for bytes. Independent calculation
; of the expected outputs using Python's standard library:
; import hashlib,hmac
; def lp(x): return len(x).to_bytes(4,"big")+x
; for suite,h,w,task in [("s256","sha256",32,b"\x00"),("s384","sha384",48,b"\x01"),("s521","sha512",66,b"\x01sign")]:
;     fields=[b"fido2",b"ctx",b"c",b"sid",b"\x04"+b"\x11"*(2*w),b"\x04"+b"\x22"*(2*w),task,b"\x30\x01\x02"]
;     info=b"r2ps-2fa_authentication-fido2"+hashlib.new(h,b"".join(map(lp,fields))).digest()
;     prk=hmac.digest(b"\x55"*16,b"\x33"*w,h)
;     print(suite,hmac.digest(prk,info+b"\x01",h)[:32].hex())

(assert-event
 (equal (ci-d-fido-exec :s256 (repeat 32 #x33) (repeat 16 #x55)
                        (r2ps-kat-ascii "ctx") (r2ps-kat-ascii "c") (r2ps-kat-ascii "sid")
                        (cons 4 (repeat 64 #x11)) (cons 4 (repeat 64 #x22))
                        :absent '(#x30 1 2))
        (unpackbv 32 8 #x79aa16327fa9c10dfb933e27e7c8072c8bc63e8d9e6e29c795d138d2d7d6cf43)))

(assert-event
 (equal (ci-d-fido-exec :s384 (repeat 48 #x33) (repeat 16 #x55)
                        (r2ps-kat-ascii "ctx") (r2ps-kat-ascii "c") (r2ps-kat-ascii "sid")
                        (cons 4 (repeat 96 #x11)) (cons 4 (repeat 96 #x22))
                        nil '(#x30 1 2))
        (unpackbv 32 8 #x7cc8f44925670393558e529c7efaf445cce816e7b8922fe0916ab473ea2db4ac)))

(assert-event
 (equal (ci-d-fido-exec :s521 (repeat 66 #x33) (repeat 16 #x55)
                        (r2ps-kat-ascii "ctx") (r2ps-kat-ascii "c") (r2ps-kat-ascii "sid")
                        (cons 4 (repeat 132 #x11)) (cons 4 (repeat 132 #x22))
                        (r2ps-kat-ascii "sign") '(#x30 1 2))
        (unpackbv 32 8 #xc1dd486e5c924646c125e0069d2ead7c59ef77e9146737cc563c31bb2bf6f8dd)))

; Rejection paths. S256 applies only to the compatible roles.
(assert-event (eq (ci-d-h2c-exec :s256 '(256)) :invalid))
(assert-event (eq (ci-d-h2c-exec :unknown *ci-d-example*) :invalid))
(assert-event (eq (ci-d-de-exec :s384 '(1) nil nil) :invalid))
(assert-event (eq (ci-d-de-exec :s256 *w66-s256-de-ikm* '(256) nil) :invalid))
(assert-event (eq (ci-d-opaque-exec :s256 (repeat 32 1) (repeat 16 2) nil nil nil)
                  :invalid))
(assert-event (eq (ci-d-opaque-exec :s384 *w66-s384-session* (repeat 15 1) nil nil nil)
                  :invalid))
(assert-event (eq (ci-d-fido-exec :s256 (repeat 32 1) (repeat 16 2)
                                  nil nil nil '(4) '(4) :absent '(1)) :invalid))
