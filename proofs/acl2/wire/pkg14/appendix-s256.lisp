; W6.6. S256 fixed public examples from the W2.5 draft appendix.
; Expected octets follow proofs/report/w2.5/acl2.txt at 0d6f046.
; Each named field is checked independently, including leading zeroes.
(in-package "ACL2")

(include-book "../../attachments/pkg1/kdf/hkdf")
(include-book "../../attachments/pkg4/ec/ecdh")
(include-book "../../attachments/pkg4/kdf/concat-kdf")
(include-book "../../attachments/pkg5/hash-to-curve")
(include-book "../../attachments/pkg5/rfc9380-test-support")

; Existing Kestrel Pratt certificate supplies the fast primality check
; for the generic SWU and curve operation guards. Keep P-384 and P-521.
(merge-io-pairs dm::primep
  (include-book "kestrel/crypto/primes/nist-p-256-base-prime" :dir :system))

; Shared input octets. Client c1 and context cafe with final UTF-8 e acute.

(defconst *w66-s256-cid*
  (r2ps-kat-ascii "c1"))

(defconst *w66-s256-ctx*
  '(#x63 #x61 #x66 #xc3 #xa9))


; P-256 public domain constants from the fixed W2.5 p256.lsp fixture.

(defconst *w66-s256-p*
  #xffffffff00000001000000000000000000000000ffffffffffffffffffffffff)

(defconst *w66-s256-a*
  (- *w66-s256-p* 3))

(defconst *w66-s256-b*
  #x5ac635d8aa3a93e7b3ebbd55769886bc651d06b0cc53b0f63bce3c3e27d2604b)

(defconst *w66-s256-g*
  (cons #x6b17d1f2e12c4247f8bce6e563a440f277037d812deb33a0f4a13945d898c296
        #x4fe342e2fe1a7f9b8ee7eb4a7c0f9e162bce33576b315ececbb6406837bf51f5))


; ECDH-ES request. PartyUInfo and PartyVInfo are decoded octets.

(defconst *w66-s256-request-peer*
  (ecurve::curve-scalar-* #x13 *w66-s256-g*
      *w66-s256-p* *w66-s256-a* *w66-s256-b*))

(defconst *w66-s256-request-point*
  (ecurve::curve-scalar-* #x11 *w66-s256-request-peer*
      *w66-s256-p* *w66-s256-a* *w66-s256-b*))

(defconst *w66-s256-request-z*
  (unpackbv 32 8 (car *w66-s256-request-point*)))

; S256.request.z
(assert-event
 (equal *w66-s256-request-z*
   '(#xa9 #xe5 #x74 #xa7 #xc3 #x05 #x3f #xed #xff #x6f #x4a #x24
     #x17 #x01 #x0a #x07 #xbf #x5a #x8c #x07 #x57 #xde #xe1 #xfc
     #x8d #x05 #xad #x40 #x59 #x8e #x50 #x3d)))

; S256.request.other
(assert-event
 (equal (r2ps-jose-concat-other-info *r2ps-jose-a256gcm-algorithm-id*
            *w66-s256-cid* *w66-s256-ctx* 32)
   '(#x00 #x00 #x00 #x07 #x41 #x32 #x35 #x36 #x47 #x43 #x4d #x00
     #x00 #x00 #x02 #x63 #x31 #x00 #x00 #x00 #x05 #x63 #x61 #x66
     #xc3 #xa9 #x00 #x00 #x01 #x00)))

; S256.request.cek
(assert-event
 (equal (r2ps-jose-a256gcm-key *w66-s256-request-z*
            *w66-s256-cid* *w66-s256-ctx*)
   '(#x5e #x0d #xa3 #xb7 #x54 #x49 #xd5 #x86 #x50 #x2a #x72 #xec
     #x61 #x3e #x80 #xa1 #x65 #x1b #x50 #x6b #x4a #x47 #x0b #x3d
     #x02 #x50 #xdd #xf8 #x80 #x8a #x0e #x53)))


; ECDH-ES response. PartyUInfo and PartyVInfo are decoded octets.

(defconst *w66-s256-response-peer*
  (ecurve::curve-scalar-* #x1d *w66-s256-g*
      *w66-s256-p* *w66-s256-a* *w66-s256-b*))

(defconst *w66-s256-response-point*
  (ecurve::curve-scalar-* #x17 *w66-s256-response-peer*
      *w66-s256-p* *w66-s256-a* *w66-s256-b*))

(defconst *w66-s256-response-z*
  (unpackbv 32 8 (car *w66-s256-response-point*)))

; S256.response.z
(assert-event
 (equal *w66-s256-response-z*
   '(#x8f #x8e #x33 #x7b #x79 #x34 #x36 #x0f #xae #x4c #x6d #xbc
     #x12 #x7c #x52 #xf9 #xc1 #x3a #x8e #x78 #x64 #x24 #xa7 #x5d
     #x36 #x7f #xd1 #x3c #xea #x35 #x18 #x8c)))

; S256.response.other
(assert-event
 (equal (r2ps-jose-concat-other-info *r2ps-jose-a256gcm-algorithm-id*
            *w66-s256-ctx* *w66-s256-cid* 32)
   '(#x00 #x00 #x00 #x07 #x41 #x32 #x35 #x36 #x47 #x43 #x4d #x00
     #x00 #x00 #x05 #x63 #x61 #x66 #xc3 #xa9 #x00 #x00 #x00 #x02
     #x63 #x31 #x00 #x00 #x01 #x00)))

; S256.response.cek
(assert-event
 (equal (r2ps-jose-a256gcm-key *w66-s256-response-z*
            *w66-s256-ctx* *w66-s256-cid*)
   '(#xc3 #x6d #xb9 #x54 #xa4 #x6f #xa5 #x7d #xe0 #xe1 #xb0 #x0f
     #x13 #xd4 #x2d #xc3 #x79 #x34 #x0c #x18 #x25 #xfc #x85 #x6a
     #xa6 #xd0 #xe9 #xca #x73 #xdc #x11 #x7e)))


; DE-PWD. The input is the fixed UTF-8 example ending with Greek pi.

(defconst *w66-s256-dst*
  (r2ps-kat-ascii "R2PS-1.0-DE-PWD-P256_XMD:SHA-256_SSWU_RO_"))

; S256.de.dst
(assert-event
 (equal *w66-s256-dst*
   '(#x52 #x32 #x50 #x53 #x2d #x31 #x2e #x30 #x2d #x44 #x45 #x2d
     #x50 #x57 #x44 #x2d #x50 #x32 #x35 #x36 #x5f #x58 #x4d #x44
     #x3a #x53 #x48 #x41 #x2d #x32 #x35 #x36 #x5f #x53 #x53 #x57
     #x55 #x5f #x52 #x4f #x5f)))

; The attachment books specialize P-384 and P-521 only. Here the
; two 48-octet blocks use the existing generic primitives on this
; one input. No host Lisp or supplied intermediate point is used.
(defconst *w66-s256-uniform*
  (r2ps-expand-message-xmd :sha256 '(#x74 #x65 #x73 #x74 #x2d #xcf #x80)
    *w66-s256-dst* 96))

(defconst *w66-s256-root*
  (swu-root-candidate 10 *w66-s256-p*))

(defconst *w66-s256-u0*
  (mod (r2ps-h2c-os2ip-acc (take 48 *w66-s256-uniform*) 0) *w66-s256-p*))

(defconst *w66-s256-q0*
  (swu-map *w66-s256-u0* *w66-s256-p* *w66-s256-a* *w66-s256-b*
    (- *w66-s256-p* 10) *w66-s256-root*))

(defconst *w66-s256-u1*
  (mod (r2ps-h2c-os2ip-acc (nthcdr 48 *w66-s256-uniform*) 0) *w66-s256-p*))

(defconst *w66-s256-q1*
  (swu-map *w66-s256-u1* *w66-s256-p* *w66-s256-a* *w66-s256-b*
    (- *w66-s256-p* 10) *w66-s256-root*))

(defconst *w66-s256-point*
  (ecurve::curve-group-+ *w66-s256-q0* *w66-s256-q1*
    *w66-s256-p* *w66-s256-a* *w66-s256-b*))

(defconst *w66-s256-de-point*
  (ecurve::curve-scalar-* #x1d *w66-s256-point*
      *w66-s256-p* *w66-s256-a* *w66-s256-b*))

; S256.de.px
(assert-event
 (equal (unpackbv 32 8 (car *w66-s256-point*))
   '(#x71 #x90 #xa2 #xf4 #x87 #xd1 #xae #x74 #xf1 #x7a #x9e #x7d
     #xce #xbc #xd2 #x92 #x7b #x23 #x6a #xf4 #x27 #xeb #x22 #xae
     #x60 #x80 #x76 #x53 #x53 #xcc #x2d #x2d)))

; S256.de.py
(assert-event
 (equal (unpackbv 32 8 (cdr *w66-s256-point*))
   '(#xa3 #x6a #x97 #x36 #xdb #x89 #x5c #xe6 #xd1 #x20 #xfa #xe8
     #x73 #x34 #x1c #xd7 #x6b #x96 #xfe #x2d #x89 #xc8 #xb8 #xe1
     #x98 #x30 #x7d #xd0 #x93 #xc3 #x62 #x2c)))

(defconst *w66-s256-de-ikm*
  (unpackbv 32 8 (car *w66-s256-de-point*)))

; S256.de.ikm
(assert-event
 (equal *w66-s256-de-ikm*
   '(#xcc #x3e #x41 #xef #x63 #x09 #xc7 #xd1 #xa4 #x5d #x96 #x23
     #x53 #x3f #xbb #x80 #x1b #x8a #xf9 #xed #x74 #x72 #x41 #x26
     #xca #x85 #xf4 #xc7 #x65 #x32 #x4c #xb2)))

(defconst *w66-s256-de-info*
  (append (r2ps-lp-encode *w66-s256-ctx*)
          (r2ps-lp-encode *w66-s256-cid*)))

; S256.de.info
(assert-event
 (equal *w66-s256-de-info*
   '(#x00 #x00 #x00 #x05 #x63 #x61 #x66 #xc3 #xa9 #x00 #x00 #x00
     #x02 #x63 #x31)))

(defconst *w66-s256-de-prk*
  (r2ps-hkdf-extract :sha256 (repeat 32 0) *w66-s256-de-ikm*))

; S256.de.prk
(assert-event
 (equal *w66-s256-de-prk*
   '(#x2c #xc3 #x28 #xd5 #x27 #xda #xbd #xa9 #xe7 #x0b #xf2 #x61
     #x1c #x4f #xed #x46 #x36 #x86 #xf2 #x9c #x9f #x2c #x0c #x3c
     #x51 #x70 #xea #x27 #xd4 #x21 #x1d #x75)))

; S256.de.pwd
(assert-event
 (equal (r2ps-hkdf-expand :sha256 *w66-s256-de-prk* *w66-s256-de-info* 32)
   '(#x8d #x38 #xc5 #xcd #x3b #x66 #xf0 #x82 #x70 #xe9 #x53 #x4d
     #x95 #xaf #x63 #xba #xbf #x32 #x02 #x2a #x42 #xc5 #xa4 #xb2
     #xd2 #x4e #x90 #x3a #x17 #x70 #xcd #xe3)))
