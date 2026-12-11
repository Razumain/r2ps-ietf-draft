; C2SP/wycheproof c0cfeee0654850a5f407628a00381e6e685227cd
; testvectors_v1/hkdf_sha512_test.json, tcId 1--23.
(in-package "ACL2")
(include-book "hkdf")

; tcId 1, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '() '(#x24 #xae #xff #x26 #x45 #xe3 #xe0 #xf5 #x49 #x4a #x9a #x10 #x27 #x78 #xc4 #x3a))
  '() 20)
  '(#xdd #x25 #x99 #x84 #x0b #x09 #x69 #x9c #x62 #x00 #xb5 #xcb #xa7 #x90 #x02 #xb3
    #xaa #x75 #xc6 #x1b)))

; tcId 2, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '() '(#xa2 #x36 #x32 #xe1 #x8e #xc7 #x6b #x59 #xb1 #xc8 #x70 #x08 #xda #x3f #x8a #x7e))
  '() 42)
  '(#xc4 #xaf #x93 #xd4 #xba #xe9 #xca #x2b #x45 #xf5 #x90 #xcd #x3d #x2f #x53 #x9f
    #xf5 #x74 #x9d #x7b #x08 #x64 #xfb #xe4 #x4a #x43 #x8d #x38 #xa2 #xf8 #xe5 #xaf
    #xe0 #x16 #x41 #x14 #x5e #x38 #x9c #x98 #x97 #x66)))

; tcId 3, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '() '(#xa4 #x74 #x80 #x31 #xa1 #x4d #x3e #x6a #xaf #xe4 #x2a #xa2 #x0c #x56 #x8f #x5f))
  '() 64)
  '(#x62 #xea #x97 #xe0 #x60 #x51 #xe4 #x0b #x79 #xde #xb1 #x27 #xa4 #xda #x29 #x4f
    #x55 #x7c #xaf #xa3 #xd7 #xa9 #x0a #x75 #xc0 #x20 #x64 #x57 #x1d #xfb #xbe #x46
    #x99 #x12 #x9b #xdc #xec #x4b #x39 #xee #xd7 #x75 #x7c #xe8 #xe3 #x57 #x15 #x89
    #xf7 #xd8 #xf5 #x52 #x3c #x0d #xc3 #xfd #x6a #x56 #xb0 #x99 #xfb #x4b #xfd #x51)))

; tcId 4, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '() '(#x06 #xeb #x26 #xf8 #xcc #xf2 #x85 #x80 #xc8 #xf2 #x8d #x5b #x4d #xc4 #x7a #x49))
  '(#xd5 #xf0 #x81 #xe8 #x1e #x8c #xf9 #xde #xd1 #x99 #xf3 #xae #x43 #xc8 #x0a #x2d
    #xfe #x3d #x9c #xf2) 20)
  '(#x95 #x2b #x7d #xfa #x21 #x9f #x16 #x7a #xa8 #xa8 #x6a #x5f #x13 #x6d #xfc #x7a
    #xed #x18 #x48 #xfc)))

; tcId 5, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '() '(#xc1 #x81 #x69 #x6a #x19 #xab #x1a #x32 #xeb #x6e #x81 #xb2 #x92 #x5d #x89 #x90))
  '(#xd8 #xc8 #xde #x92 #xfe #x54 #x22 #xc9 #x82 #x59 #x96 #x35 #x4d #xb1 #x82 #x1b
    #xa4 #x3a #x81 #xac) 42)
  '(#xbd #x64 #x64 #x10 #xb4 #xef #x17 #x9e #x10 #x36 #x9d #xb6 #xd7 #xe4 #xfe #x84
    #x1e #x79 #x15 #xf8 #xae #x79 #x3b #x8f #x49 #x14 #x9c #x05 #xa0 #xce #xe6 #x91
    #xb2 #x34 #xc8 #xcb #xb5 #x1c #x8b #x03 #x8b #x7a)))

; tcId 6, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '() '(#x55 #xfb #x6d #xcc #x78 #x02 #x35 #x4e #x55 #xa4 #x5a #x6e #x41 #x85 #x8c #x05))
  '(#xdc #xd5 #x90 #xe4 #x18 #xb2 #x59 #xc6 #x4f #xb9 #xe1 #x39 #xb3 #xa1 #x28 #x0d
    #x5d #xe8 #x40 #x0b) 64)
  '(#x72 #x5a #xc2 #xb5 #x68 #xfa #x03 #x08 #xea #x6b #xae #xb2 #x17 #x5a #xe9 #xa0
    #xd4 #x1f #x8b #xe1 #xaf #x13 #x05 #x7f #x06 #x46 #xba #x56 #x38 #x9a #x8f #x1d
    #x8a #x78 #x3d #xa9 #x5f #xc7 #xee #xe4 #x89 #x7a #x0b #x15 #x80 #xf7 #x98 #x71
    #x15 #xe0 #x35 #x08 #xfe #xed #xc3 #x35 #x26 #x0a #x29 #x3f #x01 #xaf #xdb #x98)))

; tcId 7, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '(#x44 #x87 #xf5 #x38 #xb6 #x5c #x90 #x58 #x62 #x50 #x57 #xb4 #xbb #xdd #x93 #xe7) '(#xc2 #x77 #x18 #x56 #x0f #xae #x25 #x15 #xac #xb1 #x7a #x87 #x49 #x91 #xd3 #x57))
  '() 20)
  '(#x35 #xf2 #x74 #xd3 #x19 #x48 #xfc #x03 #xce #x2c #x06 #x50 #x1a #xae #xfe #x1b
    #x03 #x36 #x55 #xe8)))

; tcId 8, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '(#xc9 #x86 #x18 #xbf #xeb #x59 #x29 #x5f #x8b #xf1 #xdd #x38 #x04 #xb1 #xbf #x2c) '(#xbe #x0d #xf9 #x81 #x1a #xd0 #xbf #x3b #x08 #x35 #x8a #x3d #xc4 #xa0 #x59 #x81))
  '() 42)
  '(#xc5 #xcc #x73 #x04 #x1e #xa9 #x92 #x89 #xbf #xbc #x39 #xaa #xf6 #x45 #x95 #x12
    #x9b #x46 #x16 #x51 #xc6 #x9d #x3d #xe5 #x29 #x7d #x66 #xf8 #x44 #xb4 #xd5 #x92
    #x57 #xbe #x9a #x82 #xbd #xdf #x22 #x86 #x30 #xc8)))

; tcId 9, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '(#x12 #xe4 #xae #x51 #x53 #x28 #x98 #x3b #xab #x2d #x88 #xda #x3c #xb3 #x2a #x95) '(#x52 #x9e #x91 #xa6 #x18 #x95 #xf1 #xc4 #xce #xb5 #xb6 #x99 #x4f #x48 #x78 #x3b))
  '() 64)
  '(#x9c #x40 #xab #xb6 #x5d #x7e #xf9 #x82 #x67 #x58 #xa9 #x81 #x86 #x68 #x62 #x49
    #x07 #xb2 #xbc #x0d #x9f #xf6 #xb8 #x0d #x60 #x67 #x3d #x2f #xdd #x68 #x41 #x88
    #x74 #xf4 #x8b #xf1 #x96 #x0d #x75 #xe1 #x9c #x65 #x94 #xd7 #x07 #x9b #x6b #x01
    #x9d #x8e #x3e #xc9 #x87 #x05 #xa6 #xb4 #x88 #x6e #x12 #x2c #x9e #xab #x95 #x5e)))

; tcId 10, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '(#x68 #x5a #xc7 #xdf #x93 #x70 #x1d #x6c #x78 #xba #xbd #x84 #x78 #x61 #xbb #x3c) '(#xc3 #x60 #xe1 #x60 #x84 #xcf #xd1 #x3c #xb4 #x4b #x0d #xc0 #x2d #x86 #x65 #xde))
  '(#xe0 #xdd #xfa #xaa #xa7 #xaf #xb5 #x3f #x59 #xa0 #x07 #xa2 #x05 #xc7 #x14 #x9b
    #x5b #x5a #x72 #xbe) 20)
  '(#x17 #x40 #x8c #x6f #x8d #xd7 #xeb #x84 #x23 #x75 #x8c #xe3 #x9a #x91 #xb5 #x90
    #x20 #xf7 #xde #xbe)))

; tcId 11, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '(#x26 #x14 #xd8 #x02 #x75 #xb0 #x8a #x1c #xf9 #x0b #xae #x0e #xb6 #x07 #xd4 #xd5) '(#x0c #xbd #x13 #x6d #x66 #xd1 #x5a #x4f #xfe #xfd #xe1 #x30 #x3b #x43 #x08 #x21))
  '(#xee #x99 #x1d #xe2 #x1a #xeb #x6b #xaa #x6a #x5f #x68 #x3d #xbb #x75 #x5e #x6f
    #x80 #xdb #x1c #x1d) 42)
  '(#xe5 #x1c #x3b #xfe #x5f #x4e #x9b #x4f #xb0 #xd3 #xc3 #xa6 #x7b #xb3 #x3a #x20
    #xc2 #x88 #x80 #x0e #x03 #x70 #x76 #x21 #xcf #x14 #x3e #x85 #x81 #xd4 #x22 #xdf
    #xec #x3f #xe6 #x58 #xba #x8f #xa2 #xe3 #x5c #x2c)))

; tcId 12, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '(#x08 #xbc #x01 #xc0 #x53 #xa6 #x40 #x6c #x7c #x4a #x66 #x7c #x9b #x9b #x38 #x94) '(#x7a #x00 #x81 #x76 #x89 #xa3 #xd7 #x90 #x01 #x82 #x5a #x86 #x4c #x69 #xc1 #x20))
  '(#x96 #x7c #xcd #x75 #x39 #x5b #xe6 #xe9 #x6a #x67 #x75 #x9f #x07 #x04 #x87 #xc9
    #xe2 #x10 #x77 #x91) 64)
  '(#xae #xd9 #x87 #xbc #xc5 #xed #x33 #xc4 #xfe #xec #x7b #x28 #xaa #x9f #xe1 #xc1
    #x6b #x11 #x81 #xe0 #x0f #xf4 #x2c #x63 #xcf #x69 #x2e #xc1 #x92 #x42 #xf6 #xd4
    #x62 #x86 #x04 #xb3 #x38 #x2d #xb0 #x80 #x6d #x5e #x61 #x51 #x8f #x83 #xfc #x65
    #x1e #x6f #x3b #xd0 #xa9 #xd1 #x32 #x29 #x26 #xa7 #x68 #x69 #xb9 #x8b #x75 #xd6)))

; tcId 13, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '(#x5a #x27 #x37 #xf6 #x37 #xeb #x90 #x5b #xa5 #xa4 #x80 #xd5 #x1a #x72 #x1c #x01
    #x2f #x3f #xf9 #x70 #x1d #x9c #x4f #xa1 #x42 #x4f #x1f #x5f #x54 #x0f) '(#xd0 #x03 #xdd #x04 #x71 #x81 #xbd #x66 #x42 #x0b #x52 #x9c #x78 #xaa #xee #x1b))
  '() 20)
  '(#x16 #x64 #x1b #xfd #x5d #x6e #x55 #x51 #xca #xe1 #x16 #x51 #x8a #x26 #xa1 #xa7
    #xde #x89 #x6b #x4f)))

; tcId 14, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '(#xe2 #x14 #x1b #x0d #xc6 #x53 #x48 #x63 #x23 #x96 #xa2 #x5c #x6d #x7b #x6f #xfa
    #xbf #x55 #x68 #x65 #x32 #x54 #x4c #x35 #x18 #x60 #x63 #x5b #x7c #x86) '(#x75 #xd0 #x85 #x42 #x7d #x39 #x7b #x26 #x3f #xb3 #xc6 #xc8 #xe0 #xc4 #x0b #x6f))
  '() 42)
  '(#x28 #xad #x85 #xd7 #x13 #x23 #xbf #x73 #x11 #x96 #x31 #x24 #xb1 #x3a #x53 #x48
    #x32 #xcb #x38 #x6e #xcf #xb9 #xf3 #xa0 #x4c #x99 #x5c #xdc #x18 #x98 #x16 #xa1
    #x03 #x4a #x53 #x6c #x90 #x63 #x64 #xb7 #x53 #x38)))

; tcId 15, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '(#x70 #xb2 #xa4 #x76 #xc9 #xa8 #x0e #x52 #x35 #x2b #x50 #x39 #x01 #xa7 #xaf #xea
    #x41 #xc1 #x86 #xbd #xc8 #x72 #xd5 #x05 #x34 #x48 #x76 #x92 #x99 #xe8) '(#x63 #x98 #x40 #x79 #xa2 #x54 #x0d #x0b #xba #x5d #x27 #x00 #x64 #x21 #x04 #xc6))
  '() 64)
  '(#x45 #x05 #x10 #x8e #xf6 #x81 #xeb #x9d #x39 #xdf #xcd #x7e #x54 #xd3 #x27 #x39
    #x07 #xfb #xb0 #x6d #x46 #x8d #x8f #x3a #x2d #x2c #xcc #x01 #xcf #x17 #x92 #xfb
    #x47 #x96 #x24 #x20 #x51 #xfc #x77 #x0c #x12 #xa8 #xf7 #x82 #xdf #xe4 #x7f #x3a
    #xd0 #xc8 #x02 #x48 #xcd #x5a #xb2 #x8d #xb4 #x6c #x8e #xb2 #x7a #x21 #x53 #xd1)))

; tcId 16, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '(#xee #x9d #x00 #xf7 #xd4 #x48 #xd4 #xb3 #xa2 #x06 #xbd #x7e #x7f #xb8 #xa9 #xa6
    #x56 #x4c #xa8 #x0c #x9e #x0e #xb6 #xef #x61 #xa4 #x93 #x3c #x15 #x7c) '(#xef #x7c #x6f #xec #xad #x5a #x86 #x74 #xb6 #x5b #x78 #xc1 #xd6 #x96 #xd9 #xa0))
  '(#x35 #x05 #x4b #x81 #x77 #xe4 #xee #x42 #xe4 #xe5 #x1b #xf6 #x0e #x91 #xc3 #xf5
    #x6d #xcb #xaa #x12) 20)
  '(#x55 #x99 #x3a #x8f #x74 #x40 #x58 #x46 #xfb #xb4 #xe2 #x25 #x15 #x08 #x8d #xb8
    #xcc #x28 #x09 #x6d)))

; tcId 17, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '(#x91 #x39 #xe5 #x49 #x29 #x7e #xe2 #x6e #xae #x5a #xfe #xa7 #xee #x01 #x2e #x68
    #x3c #xd7 #xe5 #x9b #x5b #x89 #x66 #xf5 #x5f #x6d #x18 #xde #xd1 #x1c) '(#xf4 #x03 #xb6 #xc5 #x9b #xdb #x75 #x1b #x3f #x7b #x9c #x97 #xfa #xe5 #x22 #x6f))
  '(#x27 #xd0 #x6c #x3a #x2f #xdb #x5c #x97 #xde #x45 #x06 #xe1 #xbc #x13 #x11 #x99
    #x16 #x60 #xc5 #xf5) 42)
  '(#x1a #xc0 #xf3 #x89 #x93 #x69 #x50 #xaf #x70 #x5d #x58 #x72 #x95 #xa8 #x78 #x69
    #x3d #x34 #x96 #xaa #x81 #x28 #x8c #xcc #xbb #xb5 #x96 #xae #xea #xe6 #x78 #xc2
    #xe8 #x76 #x02 #xbe #xae #xa1 #x4d #xa6 #xe7 #x95)))

; tcId 18, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '(#xc2 #xa3 #xad #x9d #xb6 #x62 #x1f #xce #xb7 #x49 #x8c #x0e #x62 #x87 #x52 #x20
    #x77 #xac #xd2 #xd4 #x7b #x55 #xc0 #x9d #x52 #xe1 #x14 #x94 #x3b #x37) '(#xd5 #x15 #xf5 #x8e #xed #x42 #x8b #x2b #xac #x23 #x3c #x85 #x38 #x58 #x0e #x2f))
  '(#x14 #xde #x8c #xff #xd8 #x9e #x49 #x27 #x5f #x69 #xd2 #xe1 #xe6 #xb4 #x3f #xa0
    #xc3 #x77 #x54 #x51) 64)
  '(#x04 #x03 #x9a #xf0 #x15 #xd1 #xb6 #x3b #x0a #xf1 #x71 #xe0 #xfc #x28 #x3c #x06
    #xd1 #x9a #x0e #x4b #x10 #x93 #xfa #x5f #x8c #x72 #x1d #x85 #x58 #x0c #x52 #x79
    #x9f #x13 #xd6 #x44 #x54 #x3c #x22 #x49 #x49 #x74 #x92 #xf5 #x50 #x29 #xce #x9c
    #xd1 #x9a #x29 #xcd #x84 #xac #xbc #x14 #x88 #x72 #x49 #x41 #xa3 #xfc #x97 #xfc)))

; tcId 19, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '(#x1e #x7e #xc4 #x99 #x81 #xfd #x4b #x0b #x7c #x20 #xdd #x4d #xd5 #xbd #xfb #xf2
    #x19 #x5e #x70 #x7f #x4d #x03 #x54 #x61 #x1b #x48 #x93 #xb8 #xa8 #x6f #x61 #x46
    #x7a #xca #x2c #xf7 #x26 #xcc #xc3 #xef #x0b #x0b #x4f #x32 #x40 #xd9 #x45 #xce
    #x50 #x61 #x97 #xe2 #xbe #x00 #x32 #x2b #x17 #xb4 #x82 #x09 #xc3 #x12 #xef #x9f) '(#xdf #x27 #xab #x96 #x0a #xd8 #x7b #xfe #x2e #x17 #x3a #x46 #x59 #xe3 #x54 #x6b))
  '() 42)
  '(#xa1 #xcc #xa9 #x23 #xd8 #xf0 #x7c #xf9 #x8d #x65 #x8b #x42 #x54 #x25 #xa1 #x46
    #xa6 #xcf #xea #x89 #x10 #xdb #xfe #xe9 #xa2 #x89 #x62 #xd0 #xb1 #xa1 #xf4 #x07
    #x16 #xeb #xfd #x19 #xd0 #x94 #xa1 #xbb #xa6 #x84)))

; tcId 20, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '(#x4c #x3d #x3b #x4f #x54 #x36 #x41 #x87 #x13 #xfb #xe2 #xfb #xc4 #xd6 #x47 #x09
    #x5c #xe5 #xd5 #x39 #x2d #xcf #xff #xd2 #x03 #x27 #x18 #x7e #x14 #xfb #x68 #x36
    #x0b #x94 #xc5 #x12 #x22 #x03 #x29 #x2d #x8b #x64 #x8a #x75 #x4a #xb7 #x0f #x6d
    #x3d #x61 #xe0 #x65 #x0f #x06 #xd5 #x5c #x4b #x57 #x62 #xcb #xa0 #x23 #x1e #x27) '(#x24 #xa3 #x7d #xb0 #x3d #xbc #xff #xbe #x9e #x28 #xd5 #x82 #xd0 #xd8 #xc6 #x0a))
  '(#x8c #xd9 #xe7 #xb7 #x86 #xa7 #x4b #xd3 #x70 #xba #xe4 #x34 #xe3 #x1a #x55 #x9b
    #xdf #x75 #xd6 #x5f) 42)
  '(#xea #x18 #x18 #x5f #xf2 #x90 #xf2 #x74 #x80 #xf6 #x25 #x40 #x4a #x39 #xd5 #x65
    #x82 #xa1 #xbc #xd8 #xf7 #x4f #x97 #xcf #xcc #xb8 #x98 #xdd #xf2 #x61 #x18 #x33
    #xed #x57 #xfa #x46 #xe8 #x8e #x14 #x5b #x60 #x4d)))

; tcId 22, invalid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '(#xc4 #xae #xd7 #x9a #xa3 #x46 #xa7 #x91 #x4b #x43 #x66 #x8d #xdc #x83 #x9a #x24
    #x96 #x52 #xdc #xf1 #x1b #x8a #xa0 #x51 #xbc #xd1 #x79 #x6d #x1e #xf5 #xe5 #xf7
    #x66 #x38 #x0b #x43 #x49 #x33 #x33 #x59 #xa1 #x17 #x7d #x0c #x08 #x2b #x1f #x0d
    #xe9 #x0b #xdf #xf1 #xfb #x60 #x64 #x6e #xde #x4f #x08 #xa2 #xb1 #xf6 #x37 #x86) '(#x68 #x56 #x3b #x0e #x90 #x2e #xb3 #xcc #x65 #xfb #xf7 #xf1 #x15 #x84 #x5b #x12))
  '(#xb0 #xaa #xce #xb3 #xb0 #xb8 #xc8 #x85) 16321)
  :invalid))

; tcId 23, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '() '(#xd0 #x4f #x44 #xfa #xa4 #x54 #x2b #x34 #xf9 #x58 #xd8 #xa8 #x63 #x80 #x1f #x2c))
  '(#xff #x6b #x5b #x65 #x5c #xbf #x24 #x21 #xa6 #x6d #x2f #x28 #x40 #x83 #x95 #xa2
    #xce #x57 #x26 #x4f #x76 #xbd #x60 #xbe #xfd #x51 #xcb #xfd #x94 #x74 #xfa #xa4
    #x7a #x97 #xa9 #xaa #x0f #x0e #x43 #x38 #x63 #x56 #x33 #x02 #x3c #xb3 #x6d #xa1
    #x2a #x30 #x51 #xf1 #xf3 #x69 #x35 #x5b #x68 #x73 #x04 #xe7 #x4c #x52 #x18 #xb3
    #x15) 80)
  '(#x76 #xeb #xb3 #x13 #x3c #xbf #x07 #xaf #xb6 #x53 #x39 #x3b #xea #x4e #x4e #xcd
    #xab #x9d #x8e #x8f #xcc #x5e #x79 #xe6 #x7d #x53 #x46 #x31 #x2c #xe9 #xe4 #x6e
    #x93 #x7b #x33 #x93 #x17 #x0b #x81 #x1e #x25 #xf7 #x62 #x19 #x23 #xf7 #x4e #x51
    #x9b #x60 #x4a #xe2 #xb9 #x88 #x4f #xe2 #xd7 #x20 #x27 #x82 #xee #x9e #x20 #x10
    #x0f #x95 #x34 #x1d #x8b #x6f #xf1 #xf3 #x9d #xb2 #x3b #xab #x7b #x7e #xdc #xd6)))
