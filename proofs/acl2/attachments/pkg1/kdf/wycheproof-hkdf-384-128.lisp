; C2SP/wycheproof c0cfeee0654850a5f407628a00381e6e685227cd
; testvectors_v1/hkdf_sha384_test.json, tcId 1--23.
(in-package "ACL2")
(include-book "hkdf")

; tcId 1, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '() '(#x24 #xae #xff #x26 #x45 #xe3 #xe0 #xf5 #x49 #x4a #x9a #x10 #x27 #x78 #xc4 #x3a))
  '() 20)
  '(#x4b #x70 #x45 #x42 #x3d #x91 #x56 #x42 #x4b #x0b #x85 #xd9 #x5a #x7d #x60 #x2f
    #xba #x39 #x24 #xb1)))

; tcId 2, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '() '(#xa2 #x36 #x32 #xe1 #x8e #xc7 #x6b #x59 #xb1 #xc8 #x70 #x08 #xda #x3f #x8a #x7e))
  '() 42)
  '(#x46 #xcd #xdd #x93 #xb5 #x28 #xa7 #xb2 #xdf #x07 #xa3 #xd2 #x1e #x80 #x9d #x89
    #x80 #xe1 #xbf #x8f #xae #xbf #xa4 #x81 #x99 #x77 #x96 #x26 #xdd #xbe #x92 #x57
    #x81 #xce #x9f #xc8 #xde #x6b #x27 #xea #xee #xc7)))

; tcId 3, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '() '(#xa4 #x74 #x80 #x31 #xa1 #x4d #x3e #x6a #xaf #xe4 #x2a #xa2 #x0c #x56 #x8f #x5f))
  '() 64)
  '(#x61 #xc0 #xd2 #x79 #x72 #x76 #xf1 #xb7 #x89 #x39 #x7e #x5a #x4b #xe7 #x5c #x96
    #x1a #x77 #xbd #xba #xd4 #xcc #xa2 #xbd #x9a #x41 #x60 #xcb #x85 #xfa #xfb #x1b
    #x32 #xf9 #x5d #x61 #x0c #x58 #x76 #x6f #x29 #x76 #x9d #x0c #x68 #xb0 #xbc #xfb
    #x15 #x91 #x6d #x49 #xb7 #x2e #x52 #xad #x2f #x3e #x73 #x15 #x61 #x81 #x75 #xd3)))

; tcId 4, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '() '(#x06 #xeb #x26 #xf8 #xcc #xf2 #x85 #x80 #xc8 #xf2 #x8d #x5b #x4d #xc4 #x7a #x49))
  '(#xd5 #xf0 #x81 #xe8 #x1e #x8c #xf9 #xde #xd1 #x99 #xf3 #xae #x43 #xc8 #x0a #x2d
    #xfe #x3d #x9c #xf2) 20)
  '(#xac #x2b #x3c #x7b #x3a #x35 #x38 #xd5 #xa4 #x71 #xa0 #x38 #x49 #x20 #x84 #x37
    #xe0 #xc2 #x20 #x1a)))

; tcId 5, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '() '(#xc1 #x81 #x69 #x6a #x19 #xab #x1a #x32 #xeb #x6e #x81 #xb2 #x92 #x5d #x89 #x90))
  '(#xd8 #xc8 #xde #x92 #xfe #x54 #x22 #xc9 #x82 #x59 #x96 #x35 #x4d #xb1 #x82 #x1b
    #xa4 #x3a #x81 #xac) 42)
  '(#xbd #x5a #x9b #x85 #x59 #x80 #x10 #x06 #x9c #x28 #x02 #x8b #xd2 #x69 #x49 #xd4
    #x4d #xd8 #x31 #x2d #x0f #xe6 #xcb #x3c #x49 #xb2 #xab #x96 #x8d #xe7 #xae #xf4
    #x77 #x6c #x49 #x2e #x6c #x50 #x20 #x56 #xb4 #x19)))

; tcId 6, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '() '(#x55 #xfb #x6d #xcc #x78 #x02 #x35 #x4e #x55 #xa4 #x5a #x6e #x41 #x85 #x8c #x05))
  '(#xdc #xd5 #x90 #xe4 #x18 #xb2 #x59 #xc6 #x4f #xb9 #xe1 #x39 #xb3 #xa1 #x28 #x0d
    #x5d #xe8 #x40 #x0b) 64)
  '(#xae #xed #xc0 #x66 #xb0 #xff #x9b #xd6 #xfc #x13 #xcb #xa7 #x52 #xa2 #xfe #x8d
    #x2f #xfb #x9f #x01 #x32 #x36 #xd7 #x37 #xe8 #xe0 #x03 #x1c #x4a #x5f #x28 #x7c
    #x67 #xc6 #xe7 #xf0 #x00 #x5d #x77 #x66 #xa2 #xd7 #xa4 #x96 #x5c #x8c #x6c #x1e
    #x83 #xc0 #x0f #x87 #x3f #x61 #x00 #x27 #x11 #x96 #x9c #x70 #x9a #x4a #x0d #x66)))

; tcId 7, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '(#x44 #x87 #xf5 #x38 #xb6 #x5c #x90 #x58 #x62 #x50 #x57 #xb4 #xbb #xdd #x93 #xe7) '(#xc2 #x77 #x18 #x56 #x0f #xae #x25 #x15 #xac #xb1 #x7a #x87 #x49 #x91 #xd3 #x57))
  '() 20)
  '(#x83 #x67 #x12 #xc8 #xa9 #xa1 #xc2 #x40 #x2c #xa2 #x22 #xd4 #x50 #xc2 #x0c #x41
    #x01 #xa8 #x9d #x80)))

; tcId 8, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '(#xc9 #x86 #x18 #xbf #xeb #x59 #x29 #x5f #x8b #xf1 #xdd #x38 #x04 #xb1 #xbf #x2c) '(#xbe #x0d #xf9 #x81 #x1a #xd0 #xbf #x3b #x08 #x35 #x8a #x3d #xc4 #xa0 #x59 #x81))
  '() 42)
  '(#x8b #x77 #xbc #xd6 #x63 #x7c #xe7 #xc4 #xa5 #x91 #xb2 #x7e #xde #x42 #xf5 #x9c
    #x34 #xa1 #x19 #x5b #x66 #x1f #xcf #xce #x6f #xc3 #xd4 #x0a #x03 #x62 #x34 #x28
    #x31 #xdc #x00 #xb3 #x2d #x27 #x67 #xc4 #x1c #x33)))

; tcId 9, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '(#x12 #xe4 #xae #x51 #x53 #x28 #x98 #x3b #xab #x2d #x88 #xda #x3c #xb3 #x2a #x95) '(#x52 #x9e #x91 #xa6 #x18 #x95 #xf1 #xc4 #xce #xb5 #xb6 #x99 #x4f #x48 #x78 #x3b))
  '() 64)
  '(#x98 #x06 #xd5 #xf9 #xc7 #x63 #x6f #x58 #x9a #x34 #x0b #x77 #x5b #x74 #xfa #xc6
    #x48 #x80 #x94 #x8d #x12 #xc3 #xa4 #x54 #x5a #x9a #x49 #x63 #xb5 #xbf #x4b #x8c
    #x90 #xc3 #xfb #x51 #xa5 #xd3 #x9d #xae #x52 #x13 #xec #x31 #xb5 #x5b #x58 #x7d
    #xec #xfd #x6e #x36 #x1c #xc8 #x56 #xb8 #x9c #x07 #xc6 #xe9 #x3e #xf1 #x65 #xf9)))

; tcId 10, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '(#x68 #x5a #xc7 #xdf #x93 #x70 #x1d #x6c #x78 #xba #xbd #x84 #x78 #x61 #xbb #x3c) '(#xc3 #x60 #xe1 #x60 #x84 #xcf #xd1 #x3c #xb4 #x4b #x0d #xc0 #x2d #x86 #x65 #xde))
  '(#xe0 #xdd #xfa #xaa #xa7 #xaf #xb5 #x3f #x59 #xa0 #x07 #xa2 #x05 #xc7 #x14 #x9b
    #x5b #x5a #x72 #xbe) 20)
  '(#x00 #xaa #x14 #x03 #x87 #xa3 #xd4 #x3a #xae #x91 #x5c #x35 #xb3 #x06 #x53 #x31
    #x79 #x01 #x9b #xab)))

; tcId 11, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '(#x26 #x14 #xd8 #x02 #x75 #xb0 #x8a #x1c #xf9 #x0b #xae #x0e #xb6 #x07 #xd4 #xd5) '(#x0c #xbd #x13 #x6d #x66 #xd1 #x5a #x4f #xfe #xfd #xe1 #x30 #x3b #x43 #x08 #x21))
  '(#xee #x99 #x1d #xe2 #x1a #xeb #x6b #xaa #x6a #x5f #x68 #x3d #xbb #x75 #x5e #x6f
    #x80 #xdb #x1c #x1d) 42)
  '(#xe6 #x18 #xb9 #x1d #x9f #x3d #x10 #xc0 #x07 #x95 #x8d #x02 #x58 #x41 #xa3 #x34
    #x79 #x47 #xeb #x41 #xb2 #x3e #xc3 #x5a #x3d #x79 #x27 #xaa #xd7 #x4f #x29 #x3c
    #x50 #x40 #x5a #x56 #x91 #x1d #x81 #x58 #xe7 #x4f)))

; tcId 12, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '(#x08 #xbc #x01 #xc0 #x53 #xa6 #x40 #x6c #x7c #x4a #x66 #x7c #x9b #x9b #x38 #x94) '(#x7a #x00 #x81 #x76 #x89 #xa3 #xd7 #x90 #x01 #x82 #x5a #x86 #x4c #x69 #xc1 #x20))
  '(#x96 #x7c #xcd #x75 #x39 #x5b #xe6 #xe9 #x6a #x67 #x75 #x9f #x07 #x04 #x87 #xc9
    #xe2 #x10 #x77 #x91) 64)
  '(#xbd #x02 #xe1 #x6b #x60 #x24 #xf2 #xc3 #xb7 #x52 #xd1 #xc1 #xd3 #x04 #x75 #x83
    #x69 #x77 #x31 #x91 #x5f #xbb #xb3 #x44 #x18 #xf4 #x79 #xb0 #xc9 #xbf #x84 #xa8
    #x6b #xd8 #xe7 #x15 #xec #xa1 #x98 #xda #x8f #x9b #x39 #xb2 #x5a #x12 #x29 #xc3
    #x11 #x85 #x3f #x86 #x23 #x40 #xcd #xef #xe4 #x6d #xdf #x41 #xdc #xf2 #x56 #xd9)))

; tcId 13, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '(#x5a #x27 #x37 #xf6 #x37 #xeb #x90 #x5b #xa5 #xa4 #x80 #xd5 #x1a #x72 #x1c #x01
    #x2f #x3f #xf9 #x70 #x1d #x9c #x4f #xa1 #x42 #x4f #x1f #x5f #x54 #x0f) '(#xd0 #x03 #xdd #x04 #x71 #x81 #xbd #x66 #x42 #x0b #x52 #x9c #x78 #xaa #xee #x1b))
  '() 20)
  '(#xab #xb6 #x13 #x2c #x52 #xb4 #x1f #x90 #x1c #xa9 #xc7 #x5c #xfd #x9e #x0b #xef
    #xde #x48 #x5f #xbb)))

; tcId 14, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '(#xe2 #x14 #x1b #x0d #xc6 #x53 #x48 #x63 #x23 #x96 #xa2 #x5c #x6d #x7b #x6f #xfa
    #xbf #x55 #x68 #x65 #x32 #x54 #x4c #x35 #x18 #x60 #x63 #x5b #x7c #x86) '(#x75 #xd0 #x85 #x42 #x7d #x39 #x7b #x26 #x3f #xb3 #xc6 #xc8 #xe0 #xc4 #x0b #x6f))
  '() 42)
  '(#x7c #x0e #x2a #xf3 #xd9 #x4a #x12 #x67 #xbf #xe4 #x47 #x3c #x72 #x5c #x1e #x1f
    #x35 #x6b #xed #x5a #x97 #xea #x9a #xae #x86 #x0d #x1c #xc0 #x33 #x19 #x44 #x33
    #xc5 #x4a #x6a #x8e #x60 #x0a #x54 #xff #x20 #x86)))

; tcId 15, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '(#x70 #xb2 #xa4 #x76 #xc9 #xa8 #x0e #x52 #x35 #x2b #x50 #x39 #x01 #xa7 #xaf #xea
    #x41 #xc1 #x86 #xbd #xc8 #x72 #xd5 #x05 #x34 #x48 #x76 #x92 #x99 #xe8) '(#x63 #x98 #x40 #x79 #xa2 #x54 #x0d #x0b #xba #x5d #x27 #x00 #x64 #x21 #x04 #xc6))
  '() 64)
  '(#xa4 #xef #x89 #xa8 #xda #x9c #xf7 #xad #x0d #x3d #x6e #x08 #x88 #xd3 #x66 #x70
    #x13 #x26 #xa3 #xb8 #xa8 #x52 #x52 #x21 #xac #xc6 #x4f #x98 #x3b #xe9 #x9f #xce
    #x0c #xa9 #x77 #x3b #x35 #xe6 #xdd #xd3 #x29 #xda #x33 #x77 #xca #x08 #x02 #xf1
    #x8c #x80 #x61 #x03 #x9f #x9b #x42 #xb4 #x0a #x1c #x2a #x91 #xea #x45 #x8d #x24)))

; tcId 16, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '(#xee #x9d #x00 #xf7 #xd4 #x48 #xd4 #xb3 #xa2 #x06 #xbd #x7e #x7f #xb8 #xa9 #xa6
    #x56 #x4c #xa8 #x0c #x9e #x0e #xb6 #xef #x61 #xa4 #x93 #x3c #x15 #x7c) '(#xef #x7c #x6f #xec #xad #x5a #x86 #x74 #xb6 #x5b #x78 #xc1 #xd6 #x96 #xd9 #xa0))
  '(#x35 #x05 #x4b #x81 #x77 #xe4 #xee #x42 #xe4 #xe5 #x1b #xf6 #x0e #x91 #xc3 #xf5
    #x6d #xcb #xaa #x12) 20)
  '(#x41 #xb7 #xb9 #x06 #x8d #x38 #xcd #xb3 #xf9 #xad #xd3 #xb6 #x88 #x80 #x4e #x1a
    #xb9 #x72 #x22 #x98)))

; tcId 17, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '(#x91 #x39 #xe5 #x49 #x29 #x7e #xe2 #x6e #xae #x5a #xfe #xa7 #xee #x01 #x2e #x68
    #x3c #xd7 #xe5 #x9b #x5b #x89 #x66 #xf5 #x5f #x6d #x18 #xde #xd1 #x1c) '(#xf4 #x03 #xb6 #xc5 #x9b #xdb #x75 #x1b #x3f #x7b #x9c #x97 #xfa #xe5 #x22 #x6f))
  '(#x27 #xd0 #x6c #x3a #x2f #xdb #x5c #x97 #xde #x45 #x06 #xe1 #xbc #x13 #x11 #x99
    #x16 #x60 #xc5 #xf5) 42)
  '(#x65 #x7d #x08 #x5c #xef #x3a #x87 #x5b #x41 #x52 #x87 #x83 #x00 #xd6 #xb9 #xab
    #x6d #xcd #xe7 #xd8 #x62 #xbf #x26 #x31 #xea #xee #x4c #xf7 #x85 #xd1 #xe4 #xf2
    #x90 #x2d #xee #x0c #xc8 #x94 #x97 #xd5 #xe7 #x08)))

; tcId 18, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '(#xc2 #xa3 #xad #x9d #xb6 #x62 #x1f #xce #xb7 #x49 #x8c #x0e #x62 #x87 #x52 #x20
    #x77 #xac #xd2 #xd4 #x7b #x55 #xc0 #x9d #x52 #xe1 #x14 #x94 #x3b #x37) '(#xd5 #x15 #xf5 #x8e #xed #x42 #x8b #x2b #xac #x23 #x3c #x85 #x38 #x58 #x0e #x2f))
  '(#x14 #xde #x8c #xff #xd8 #x9e #x49 #x27 #x5f #x69 #xd2 #xe1 #xe6 #xb4 #x3f #xa0
    #xc3 #x77 #x54 #x51) 64)
  '(#x93 #xcd #xe8 #x4c #x4c #x86 #x7c #xd7 #x8c #x2b #xc0 #x28 #xd9 #x7e #x2b #xe9
    #x87 #xe1 #xca #x08 #x03 #xc0 #x3c #xd8 #xfb #x64 #x3c #x3c #x60 #xef #x4d #xa6
    #x8c #xd2 #x55 #x7a #x2e #x3f #x26 #xdc #x08 #xb5 #x10 #x6f #x4c #x00 #x09 #x27
    #xe6 #x38 #x45 #xb6 #x31 #x3a #x79 #x3a #x09 #x5f #x90 #x2f #xf5 #x27 #x9a #xf4)))

; tcId 19, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '(#x1e #x7e #xc4 #x99 #x81 #xfd #x4b #x0b #x7c #x20 #xdd #x4d #xd5 #xbd #xfb #xf2
    #x19 #x5e #x70 #x7f #x4d #x03 #x54 #x61 #x1b #x48 #x93 #xb8 #xa8 #x6f #x61 #x46
    #x7a #xca #x2c #xf7 #x26 #xcc #xc3 #xef #x0b #x0b #x4f #x32 #x40 #xd9 #x45 #xce
    #x50 #x61 #x97 #xe2 #xbe #x00 #x32 #x2b #x17 #xb4 #x82 #x09 #xc3 #x12 #xef #x9f) '(#xdf #x27 #xab #x96 #x0a #xd8 #x7b #xfe #x2e #x17 #x3a #x46 #x59 #xe3 #x54 #x6b))
  '() 42)
  '(#x43 #x6b #xc3 #x0d #xcd #xd6 #xf9 #xaa #x80 #xed #xb9 #x50 #x91 #x44 #x75 #xfa
    #xa5 #x64 #xa1 #xd3 #xa3 #xcd #x54 #xe4 #xc4 #x28 #xc0 #x2e #xff #xdc #x0c #x30
    #xa5 #x97 #x1d #x80 #x90 #x23 #x77 #xd5 #x81 #x14)))

; tcId 20, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '(#x4c #x3d #x3b #x4f #x54 #x36 #x41 #x87 #x13 #xfb #xe2 #xfb #xc4 #xd6 #x47 #x09
    #x5c #xe5 #xd5 #x39 #x2d #xcf #xff #xd2 #x03 #x27 #x18 #x7e #x14 #xfb #x68 #x36
    #x0b #x94 #xc5 #x12 #x22 #x03 #x29 #x2d #x8b #x64 #x8a #x75 #x4a #xb7 #x0f #x6d
    #x3d #x61 #xe0 #x65 #x0f #x06 #xd5 #x5c #x4b #x57 #x62 #xcb #xa0 #x23 #x1e #x27) '(#x24 #xa3 #x7d #xb0 #x3d #xbc #xff #xbe #x9e #x28 #xd5 #x82 #xd0 #xd8 #xc6 #x0a))
  '(#x8c #xd9 #xe7 #xb7 #x86 #xa7 #x4b #xd3 #x70 #xba #xe4 #x34 #xe3 #x1a #x55 #x9b
    #xdf #x75 #xd6 #x5f) 42)
  '(#xf9 #x6e #x57 #x9b #x4f #x58 #x3c #xce #x51 #x2c #xc4 #x10 #x13 #x2c #x5b #x89
    #x05 #x4d #x95 #x2b #x0b #x69 #x64 #xce #x8f #xb1 #xd3 #x78 #x08 #xf4 #x3f #x8a
    #x7b #x87 #x39 #xa1 #xc7 #x8c #x77 #x77 #x11 #x07)))

; tcId 22, invalid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '(#x51 #x9b #xa8 #xec #x8b #xbc #xcc #xa0 #x6a #x7d #xbb #x54 #xea #x2d #xd6 #xfc
    #x70 #x74 #xa7 #xca #xa7 #x00 #x10 #x10 #x92 #x27 #x2e #xc8 #x51 #x13 #xd0 #xff
    #xf3 #x9a #x32 #xd9 #x60 #xd4 #xcc #xc4 #x99 #x0a #x34 #x67 #xec #x93 #x5b #xd8) '(#x2e #xa7 #xf3 #x8f #xee #xb0 #x5b #x81 #xdc #xae #x93 #x8a #xf2 #xf8 #xe5 #xab))
  '(#x7b #xd5 #x21 #xa6 #xfc #x9c #x4e #x24) 12241)
  :invalid))

; tcId 23, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '() '(#xd0 #x4f #x44 #xfa #xa4 #x54 #x2b #x34 #xf9 #x58 #xd8 #xa8 #x63 #x80 #x1f #x2c))
  '(#xff #x6b #x5b #x65 #x5c #xbf #x24 #x21 #xa6 #x6d #x2f #x28 #x40 #x83 #x95 #xa2
    #xce #x57 #x26 #x4f #x76 #xbd #x60 #xbe #xfd #x51 #xcb #xfd #x94 #x74 #xfa #xa4
    #x7a #x97 #xa9 #xaa #x0f #x0e #x43 #x38 #x63 #x56 #x33 #x02 #x3c #xb3 #x6d #xa1
    #x2a #x30 #x51 #xf1 #xf3 #x69 #x35 #x5b #x68 #x73 #x04 #xe7 #x4c #x52 #x18 #xb3
    #x15) 80)
  '(#x77 #x56 #x5d #x63 #xe3 #xca #x67 #x92 #x8b #xb6 #x9a #x3a #xc3 #x7b #x19 #x01
    #x4f #x77 #xa4 #x8a #x0f #xaa #xe7 #x31 #x07 #x30 #xb5 #x18 #x6f #x31 #x49 #x8e
    #x97 #x97 #x12 #x0e #xab #x41 #x5d #x26 #xd0 #x08 #x46 #x62 #x17 #x4c #xd1 #xd5
    #x89 #xf0 #xc6 #xd8 #x22 #x6c #xe9 #x87 #x0e #xbd #xd1 #x9b #x84 #x83 #x8e #x04
    #x7b #xb5 #x61 #x3e #xb5 #x30 #xa3 #xeb #xd5 #x0b #xe0 #x2b #x2e #x98 #x4a #x74)))
