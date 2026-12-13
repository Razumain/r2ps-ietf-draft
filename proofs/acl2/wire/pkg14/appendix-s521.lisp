; W6.6. S521 fixed public examples from the W2.5 draft appendix.
; Expected octets follow proofs/report/w2.5/acl2.txt at 0d6f046.
; Each named field is checked independently, including leading zeroes.
(in-package "ACL2")

(include-book "../../attachments/pkg1/kdf/hkdf")
(include-book "../../attachments/pkg4/ec/ecdh")
(include-book "../../attachments/pkg4/kdf/concat-kdf")
(include-book "../../attachments/pkg5/hash-to-curve")
(include-book "../../attachments/pkg5/rfc9380-test-support")

; Shared input octets. Client c1 and context cafe with final UTF-8 e acute.

(defconst *w66-s521-cid*
  (r2ps-kat-ascii "c1"))

(defconst *w66-s521-ctx*
  '(#x63 #x61 #x66 #xc3 #xa9))


; OPAQUE session key to A256GCM. The session key is a synthetic input.

(defconst *w66-s521-session*
  '(#x00 #x01 #x02 #x03 #x04 #x05 #x06 #x07 #x08 #x09 #x0a #x0b
     #x0c #x0d #x0e #x0f #x10 #x11 #x12 #x13 #x14 #x15 #x16 #x17
     #x18 #x19 #x1a #x1b #x1c #x1d #x1e #x1f #x20 #x21 #x22 #x23
     #x24 #x25 #x26 #x27 #x28 #x29 #x2a #x2b #x2c #x2d #x2e #x2f
     #x30 #x31 #x32 #x33 #x34 #x35 #x36 #x37 #x38 #x39 #x3a #x3b
     #x3c #x3d #x3e #x3f))

(defconst *w66-s521-salt*
  '(#xa0 #xa1 #xa2 #xa3 #xa4 #xa5 #xa6 #xa7 #xa8 #xa9 #xaa #xab
     #xac #xad #xae #xaf))

(defconst *w66-s521-opaque-context*
  (append (r2ps-lp-encode (r2ps-kat-ascii "R2PS-1.0-opaque"))
          (r2ps-lp-encode (r2ps-kat-ascii "S521"))
          (r2ps-lp-encode *w66-s521-ctx*)))

; S521.opaque.context
(assert-event
 (equal *w66-s521-opaque-context*
   '(#x00 #x00 #x00 #x0f #x52 #x32 #x50 #x53 #x2d #x31 #x2e #x30
     #x2d #x6f #x70 #x61 #x71 #x75 #x65 #x00 #x00 #x00 #x04 #x53
     #x35 #x32 #x31 #x00 #x00 #x00 #x05 #x63 #x61 #x66 #xc3 #xa9)))

(defconst *w66-s521-opaque-info*
  (append (r2ps-lp-encode (r2ps-kat-ascii "R2PS-1.0-opaque-cek"))
          (r2ps-lp-encode *w66-s521-opaque-context*)
          (r2ps-lp-encode *w66-s521-cid*)
          (r2ps-lp-encode *w66-s521-ctx*)
          (r2ps-lp-encode (r2ps-kat-ascii "sid-01"))))

; S521.opaque.info
(assert-event
 (equal *w66-s521-opaque-info*
   '(#x00 #x00 #x00 #x13 #x52 #x32 #x50 #x53 #x2d #x31 #x2e #x30
     #x2d #x6f #x70 #x61 #x71 #x75 #x65 #x2d #x63 #x65 #x6b #x00
     #x00 #x00 #x24 #x00 #x00 #x00 #x0f #x52 #x32 #x50 #x53 #x2d
     #x31 #x2e #x30 #x2d #x6f #x70 #x61 #x71 #x75 #x65 #x00 #x00
     #x00 #x04 #x53 #x35 #x32 #x31 #x00 #x00 #x00 #x05 #x63 #x61
     #x66 #xc3 #xa9 #x00 #x00 #x00 #x02 #x63 #x31 #x00 #x00 #x00
     #x05 #x63 #x61 #x66 #xc3 #xa9 #x00 #x00 #x00 #x06 #x73 #x69
     #x64 #x2d #x30 #x31)))

(defconst *w66-s521-opaque-prk*
  (r2ps-hkdf-extract :sha512 *w66-s521-salt* *w66-s521-session*))

; S521.opaque.prk
(assert-event
 (equal *w66-s521-opaque-prk*
   '(#x67 #x9b #x44 #xa8 #x73 #x05 #x44 #xb6 #xce #xd7 #x79 #x7e
     #x87 #xf6 #xda #xc4 #xb9 #x63 #xf4 #x4b #x09 #xc6 #x5c #xbd
     #xe3 #x3c #xfe #xe4 #x0d #x4b #x45 #xfa #xbd #xe3 #x15 #x3c
     #xf4 #x8e #x6b #xf5 #x00 #x71 #xce #x38 #x2d #x27 #xb2 #xfc
     #x49 #xfe #xb3 #xd8 #x41 #xde #xa2 #xc8 #x6f #x94 #xa7 #x4c
     #xf5 #xf4 #x12 #x41)))

; S521.opaque.cek
(assert-event
 (equal (r2ps-hkdf-expand :sha512 *w66-s521-opaque-prk* *w66-s521-opaque-info* 32)
   '(#x54 #x13 #x8b #x0e #x9d #x60 #xa2 #x42 #x3b #x41 #x13 #xd5
     #xf9 #xc7 #xea #x07 #x3e #x66 #x57 #xb9 #x85 #x1e #xca #x2b
     #xb7 #x0e #x1a #x20 #x9d #xcb #x74 #xfb)))


; ECDH-ES request. PartyUInfo and PartyVInfo are decoded octets.

(defconst *w66-s521-request-z*
  (p521-ecdh #x11 (r2ps-ec-public-key #x13 :p521)))

; S521.request.z
(assert-event
 (equal *w66-s521-request-z*
   '(#x00 #x16 #x73 #x28 #xc6 #x9a #xe4 #x99 #xdd #x26 #xfd #x83
     #x78 #xdb #x12 #xc3 #x1f #x03 #xb5 #xb5 #x70 #xf4 #x2c #x75
     #x14 #xbd #x34 #xef #x0b #xbf #x3f #x9a #xe6 #xee #x15 #x9c
     #x0e #xd4 #xbf #xa9 #xf9 #x89 #x73 #x11 #x1a #xe6 #x2f #x64
     #x20 #x92 #xcf #x7a #xd0 #xf8 #x37 #x49 #xeb #xb6 #x05 #xfa
     #x03 #x72 #xce #xd2 #xa2 #xe4)))

; S521.request.other
(assert-event
 (equal (r2ps-jose-concat-other-info *r2ps-jose-a256gcm-algorithm-id*
            *w66-s521-cid* *w66-s521-ctx* 32)
   '(#x00 #x00 #x00 #x07 #x41 #x32 #x35 #x36 #x47 #x43 #x4d #x00
     #x00 #x00 #x02 #x63 #x31 #x00 #x00 #x00 #x05 #x63 #x61 #x66
     #xc3 #xa9 #x00 #x00 #x01 #x00)))

; S521.request.cek
(assert-event
 (equal (r2ps-jose-a256gcm-key *w66-s521-request-z*
            *w66-s521-cid* *w66-s521-ctx*)
   '(#x86 #x81 #x96 #x8f #x6a #xb1 #x97 #x4e #xcb #xf8 #xe0 #xbe
     #x30 #x3a #x7b #x92 #x34 #x1f #x69 #xb8 #x37 #x38 #xa9 #x0f
     #x2f #x5f #x1e #xc1 #xfb #x68 #x58 #x57)))


; ECDH-ES response. PartyUInfo and PartyVInfo are decoded octets.

(defconst *w66-s521-response-z*
  (p521-ecdh #x17 (r2ps-ec-public-key #x1d :p521)))

; S521.response.z
(assert-event
 (equal *w66-s521-response-z*
   '(#x01 #xd4 #xff #x71 #xc3 #x25 #xd0 #x4d #xc3 #xdf #x74 #x46
     #xdf #x54 #x37 #x1a #xf2 #x56 #x62 #x36 #x8a #xfb #x85 #x43
     #xb7 #xb0 #x4a #xe4 #x99 #xbe #x90 #x39 #x98 #xa6 #xbb #xf8
     #x2a #x3a #x1e #x6c #x00 #x16 #xde #x31 #xac #x4e #xed #x5f
     #xa4 #x7e #xc9 #x40 #x3b #x64 #xe8 #x09 #xff #x1f #x7f #xac
     #x72 #x13 #xf7 #x20 #x00 #x6d)))

; S521.response.other
(assert-event
 (equal (r2ps-jose-concat-other-info *r2ps-jose-a256gcm-algorithm-id*
            *w66-s521-ctx* *w66-s521-cid* 32)
   '(#x00 #x00 #x00 #x07 #x41 #x32 #x35 #x36 #x47 #x43 #x4d #x00
     #x00 #x00 #x05 #x63 #x61 #x66 #xc3 #xa9 #x00 #x00 #x00 #x02
     #x63 #x31 #x00 #x00 #x01 #x00)))

; S521.response.cek
(assert-event
 (equal (r2ps-jose-a256gcm-key *w66-s521-response-z*
            *w66-s521-ctx* *w66-s521-cid*)
   '(#x8c #x7a #xd6 #xd4 #x8e #xed #x0a #xcd #xd7 #x7a #x43 #xeb
     #x4f #x68 #x50 #x72 #x35 #xda #x2c #xb4 #x30 #x93 #xad #x5f
     #xad #x68 #xdd #x24 #x0d #x97 #xf9 #x81)))


; DE-PWD. The input is the fixed UTF-8 example ending with Greek pi.

(defconst *w66-s521-dst*
  (r2ps-kat-ascii "R2PS-1.0-DE-PWD-P521_XMD:SHA-512_SSWU_RO_"))

; S521.de.dst
(assert-event
 (equal *w66-s521-dst*
   '(#x52 #x32 #x50 #x53 #x2d #x31 #x2e #x30 #x2d #x44 #x45 #x2d
     #x50 #x57 #x44 #x2d #x50 #x35 #x32 #x31 #x5f #x58 #x4d #x44
     #x3a #x53 #x48 #x41 #x2d #x35 #x31 #x32 #x5f #x53 #x53 #x57
     #x55 #x5f #x52 #x4f #x5f)))

(defconst *w66-s521-point*
  (p521-hash-to-curve '(#x74 #x65 #x73 #x74 #x2d #xcf #x80) *w66-s521-dst*))

; S521.de.px
(assert-event
 (equal (unpackbv 66 8 (car *w66-s521-point*))
   '(#x01 #x69 #xb6 #x4b #x85 #xa3 #xa1 #x09 #x2b #x39 #x1d #x62
     #x60 #xe1 #xa0 #xc7 #xc8 #x95 #x6d #x36 #xe6 #x61 #xd5 #xff
     #x93 #x74 #x17 #xbc #x23 #xba #x3a #xac #x54 #xe9 #xd3 #x20
     #xdf #x87 #xf2 #x36 #xea #xb8 #xda #xb2 #x9a #xdc #x2b #x08
     #xcf #xe1 #x4e #xfd #x09 #x28 #xcd #x73 #x3c #xe4 #xe4 #x81
     #xc3 #xb1 #xbb #x91 #xb6 #xa3)))

; S521.de.py
(assert-event
 (equal (unpackbv 66 8 (cdr *w66-s521-point*))
   '(#x00 #x9b #x72 #xd1 #xd1 #x94 #xc6 #x59 #x18 #x21 #x86 #x20
     #x4c #x57 #x6d #x39 #x26 #xce #x44 #xea #xcb #x27 #x01 #x12
     #xdb #x0d #x6b #x06 #xc7 #x8b #x27 #x01 #x70 #x50 #xee #xe8
     #x16 #x52 #x9a #xd2 #xfa #x75 #xdf #x80 #xad #x80 #xd4 #x85
     #x0b #x4b #xa8 #x33 #xb7 #xe6 #xad #x79 #xc8 #xfe #xf0 #x5e
     #xab #xf7 #xf8 #x80 #xd3 #xed)))

(defconst *w66-s521-de-ikm*
  (p521-ecdh #x1d *w66-s521-point*))

; S521.de.ikm
(assert-event
 (equal *w66-s521-de-ikm*
   '(#x01 #x8e #xe6 #xf8 #x1f #xd9 #x56 #x21 #x48 #xae #x01 #x61
     #xe0 #xc1 #x11 #x7d #x64 #x7c #x49 #xfa #x61 #x59 #x75 #x1e
     #x58 #xbf #x78 #x85 #x34 #x5a #x6f #x7b #xae #x5c #xb1 #x00
     #x61 #x45 #x4b #x1a #x01 #x42 #x3f #x6b #x60 #x3e #x54 #xb0
     #x45 #xaf #xaf #xf0 #xd8 #x6c #x45 #x7b #xb4 #xd6 #x54 #x1d
     #xcf #xa5 #xde #x9a #x37 #x2a)))

(defconst *w66-s521-de-info*
  (append (r2ps-lp-encode *w66-s521-ctx*)
          (r2ps-lp-encode *w66-s521-cid*)))

; S521.de.info
(assert-event
 (equal *w66-s521-de-info*
   '(#x00 #x00 #x00 #x05 #x63 #x61 #x66 #xc3 #xa9 #x00 #x00 #x00
     #x02 #x63 #x31)))

(defconst *w66-s521-de-prk*
  (r2ps-hkdf-extract :sha512 (repeat 64 0) *w66-s521-de-ikm*))

; S521.de.prk
(assert-event
 (equal *w66-s521-de-prk*
   '(#x92 #x12 #xfc #x01 #x5e #xe6 #xf5 #x0a #x02 #x63 #xc8 #x87
     #xff #xff #x31 #x20 #x66 #xc9 #xb1 #x70 #x51 #x14 #x4b #x23
     #x07 #x62 #x01 #xb9 #x3c #x8f #x87 #x2d #xb2 #x5d #xd0 #x58
     #x16 #x2e #x80 #x4d #x93 #x48 #xb2 #xc1 #xf2 #xa3 #x27 #xb0
     #x21 #xf2 #x10 #xce #x00 #x36 #x93 #x2b #xc8 #x13 #xd0 #x39
     #x56 #xfb #xa6 #x43)))

; S521.de.pwd
(assert-event
 (equal (r2ps-hkdf-expand :sha512 *w66-s521-de-prk* *w66-s521-de-info* 32)
   '(#x44 #xbf #x87 #xca #x3c #x52 #x73 #xe4 #xb8 #xd1 #x92 #x22
     #x36 #x59 #x6d #x87 #x9f #xc1 #x4a #xb2 #xf8 #xb3 #x8b #x5d
     #x11 #x59 #x73 #x12 #x50 #xf6 #x72 #x64)))
