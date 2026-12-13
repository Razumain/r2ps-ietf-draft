; W6.6. S384 fixed public examples from the W2.5 draft appendix.
; Expected octets follow proofs/report/w2.5/acl2.txt at 0d6f046.
; Each named field is checked independently, including leading zeroes.
(in-package "ACL2")

(include-book "../../attachments/pkg1/kdf/hkdf")
(include-book "../../attachments/pkg4/ec/ecdh")
(include-book "../../attachments/pkg4/kdf/concat-kdf")
(include-book "../../attachments/pkg5/hash-to-curve")
(include-book "../../attachments/pkg5/rfc9380-test-support")

; Shared input octets. Client c1 and context cafe with final UTF-8 e acute.

(defconst *w66-s384-cid*
  (r2ps-kat-ascii "c1"))

(defconst *w66-s384-ctx*
  '(#x63 #x61 #x66 #xc3 #xa9))


; OPAQUE session key to A256GCM. The session key is a synthetic input.

(defconst *w66-s384-session*
  '(#x00 #x01 #x02 #x03 #x04 #x05 #x06 #x07 #x08 #x09 #x0a #x0b
     #x0c #x0d #x0e #x0f #x10 #x11 #x12 #x13 #x14 #x15 #x16 #x17
     #x18 #x19 #x1a #x1b #x1c #x1d #x1e #x1f #x20 #x21 #x22 #x23
     #x24 #x25 #x26 #x27 #x28 #x29 #x2a #x2b #x2c #x2d #x2e #x2f))

(defconst *w66-s384-salt*
  '(#xa0 #xa1 #xa2 #xa3 #xa4 #xa5 #xa6 #xa7 #xa8 #xa9 #xaa #xab
     #xac #xad #xae #xaf))

(defconst *w66-s384-opaque-context*
  (append (r2ps-lp-encode (r2ps-kat-ascii "R2PS-1.0-opaque"))
          (r2ps-lp-encode (r2ps-kat-ascii "S384"))
          (r2ps-lp-encode *w66-s384-ctx*)))

; S384.opaque.context
(assert-event
 (equal *w66-s384-opaque-context*
   '(#x00 #x00 #x00 #x0f #x52 #x32 #x50 #x53 #x2d #x31 #x2e #x30
     #x2d #x6f #x70 #x61 #x71 #x75 #x65 #x00 #x00 #x00 #x04 #x53
     #x33 #x38 #x34 #x00 #x00 #x00 #x05 #x63 #x61 #x66 #xc3 #xa9)))

(defconst *w66-s384-opaque-info*
  (append (r2ps-lp-encode (r2ps-kat-ascii "R2PS-1.0-opaque-cek"))
          (r2ps-lp-encode *w66-s384-opaque-context*)
          (r2ps-lp-encode *w66-s384-cid*)
          (r2ps-lp-encode *w66-s384-ctx*)
          (r2ps-lp-encode (r2ps-kat-ascii "sid-01"))))

; S384.opaque.info
(assert-event
 (equal *w66-s384-opaque-info*
   '(#x00 #x00 #x00 #x13 #x52 #x32 #x50 #x53 #x2d #x31 #x2e #x30
     #x2d #x6f #x70 #x61 #x71 #x75 #x65 #x2d #x63 #x65 #x6b #x00
     #x00 #x00 #x24 #x00 #x00 #x00 #x0f #x52 #x32 #x50 #x53 #x2d
     #x31 #x2e #x30 #x2d #x6f #x70 #x61 #x71 #x75 #x65 #x00 #x00
     #x00 #x04 #x53 #x33 #x38 #x34 #x00 #x00 #x00 #x05 #x63 #x61
     #x66 #xc3 #xa9 #x00 #x00 #x00 #x02 #x63 #x31 #x00 #x00 #x00
     #x05 #x63 #x61 #x66 #xc3 #xa9 #x00 #x00 #x00 #x06 #x73 #x69
     #x64 #x2d #x30 #x31)))

(defconst *w66-s384-opaque-prk*
  (r2ps-hkdf-extract :sha384 *w66-s384-salt* *w66-s384-session*))

; S384.opaque.prk
(assert-event
 (equal *w66-s384-opaque-prk*
   '(#x1b #x13 #x7e #xd5 #x3e #x25 #xc4 #x77 #x29 #xe3 #xfe #x94
     #x4b #x66 #xd4 #x37 #xc6 #xe5 #x28 #x9e #xd3 #xa7 #x78 #x3d
     #x4d #x03 #x30 #xd0 #x90 #x18 #x05 #x94 #x3f #xe3 #xaf #x5b
     #xc8 #x97 #x85 #xb7 #xe2 #x5a #xf9 #x02 #xb7 #x85 #xf4 #xb2)))

; S384.opaque.cek
(assert-event
 (equal (r2ps-hkdf-expand :sha384 *w66-s384-opaque-prk* *w66-s384-opaque-info* 32)
   '(#x54 #xcb #x5d #xe3 #x13 #x3d #x96 #x34 #xe5 #xe6 #x82 #x38
     #xc9 #x0e #x36 #x6a #xc9 #x3c #xb2 #x55 #xc4 #xdb #xf7 #x35
     #xde #x79 #x71 #x1c #x49 #x1d #x0a #xbb)))


; ECDH-ES request. PartyUInfo and PartyVInfo are decoded octets.

(defconst *w66-s384-request-z*
  (p384-ecdh #x11 (r2ps-ec-public-key #x13 :p384)))

; S384.request.z
(assert-event
 (equal *w66-s384-request-z*
   '(#x2c #x26 #xb0 #x54 #xbf #x55 #xa7 #xad #x5e #x93 #x42 #x7c
     #xf5 #x0e #x64 #x6c #xfb #x8e #x73 #x80 #x5a #xae #x79 #xf9
     #x43 #xfb #x2b #x9a #x1f #xaa #xa2 #x13 #xd7 #x90 #x4a #x2c
     #xd8 #xcf #x42 #xff #xcf #xc0 #x7c #xfd #x55 #xab #xbe #x01)))

; S384.request.other
(assert-event
 (equal (r2ps-jose-concat-other-info *r2ps-jose-a256gcm-algorithm-id*
            *w66-s384-cid* *w66-s384-ctx* 32)
   '(#x00 #x00 #x00 #x07 #x41 #x32 #x35 #x36 #x47 #x43 #x4d #x00
     #x00 #x00 #x02 #x63 #x31 #x00 #x00 #x00 #x05 #x63 #x61 #x66
     #xc3 #xa9 #x00 #x00 #x01 #x00)))

; S384.request.cek
(assert-event
 (equal (r2ps-jose-a256gcm-key *w66-s384-request-z*
            *w66-s384-cid* *w66-s384-ctx*)
   '(#x65 #x35 #xd7 #x74 #x3d #xa9 #xeb #x8a #x98 #x9b #x2b #xd4
     #xec #xd8 #xf2 #xb1 #x5d #x3e #x66 #x0c #xe3 #xd8 #xb1 #x8e
     #xfc #x44 #x02 #x3f #x70 #xba #x67 #x85)))


; ECDH-ES response. PartyUInfo and PartyVInfo are decoded octets.

(defconst *w66-s384-response-z*
  (p384-ecdh #x17 (r2ps-ec-public-key #x1d :p384)))

; S384.response.z
(assert-event
 (equal *w66-s384-response-z*
   '(#xc6 #xbc #xb7 #x7d #x68 #xb5 #x71 #x8c #x22 #xff #xb6 #x10
     #x63 #xea #xad #x0f #x3d #x9e #x24 #x58 #x84 #x8d #x65 #x5a
     #x36 #x14 #x5e #xeb #x24 #xf7 #x3c #x0b #xf5 #x7e #xcc #x1f
     #x99 #xa7 #xc2 #xbf #x0a #x50 #x04 #xa0 #x5a #x06 #x16 #xde)))

; S384.response.other
(assert-event
 (equal (r2ps-jose-concat-other-info *r2ps-jose-a256gcm-algorithm-id*
            *w66-s384-ctx* *w66-s384-cid* 32)
   '(#x00 #x00 #x00 #x07 #x41 #x32 #x35 #x36 #x47 #x43 #x4d #x00
     #x00 #x00 #x05 #x63 #x61 #x66 #xc3 #xa9 #x00 #x00 #x00 #x02
     #x63 #x31 #x00 #x00 #x01 #x00)))

; S384.response.cek
(assert-event
 (equal (r2ps-jose-a256gcm-key *w66-s384-response-z*
            *w66-s384-ctx* *w66-s384-cid*)
   '(#x5f #x4c #x45 #x2a #x0a #xe9 #xa5 #x79 #xf9 #xf8 #xed #x7b
     #x00 #xcb #x2c #xc1 #xb3 #x0a #x04 #x0e #x00 #x94 #x1e #x7b
     #x26 #x3c #xbd #x65 #x87 #xbc #x77 #x02)))


; DE-PWD. The input is the fixed UTF-8 example ending with Greek pi.

(defconst *w66-s384-dst*
  (r2ps-kat-ascii "R2PS-1.0-DE-PWD-P384_XMD:SHA-384_SSWU_RO_"))

; S384.de.dst
(assert-event
 (equal *w66-s384-dst*
   '(#x52 #x32 #x50 #x53 #x2d #x31 #x2e #x30 #x2d #x44 #x45 #x2d
     #x50 #x57 #x44 #x2d #x50 #x33 #x38 #x34 #x5f #x58 #x4d #x44
     #x3a #x53 #x48 #x41 #x2d #x33 #x38 #x34 #x5f #x53 #x53 #x57
     #x55 #x5f #x52 #x4f #x5f)))

(defconst *w66-s384-point*
  (p384-hash-to-curve '(#x74 #x65 #x73 #x74 #x2d #xcf #x80) *w66-s384-dst*))

; S384.de.px
(assert-event
 (equal (unpackbv 48 8 (car *w66-s384-point*))
   '(#xc2 #xf8 #x22 #x52 #xa8 #xae #xa8 #xc3 #x92 #x21 #xa0 #x15
     #x31 #x91 #xdc #xd4 #x9f #xb4 #xbd #x98 #x47 #x0f #xf5 #xed
     #x5f #xfb #x17 #x40 #xd8 #x2a #x75 #x32 #xfb #xba #x05 #xe3
     #xb7 #x7f #x99 #x59 #x7e #xec #xf6 #x94 #x33 #xc4 #x16 #x05)))

; S384.de.py
(assert-event
 (equal (unpackbv 48 8 (cdr *w66-s384-point*))
   '(#xfe #x9f #x8b #x1b #xfb #x8a #x53 #x1c #x33 #xc2 #x7c #xf1
     #x9a #x77 #x78 #x3f #x3d #xd5 #x73 #xc8 #x91 #xa9 #xe2 #x91
     #xbb #xfd #x37 #xe8 #xab #x1d #x09 #xd6 #x38 #x80 #xe5 #xbe
     #xd1 #x17 #x8c #x7c #x89 #x6c #xc7 #x22 #x94 #xc4 #x73 #xf5)))

(defconst *w66-s384-de-ikm*
  (p384-ecdh #x1d *w66-s384-point*))

; S384.de.ikm
(assert-event
 (equal *w66-s384-de-ikm*
   '(#xa6 #xea #x76 #x84 #x85 #xa9 #x1f #x9a #xf0 #xf6 #x05 #x09
     #x6d #x04 #x00 #xba #x66 #x1c #x8c #xd4 #x56 #xa2 #x29 #x46
     #xa4 #xa9 #x15 #xdf #xf5 #x1f #xf4 #x8e #x65 #x91 #xcf #x5d
     #x93 #x26 #xdb #x68 #xc3 #x22 #x78 #x6c #x7a #x6a #x4d #x85)))

(defconst *w66-s384-de-info*
  (append (r2ps-lp-encode *w66-s384-ctx*)
          (r2ps-lp-encode *w66-s384-cid*)))

; S384.de.info
(assert-event
 (equal *w66-s384-de-info*
   '(#x00 #x00 #x00 #x05 #x63 #x61 #x66 #xc3 #xa9 #x00 #x00 #x00
     #x02 #x63 #x31)))

(defconst *w66-s384-de-prk*
  (r2ps-hkdf-extract :sha384 (repeat 48 0) *w66-s384-de-ikm*))

; S384.de.prk
(assert-event
 (equal *w66-s384-de-prk*
   '(#x5e #x6f #x48 #xc7 #x6e #x27 #xce #x55 #x8b #x08 #x9d #x02
     #x4c #x43 #x23 #x49 #x07 #x63 #x33 #xbb #x11 #x36 #x40 #x95
     #x1a #x7e #xb2 #xe9 #xde #x4b #xec #x8d #x21 #x20 #xbf #xb1
     #x8a #x6c #xce #xb1 #xc1 #x82 #xa4 #xc0 #x3f #x51 #xaf #x01)))

; S384.de.pwd
(assert-event
 (equal (r2ps-hkdf-expand :sha384 *w66-s384-de-prk* *w66-s384-de-info* 32)
   '(#xe5 #xa1 #x8d #x3f #x60 #x12 #xd2 #xad #x56 #x46 #x5e #xb4
     #x13 #xe2 #xbf #x3a #xfd #x0d #x62 #x04 #x10 #xfd #x5e #xac
     #x97 #x1c #x63 #xc1 #x47 #x90 #xe7 #x1d)))
