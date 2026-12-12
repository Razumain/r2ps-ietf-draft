; RFC 9380 Appendix K.1--K.3. Source fixtures from cfrg/draft-irtf-cfrg-hash-to-curve,
; commit 664b13592116cecc9e52fb192dcde0ade36f904e, poc/vectors/.
; expand_message_xmd_SHA256_256.json
; expand_message_xmd_SHA256_38.json
; expand_message_xmd_SHA512_38.json
(in-package "ACL2")
(include-book "rfc9380-test-support")
(include-book "expand-message-xmd")

(defconst *r2ps-kat-dst-expand-message-xmd-sha256-256* (r2ps-kat-ascii "QUUX-V01-CS02-with-expander-SHA256-128-long-DST-1111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111"))

; Fixture 1
(assert-event (equal (r2ps-expand-message-xmd :sha256 (r2ps-kat-ascii "") *r2ps-kat-dst-expand-message-xmd-sha256-256* 32)
  '(#xe8 #xdc #x0c #x8b #x68 #x6b #x7e #xf2 #x07 #x40 #x86 #xfb #xdd #x2f #x30 #xe3
    #xf8 #xbf #xbd #x3b #xdf #x17 #x7f #x73 #xf0 #x4b #x97 #xce #x61 #x8a #x3e #xd3)))

; Fixture 2
(assert-event (equal (r2ps-expand-message-xmd :sha256 (r2ps-kat-ascii "abc") *r2ps-kat-dst-expand-message-xmd-sha256-256* 32)
  '(#x52 #xdb #xf4 #xf3 #x6c #xf5 #x60 #xfc #xa5 #x7d #xed #xec #x2a #xd9 #x24 #xee
    #x9c #x26 #x63 #x41 #xd8 #xf3 #xd6 #xaf #xe5 #x17 #x17 #x33 #xb1 #x6b #xbb #x12)))

; Fixture 3
(assert-event (equal (r2ps-expand-message-xmd :sha256 (r2ps-kat-ascii "abcdef0123456789") *r2ps-kat-dst-expand-message-xmd-sha256-256* 32)
  '(#x35 #x38 #x7d #xcf #x22 #x61 #x8f #x37 #x28 #xe6 #xc6 #x86 #x49 #x0f #x8b #x43
    #x1f #x76 #x55 #x0b #x0b #x2c #x61 #xcb #xc1 #xce #x70 #x01 #x53 #x6f #x45 #x21)))

; Fixture 4
(assert-event (equal (r2ps-expand-message-xmd :sha256 (r2ps-kat-ascii "q128_qqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqq") *r2ps-kat-dst-expand-message-xmd-sha256-256* 32)
  '(#x01 #xb6 #x37 #x61 #x2b #xb1 #x8e #x84 #x00 #x28 #xbe #x90 #x0a #x83 #x3a #x74
    #x41 #x41 #x40 #xdd #xe0 #xc4 #x75 #x4c #x19 #x85 #x32 #xc3 #xa0 #xba #x42 #xbc)))

; Fixture 5
(assert-event (equal (r2ps-expand-message-xmd :sha256 (r2ps-kat-ascii "a512_aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa") *r2ps-kat-dst-expand-message-xmd-sha256-256* 32)
  '(#x20 #xcc #xe7 #x03 #x3c #xab #xc5 #x46 #x07 #x43 #x18 #x0b #xe6 #xfa #x8a #xac
    #x5a #x10 #x3f #x56 #xd4 #x81 #xcf #x36 #x9a #x8a #xcc #xc0 #xc3 #x74 #x43 #x1b)))

; Fixture 6
(assert-event (equal (r2ps-expand-message-xmd :sha256 (r2ps-kat-ascii "") *r2ps-kat-dst-expand-message-xmd-sha256-256* 128)
  '(#x14 #x60 #x4d #x85 #x43 #x2c #x68 #xb7 #x57 #xe4 #x85 #xc8 #x89 #x4d #xb3 #x11
    #x79 #x92 #xfc #x57 #xe0 #xe1 #x36 #xf7 #x1a #xd9 #x87 #xf7 #x89 #xa0 #xab #xc2
    #x87 #xc4 #x78 #x76 #x97 #x8e #x23 #x88 #xa0 #x2a #xf8 #x6b #x1e #x8d #x13 #x42
    #xe5 #xce #x4f #x7a #xaa #x07 #xa8 #x73 #x21 #xe6 #x91 #xf6 #xfb #xa7 #xe0 #x07
    #x2e #xec #xc1 #x21 #x8a #xeb #xb8 #x9f #xb1 #x4a #x06 #x62 #x32 #x2d #x5e #xdb
    #xd8 #x73 #xf0 #xeb #x35 #x26 #x01 #x45 #xcd #x4e #x64 #xf7 #x48 #xc5 #xdf #xe6
    #x05 #x67 #xe1 #x26 #x60 #x4b #xca #xb1 #xa3 #xee #x2d #xc0 #x77 #x81 #x02 #xae
    #x8a #x5c #xfd #x14 #x29 #xeb #xc0 #xfa #x6b #xf1 #xa5 #x3c #x36 #xf5 #x5d #xfc)))

; Fixture 7
(assert-event (equal (r2ps-expand-message-xmd :sha256 (r2ps-kat-ascii "abc") *r2ps-kat-dst-expand-message-xmd-sha256-256* 128)
  '(#x1a #x30 #xa5 #xe3 #x6f #xbd #xb8 #x70 #x77 #x55 #x2b #x9d #x18 #xb9 #xf0 #xae
    #xe1 #x6e #x80 #x18 #x1d #x5b #x95 #x1d #x04 #x71 #xd5 #x5b #x66 #x68 #x49 #x14
    #xae #xf8 #x7d #xbb #x36 #x26 #xea #xab #xf5 #xde #xd8 #xcd #x06 #x86 #x56 #x7e
    #x50 #x38 #x53 #xe5 #xc8 #x4c #x25 #x9b #xa0 #xef #xc3 #x7f #x71 #xc8 #x39 #xda
    #x21 #x29 #xfe #x81 #xaf #xda #xec #x7f #xbd #xc0 #xcc #xd4 #xc7 #x94 #x72 #x7a
    #x17 #xc0 #xd2 #x0f #xf0 #xea #x55 #xe1 #x38 #x9d #x69 #x82 #xd1 #x24 #x1c #xb8
    #xd1 #x65 #x76 #x2d #xbc #x39 #xfb #x0c #xee #x44 #x74 #xd2 #xcb #xbd #x46 #x8a
    #x83 #x5a #xe5 #xb2 #xf2 #x0e #x4f #x95 #x9f #x56 #xab #x24 #xcd #x6f #xe2 #x67)))

; Fixture 8
(assert-event (equal (r2ps-expand-message-xmd :sha256 (r2ps-kat-ascii "abcdef0123456789") *r2ps-kat-dst-expand-message-xmd-sha256-256* 128)
  '(#xd2 #xec #xef #x36 #x35 #xd2 #x39 #x7f #x34 #xa9 #xf8 #x64 #x38 #xd7 #x72 #xdb
    #x19 #xff #xe9 #x92 #x4e #x28 #xa1 #xca #xf6 #xf1 #xc8 #xf1 #x56 #x03 #xd4 #x02
    #x8f #x40 #x89 #x10 #x44 #xe5 #xc7 #xe3 #x9e #xbb #x9b #x31 #x33 #x99 #x79 #xff
    #x33 #xa4 #x24 #x92 #x06 #xf6 #x7d #x4a #x1e #x7c #x76 #x54 #x10 #xbc #xd2 #x49
    #xad #x78 #xd4 #x07 #xe3 #x03 #x67 #x59 #x18 #xf2 #x0f #x26 #xce #x6d #x70 #x27
    #xed #x37 #x74 #x51 #x2e #xf5 #xb0 #x0d #x81 #x6e #x51 #xbf #xcc #x96 #xc3 #x53
    #x96 #x01 #xfa #x48 #xef #x1c #x07 #xe4 #x94 #xbd #xc3 #x70 #x54 #xba #x96 #xec
    #xb9 #xdb #xd6 #x66 #x41 #x7e #x3d #xe2 #x89 #xd4 #xf4 #x24 #xf5 #x02 #xa9 #x82)))

; Fixture 9
(assert-event (equal (r2ps-expand-message-xmd :sha256 (r2ps-kat-ascii "q128_qqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqq") *r2ps-kat-dst-expand-message-xmd-sha256-256* 128)
  '(#xed #x6e #x8c #x03 #x6d #xf9 #x01 #x11 #x41 #x04 #x31 #x43 #x1a #x23 #x2d #x41
    #xa3 #x2c #x86 #xe2 #x96 #xc0 #x5d #x42 #x6e #x5f #x44 #xe7 #x5b #x9a #x50 #xd3
    #x35 #xb2 #x41 #x2b #xc6 #xc9 #x1e #x0a #x6d #xc1 #x31 #xde #x09 #xc4 #x31 #x10
    #xd9 #x18 #x0d #x0a #x70 #xf0 #xd6 #x28 #x9c #xb4 #xe4 #x3b #x05 #xf7 #xee #x5e
    #x9b #x3f #x42 #xa1 #xfa #xd0 #xf3 #x1b #xac #x6a #x62 #x5b #x3b #x5c #x50 #xe3
    #xa8 #x33 #x16 #x78 #x3b #x64 #x9e #x5e #xcc #x9d #x3b #x1d #x94 #x71 #xcb #x50
    #x24 #xb7 #xcc #xf4 #x0d #x41 #xd1 #x75 #x1a #x04 #xca #x03 #x56 #x54 #x8b #xc6
    #xe7 #x03 #xfc #xa0 #x2a #xb5 #x21 #xb5 #x05 #xe8 #xe4 #x56 #x00 #x50 #x8d #x32)))

; Fixture 10
(assert-event (equal (r2ps-expand-message-xmd :sha256 (r2ps-kat-ascii "a512_aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa") *r2ps-kat-dst-expand-message-xmd-sha256-256* 128)
  '(#x78 #xb5 #x3f #x24 #x13 #xf3 #xc6 #x88 #xf0 #x77 #x32 #xc1 #x0e #x5c #xed #x29
    #xa1 #x7c #x6a #x16 #xf7 #x17 #x17 #x9f #xfb #xe3 #x8d #x92 #xd6 #xc9 #xec #x29
    #x65 #x02 #xeb #x98 #x89 #xaf #x83 #xa1 #x92 #x8c #xd1 #x62 #xe8 #x45 #xb0 #xd3
    #xc5 #x42 #x4e #x83 #x28 #x0f #xed #x3d #x10 #xcf #xfb #x2f #x84 #x31 #xf1 #x4e
    #x7a #x23 #xf4 #xc6 #x88 #x19 #xd4 #x06 #x17 #x58 #x9e #x4c #x41 #x16 #x9d #x0b
    #x56 #xe0 #xe3 #x53 #x5b #xe1 #xfd #x71 #xfb #xb0 #x8b #xb7 #x0c #x5b #x5f #xfe
    #xd9 #x53 #xd6 #xc1 #x4b #xf7 #x61 #x8b #x35 #xfc #x1f #x4c #x4b #x30 #x53 #x82
    #x36 #xb4 #xb0 #x8c #x9f #xbf #x90 #x46 #x24 #x47 #xa8 #xad #xa6 #x0b #xe4 #x95)))

(defconst *r2ps-kat-dst-expand-message-xmd-sha256-38* (r2ps-kat-ascii "QUUX-V01-CS02-with-expander-SHA256-128"))

; Fixture 1
(assert-event (equal (r2ps-expand-message-xmd :sha256 (r2ps-kat-ascii "") *r2ps-kat-dst-expand-message-xmd-sha256-38* 32)
  '(#x68 #xa9 #x85 #xb8 #x7e #xb6 #xb4 #x69 #x52 #x12 #x89 #x11 #xf2 #xa4 #x41 #x2b
    #xbc #x30 #x2a #x9d #x75 #x96 #x67 #xf8 #x7f #x7a #x21 #xd8 #x03 #xf0 #x72 #x35)))

; Fixture 2
(assert-event (equal (r2ps-expand-message-xmd :sha256 (r2ps-kat-ascii "abc") *r2ps-kat-dst-expand-message-xmd-sha256-38* 32)
  '(#xd8 #xcc #xab #x23 #xb5 #x98 #x5c #xce #xa8 #x65 #xc6 #xc9 #x7b #x6e #x5b #x83
    #x50 #xe7 #x94 #xe6 #x03 #xb4 #xb9 #x79 #x02 #xf5 #x3a #x8a #x0d #x60 #x56 #x15)))

; Fixture 3
(assert-event (equal (r2ps-expand-message-xmd :sha256 (r2ps-kat-ascii "abcdef0123456789") *r2ps-kat-dst-expand-message-xmd-sha256-38* 32)
  '(#xef #xf3 #x14 #x87 #xc7 #x70 #xa8 #x93 #xcf #xb3 #x6f #x91 #x2f #xbf #xcb #xff
    #x40 #xd5 #x66 #x17 #x71 #xca #x4b #x2c #xb4 #xea #xfe #x52 #x43 #x33 #xf5 #xc1)))

; Fixture 4
(assert-event (equal (r2ps-expand-message-xmd :sha256 (r2ps-kat-ascii "q128_qqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqq") *r2ps-kat-dst-expand-message-xmd-sha256-38* 32)
  '(#xb2 #x3a #x1d #x2b #x4d #x97 #xb2 #xef #x77 #x85 #x56 #x2a #x7e #x8b #xac #x7e
    #xed #x54 #xed #x6e #x97 #xe2 #x9a #xa5 #x1b #xfe #x3f #x12 #xdd #xad #x1f #xf9)))

; Fixture 5
(assert-event (equal (r2ps-expand-message-xmd :sha256 (r2ps-kat-ascii "a512_aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa") *r2ps-kat-dst-expand-message-xmd-sha256-38* 32)
  '(#x46 #x23 #x22 #x7b #xcc #x01 #x29 #x3b #x8c #x13 #x0b #xf7 #x71 #xda #x8c #x29
    #x8d #xed #xe7 #x38 #x32 #x43 #xdc #x09 #x93 #xd2 #xd9 #x48 #x23 #x95 #x8c #x4c)))

; Fixture 6
(assert-event (equal (r2ps-expand-message-xmd :sha256 (r2ps-kat-ascii "") *r2ps-kat-dst-expand-message-xmd-sha256-38* 128)
  '(#xaf #x84 #xc2 #x7c #xcf #xd4 #x5d #x41 #x91 #x4f #xdf #xf5 #xdf #x25 #x29 #x3e
    #x22 #x1a #xfc #x53 #xd8 #xad #x2a #xc0 #x6d #x5e #x3e #x29 #x48 #x5d #xad #xbe
    #xe0 #xd1 #x21 #x58 #x77 #x13 #xa3 #xe0 #xdd #x4d #x5e #x69 #xe9 #x3e #xb7 #xcd
    #x4f #x5d #xf4 #xcd #x10 #x3e #x18 #x8c #xf6 #x0c #xb0 #x2e #xdc #x3e #xdf #x18
    #xed #xa8 #x57 #x6c #x41 #x2b #x18 #xff #xb6 #x58 #xe3 #xdd #x6e #xc8 #x49 #x46
    #x9b #x97 #x9d #x44 #x4c #xf7 #xb2 #x69 #x11 #xa0 #x8e #x63 #xcf #x31 #xf9 #xdc
    #xc5 #x41 #x70 #x8d #x34 #x91 #x18 #x44 #x72 #xc2 #xc2 #x9b #xb7 #x49 #xd4 #x28
    #x6b #x00 #x4c #xeb #x5e #xe6 #xb9 #xa7 #xfa #x5b #x64 #x6c #x99 #x3f #x0c #xed)))

; Fixture 7
(assert-event (equal (r2ps-expand-message-xmd :sha256 (r2ps-kat-ascii "abc") *r2ps-kat-dst-expand-message-xmd-sha256-38* 128)
  '(#xab #xba #x86 #xa6 #x12 #x9e #x36 #x6f #xc8 #x77 #xaa #xb3 #x2f #xc4 #xff #xc7
    #x01 #x20 #xd8 #x99 #x6c #x88 #xae #xe2 #xfe #x4b #x32 #xd6 #xc7 #xb6 #x43 #x7a
    #x64 #x7e #x6c #x31 #x63 #xd4 #x0b #x76 #xa7 #x3c #xf6 #xa5 #x67 #x4e #xf1 #xd8
    #x90 #xf9 #x5b #x66 #x4e #xe0 #xaf #xa5 #x35 #x9a #x5c #x4e #x07 #x98 #x56 #x35
    #xbb #xec #xba #xc6 #x5d #x74 #x7d #x3d #x2d #xa7 #xec #x2b #x82 #x21 #xb1 #x7b
    #x0c #xa9 #xdc #x8a #x1a #xc1 #xc0 #x7e #xa6 #xa1 #xe6 #x05 #x83 #xe2 #xcb #x00
    #x05 #x8e #x77 #xb7 #xb7 #x2a #x29 #x84 #x25 #xcd #x1b #x94 #x1a #xd4 #xec #x65
    #xe8 #xaf #xc5 #x03 #x03 #xa2 #x2c #x0f #x99 #xb0 #x50 #x9b #x4c #x89 #x5f #x40)))

; Fixture 8
(assert-event (equal (r2ps-expand-message-xmd :sha256 (r2ps-kat-ascii "abcdef0123456789") *r2ps-kat-dst-expand-message-xmd-sha256-38* 128)
  '(#xef #x90 #x4a #x29 #xbf #xfc #x4c #xf9 #xee #x82 #x83 #x24 #x51 #xc9 #x46 #xac
    #x3c #x8f #x80 #x58 #xae #x97 #xd8 #xd6 #x29 #x83 #x1a #x74 #xc6 #x57 #x2b #xd9
    #xeb #xd0 #xdf #x63 #x5c #xd1 #xf2 #x08 #xe2 #x03 #x8e #x76 #x0c #x49 #x94 #x98
    #x4c #xe7 #x3f #x0d #x55 #xea #x9f #x22 #xaf #x83 #xba #x47 #x34 #x56 #x9d #x4b
    #xc9 #x5e #x18 #x35 #x0f #x74 #x0c #x07 #xee #xf6 #x53 #xcb #xb9 #xf8 #x79 #x10
    #xd8 #x33 #x75 #x18 #x25 #xf0 #xeb #xef #xa1 #xab #xe5 #x42 #x0b #xb5 #x2b #xe1
    #x4c #xf4 #x89 #xb3 #x7f #xe1 #xa7 #x2f #x7d #xe2 #xd1 #x0b #xe4 #x53 #xb2 #xc9
    #xd9 #xeb #x20 #xc7 #xe3 #xf6 #xed #xc5 #xa6 #x06 #x29 #x17 #x8d #x94 #x78 #xdf)))

; Fixture 9
(assert-event (equal (r2ps-expand-message-xmd :sha256 (r2ps-kat-ascii "q128_qqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqq") *r2ps-kat-dst-expand-message-xmd-sha256-38* 128)
  '(#x80 #xbe #x10 #x7d #x08 #x84 #xf0 #xd8 #x81 #xbb #x46 #x03 #x22 #xf0 #x44 #x3d
    #x38 #xbd #x22 #x2d #xb8 #xbd #x0b #x0a #x53 #x12 #xa6 #xfe #xdb #x49 #xc1 #xbb
    #xd8 #x8f #xd7 #x5d #x8b #x9a #x09 #x48 #x6c #x60 #x12 #x3d #xfa #x1d #x73 #xc1
    #xcc #x31 #x69 #x76 #x1b #x17 #x47 #x6d #x3c #x6b #x7c #xbb #xd7 #x27 #xac #xd0
    #xe2 #xc9 #x42 #xf4 #xdd #x96 #xae #x3d #xa5 #xde #x36 #x8d #x26 #xb3 #x22 #x86
    #xe3 #x2d #xe7 #xe5 #xa8 #xcb #x29 #x49 #xf8 #x66 #xa0 #xb8 #x0c #x58 #x11 #x6b
    #x29 #xfa #x7f #xab #xb3 #xea #x7d #x52 #x0e #xe6 #x03 #xe0 #xc2 #x5b #xca #xf0
    #xb9 #xa5 #xe9 #x2e #xc6 #xa1 #xfe #x4e #x03 #x91 #xd1 #xcd #xbc #xe8 #xc6 #x8a)))

; Fixture 10
(assert-event (equal (r2ps-expand-message-xmd :sha256 (r2ps-kat-ascii "a512_aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa") *r2ps-kat-dst-expand-message-xmd-sha256-38* 128)
  '(#x54 #x6a #xff #x54 #x44 #xb5 #xb7 #x9a #xa6 #x14 #x8b #xd8 #x17 #x28 #x70 #x4c
    #x32 #xde #xcb #x73 #xa3 #xba #x76 #xe9 #xe7 #x58 #x85 #xca #xd9 #xde #xf1 #xd0
    #x6d #x67 #x92 #xf8 #xa7 #xd1 #x27 #x94 #xe9 #x0e #xfe #xd8 #x17 #xd9 #x69 #x20
    #xd7 #x28 #x89 #x6a #x45 #x10 #x86 #x43 #x70 #xc2 #x07 #xf9 #x9b #xd4 #xa6 #x08
    #xea #x12 #x17 #x00 #xef #x01 #xed #x87 #x97 #x45 #xee #x3e #x4c #xee #xf7 #x77
    #xed #xa6 #xd9 #xe5 #xe3 #x8b #x90 #xc8 #x6e #xa6 #xfb #x0b #x36 #x50 #x4b #xa4
    #xa4 #x5d #x22 #xe8 #x6f #x6d #xb5 #xdd #x43 #xd9 #x8a #x29 #x4b #xeb #xb9 #x12
    #x5d #x5b #x79 #x4e #x9d #x2a #x81 #x18 #x10 #x66 #xeb #x95 #x49 #x66 #xa4 #x87)))

(defconst *r2ps-kat-dst-expand-message-xmd-sha512-38* (r2ps-kat-ascii "QUUX-V01-CS02-with-expander-SHA512-256"))

; Fixture 1
(assert-event (equal (r2ps-expand-message-xmd :sha512 (r2ps-kat-ascii "") *r2ps-kat-dst-expand-message-xmd-sha512-38* 32)
  '(#x6b #x9a #x73 #x12 #x41 #x1d #x92 #xf9 #x21 #xc6 #xf6 #x8c #xa0 #xb6 #x38 #x07
    #x30 #xa1 #xa4 #xd9 #x82 #xc5 #x07 #x21 #x1a #x90 #x96 #x4c #x39 #x41 #x79 #xba)))

; Fixture 2
(assert-event (equal (r2ps-expand-message-xmd :sha512 (r2ps-kat-ascii "abc") *r2ps-kat-dst-expand-message-xmd-sha512-38* 32)
  '(#x0d #xa7 #x49 #xf1 #x2f #xbe #x54 #x83 #xeb #x06 #x6a #x5f #x59 #x50 #x55 #x67
    #x9b #x97 #x6e #x93 #xab #xe9 #xbe #x6f #x0f #x63 #x18 #xbc #xe7 #xac #xa8 #xdc)))

; Fixture 3
(assert-event (equal (r2ps-expand-message-xmd :sha512 (r2ps-kat-ascii "abcdef0123456789") *r2ps-kat-dst-expand-message-xmd-sha512-38* 32)
  '(#x08 #x7e #x45 #xa8 #x6e #x29 #x39 #xee #x8b #x91 #x10 #x0a #xf1 #x58 #x3c #x49
    #x38 #xe0 #xf5 #xfc #x6c #x9d #xb4 #xb1 #x07 #xb8 #x33 #x46 #xbc #x96 #x7f #x58)))

; Fixture 4
(assert-event (equal (r2ps-expand-message-xmd :sha512 (r2ps-kat-ascii "q128_qqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqq") *r2ps-kat-dst-expand-message-xmd-sha512-38* 32)
  '(#x73 #x36 #x23 #x4e #xe9 #x98 #x39 #x02 #x44 #x0f #x6b #xc3 #x5b #x34 #x83 #x52
    #x01 #x3b #xec #xd8 #x89 #x38 #xd2 #xaf #xec #x44 #x31 #x1c #xaf #x83 #x56 #xb3)))

; Fixture 5
(assert-event (equal (r2ps-expand-message-xmd :sha512 (r2ps-kat-ascii "a512_aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa") *r2ps-kat-dst-expand-message-xmd-sha512-38* 32)
  '(#x57 #xb5 #xf7 #xe7 #x66 #xd5 #xbe #x68 #xa6 #xbf #xe1 #x76 #x8e #x3c #x2b #x7f
    #x12 #x28 #xb3 #xe4 #xb3 #x13 #x49 #x56 #xdd #x73 #xa5 #x9b #x95 #x4c #x66 #xf4)))

; Fixture 6
(assert-event (equal (r2ps-expand-message-xmd :sha512 (r2ps-kat-ascii "") *r2ps-kat-dst-expand-message-xmd-sha512-38* 128)
  '(#x41 #xb0 #x37 #xd1 #x73 #x4a #x5f #x8d #xf2 #x25 #xdd #x8c #x7d #xe3 #x8f #x85
    #x1e #xfd #xb4 #x5c #x37 #x28 #x87 #xbe #x65 #x52 #x12 #xd0 #x72 #x51 #xb9 #x21
    #xb0 #x52 #xb6 #x2e #xae #xd9 #x9b #x46 #xf7 #x2f #x2e #xf4 #xcc #x96 #xbf #xaf
    #x25 #x4e #xbb #xbe #xc0 #x91 #xe1 #xa3 #xb9 #xe4 #xfb #x5e #x5b #x61 #x9d #x2e
    #x0c #x54 #x14 #x80 #x0a #x1d #x88 #x2b #x62 #xbb #x5c #xd1 #x77 #x8f #x09 #x8b
    #x8e #xb6 #xcb #x39 #x9d #x5d #x9d #x18 #xf5 #xd5 #x84 #x2c #xf5 #xd1 #x3d #x7e
    #xb0 #x0a #x7c #xff #x85 #x9b #x60 #x5d #xa6 #x78 #xb3 #x18 #xbd #x0e #x65 #xeb
    #xff #x70 #xbe #xc8 #x8c #x75 #x3b #x15 #x9a #x80 #x5d #x2c #x89 #xc5 #x59 #x61)))

; Fixture 7
(assert-event (equal (r2ps-expand-message-xmd :sha512 (r2ps-kat-ascii "abc") *r2ps-kat-dst-expand-message-xmd-sha512-38* 128)
  '(#x7f #x1d #xdd #xd1 #x3c #x08 #xb5 #x43 #xf2 #xe2 #x03 #x7b #x14 #xce #xfb #x25
    #x5b #x44 #xc8 #x3c #xc3 #x97 #xc1 #x78 #x6d #x97 #x56 #x53 #xe3 #x6a #x6b #x11
    #xbd #xd7 #x73 #x2d #x8b #x38 #xad #xb4 #xa0 #xed #xc2 #x6a #x0c #xef #x4b #xb4
    #x52 #x17 #x13 #x54 #x56 #xe5 #x8f #xbc #xa1 #x70 #x3c #xd6 #x03 #x2c #xb1 #x34
    #x7e #xe7 #x20 #xb8 #x79 #x72 #xd6 #x3f #xbf #x23 #x25 #x87 #x04 #x3e #xd2 #x90
    #x1b #xce #x7f #x22 #x61 #x0c #x04 #x19 #x75 #x1c #x06 #x59 #x22 #xb4 #x88 #x43
    #x18 #x51 #x04 #x13 #x10 #xad #x65 #x9e #x4b #x23 #x52 #x0e #x17 #x72 #xab #x29
    #xdc #xde #xb2 #x00 #x22 #x22 #xa3 #x63 #xf0 #xc2 #xb1 #xc9 #x72 #xb3 #xef #xe1)))

; Fixture 8
(assert-event (equal (r2ps-expand-message-xmd :sha512 (r2ps-kat-ascii "abcdef0123456789") *r2ps-kat-dst-expand-message-xmd-sha512-38* 128)
  '(#x3f #x72 #x1f #x20 #x8e #x61 #x99 #xfe #x90 #x35 #x45 #xab #xc2 #x6c #x83 #x7c
    #xe5 #x9a #xc6 #xfa #x45 #x73 #x3f #x1b #xaa #xf0 #x22 #x2f #x8b #x7a #xcb #x04
    #x24 #x81 #x4f #xcb #x5e #xec #xf6 #xc1 #xd3 #x8f #x06 #xe9 #xd0 #xa6 #xcc #xfb
    #xf8 #x5a #xe6 #x12 #xab #x87 #x35 #xdf #xdf #x9c #xe8 #x4c #x37 #x2a #x77 #xc8
    #xf9 #xe1 #xc1 #xe9 #x52 #xc3 #xa6 #x1b #x75 #x67 #xdd #x06 #x93 #x01 #x6a #xf5
    #x1d #x27 #x45 #x82 #x26 #x63 #xd0 #xc2 #x36 #x7e #x3f #x4f #x0b #xed #x82 #x7f
    #xee #xcc #x2a #xaf #x98 #xc9 #x49 #xb5 #xed #x0d #x35 #xc3 #xf1 #x02 #x3d #x64
    #xad #x14 #x07 #x92 #x42 #x88 #xd3 #x66 #xea #x15 #x9f #x46 #x28 #x7e #x61 #xac)))

; Fixture 9
(assert-event (equal (r2ps-expand-message-xmd :sha512 (r2ps-kat-ascii "q128_qqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqq") *r2ps-kat-dst-expand-message-xmd-sha512-38* 128)
  '(#xb7 #x99 #xb0 #x45 #xa5 #x8c #x8d #x2b #x43 #x34 #xcf #x54 #xb7 #x82 #x60 #xb4
    #x5e #xec #x54 #x4f #x9f #x2f #xb5 #xbd #x12 #xfb #x60 #x3e #xae #xe7 #x0d #xb7
    #x31 #x7b #xf8 #x07 #xc4 #x06 #xe2 #x63 #x73 #x92 #x2b #x7b #x89 #x20 #xfa #x29
    #x14 #x27 #x03 #xdd #x52 #xbd #xf2 #x80 #x08 #x4f #xb7 #xef #x69 #xda #x78 #xaf
    #xdf #x80 #xb3 #x58 #x63 #x95 #xb4 #x33 #xdc #x66 #xcd #xe0 #x48 #xa2 #x58 #xe4
    #x76 #xa5 #x61 #xe9 #xde #xba #x70 #x60 #xaf #x40 #xad #xf3 #x0c #x64 #x24 #x9c
    #xa7 #xdd #xea #x79 #x80 #x6e #xe5 #xbe #xb9 #xa1 #x42 #x29 #x49 #x47 #x1d #x26
    #x7b #x21 #xbc #x88 #xe6 #x88 #xe4 #x01 #x40 #x87 #xa0 #xb5 #x92 #xb6 #x95 #xed)))

; Fixture 10
(assert-event (equal (r2ps-expand-message-xmd :sha512 (r2ps-kat-ascii "a512_aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa") *r2ps-kat-dst-expand-message-xmd-sha512-38* 128)
  '(#x05 #xb0 #xbf #xef #x26 #x5d #xce #xe8 #x76 #x54 #x37 #x27 #x77 #xb7 #xc4 #x41
    #x77 #xe2 #xae #x4c #x13 #xa2 #x7f #x10 #x33 #x40 #xd9 #xcd #x11 #xc8 #x6c #xb2
    #x42 #x6f #xfc #xad #x5b #xd9 #x64 #x08 #x0c #x2a #xee #x97 #xf0 #x3b #xe1 #xca
    #x18 #xe3 #x0a #x1f #x14 #xe2 #x7b #xc1 #x1e #xbb #xd6 #x50 #xf3 #x05 #x26 #x9c
    #xc9 #xfb #x1d #xb0 #x8b #xf9 #x0b #xfc #x79 #xb4 #x2a #x95 #x2b #x46 #xda #xf8
    #x10 #x35 #x9e #x7b #xc3 #x64 #x52 #x68 #x47 #x84 #xa6 #x49 #x52 #xc3 #x43 #xc5
    #x2e #x51 #x24 #xcd #x1f #x71 #xd4 #x74 #xd5 #x19 #x7f #xef #xc5 #x71 #xa9 #x29
    #x29 #xc9 #x08 #x4f #xfe #x11 #x12 #xcf #x5e #xea #x51 #x92 #xeb #xff #x33 #x0b)))
