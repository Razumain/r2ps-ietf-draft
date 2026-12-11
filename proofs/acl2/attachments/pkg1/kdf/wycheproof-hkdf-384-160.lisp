; C2SP/wycheproof c0cfeee0654850a5f407628a00381e6e685227cd
; testvectors_v1/hkdf_sha384_test.json, tcId 24--46.
(in-package "ACL2")
(include-book "hkdf")

; tcId 24, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '() '(#xfa #x4f #x94 #xe9 #xcd #xbf #x72 #x5c #x1e #xe9 #x8d #xec #xdd #xbe #x42 #xec
    #x06 #x19 #x61 #x16))
  '() 20)
  '(#x3d #x55 #x65 #x1a #x2b #x2a #x92 #x33 #x1a #x51 #xa4 #x3e #xab #xc1 #xc2 #xb4
    #xf4 #x37 #x5c #x2b)))

; tcId 25, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '() '(#x09 #x4d #xb4 #xe2 #xea #xae #x8f #xc9 #xdc #xa0 #xd9 #xbc #x14 #xb2 #x93 #x87
    #xfd #x47 #x69 #x21))
  '() 42)
  '(#xc4 #x38 #x85 #xbc #xe0 #x28 #xd5 #x89 #x4c #x5c #xe3 #xcb #x40 #x92 #x8a #x46
    #xd1 #x8a #x50 #xfe #x76 #xa6 #xe6 #x48 #x46 #x99 #xfd #x99 #xe4 #x1f #x2f #xbd
    #x26 #xc7 #xea #x77 #x99 #x36 #x5d #xeb #xf1 #xeb)))

; tcId 26, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '() '(#xbf #xbe #x4f #x1e #xda #xce #x02 #xb2 #xa3 #xaf #xca #xad #xa5 #xf3 #x19 #x10
    #x39 #x96 #xde #xc9))
  '() 64)
  '(#x2b #x6f #x39 #x36 #x57 #xb4 #x05 #x21 #x5b #x34 #x36 #x7f #x46 #x67 #xaa #x9b
    #xd1 #x42 #x1d #x43 #x9c #xad #x19 #xe2 #xbc #x50 #x8e #x1a #xef #x33 #xf0 #x34
    #x57 #xc6 #x3f #xe5 #x9e #x7a #x5d #xf8 #x48 #x16 #x42 #x96 #x54 #x57 #x63 #x06
    #xab #xe2 #x11 #xe1 #x87 #xf6 #x1b #x07 #xf6 #x1e #x5e #xc2 #x30 #xd7 #xba #x19)))

; tcId 27, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '() '(#x71 #x22 #x0f #x18 #x5f #x4f #x2d #x43 #x6f #xa8 #x8b #x61 #xf7 #xdd #xf4 #xa1
    #x09 #x48 #x38 #x5e))
  '(#xf3 #x92 #xa6 #x56 #x59 #x0c #xdd #x58 #x5a #x06 #xad #x48 #x92 #xd2 #x38 #x1a
    #xd0 #x61 #x6a #x99) 20)
  '(#x38 #xcc #x1c #x69 #xcd #x4e #x9d #x16 #xec #x97 #xaf #x26 #x41 #x25 #x58 #x2f
    #x31 #xa5 #xe2 #xb1)))

; tcId 28, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '() '(#x3a #x0c #x2c #x84 #xea #x46 #xc1 #x52 #x10 #x4d #x79 #x42 #x61 #x41 #x34 #x12
    #xba #xd2 #xe8 #x46))
  '(#x1c #xf4 #xf3 #x7e #x0c #xab #x71 #xa2 #x52 #x10 #x0a #x29 #x25 #xa8 #x70 #x32
    #x31 #x29 #x2a #x7e) 42)
  '(#x31 #xfd #x73 #x5c #x27 #x16 #x31 #x56 #x0e #x95 #x3e #x00 #x6f #x11 #x9b #x97
    #xc2 #xae #x22 #x81 #xbb #x6a #x9e #x17 #xf6 #x46 #x9f #xc8 #x06 #x4e #x7e #x8c
    #xab #x07 #xcb #xab #x82 #x63 #x91 #x98 #xd8 #x6a)))

; tcId 29, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '() '(#x59 #xb7 #xfc #xe0 #x51 #x76 #xa5 #x6f #x9b #x08 #x6b #x2e #x9e #x52 #x6b #x44
    #x91 #xd0 #x5d #x27))
  '(#xd0 #xe4 #x10 #x79 #x2d #x88 #x8f #x35 #x5b #xaa #xae #x8e #x17 #x28 #x8e #x98
    #x20 #x32 #xc2 #x31) 64)
  '(#x17 #x51 #x6a #x7b #x95 #x10 #xcd #x14 #x96 #x8b #x6e #x03 #x68 #x8d #xbe #xf4
    #x8c #x4a #x3b #x44 #x59 #x2d #x16 #x9d #x88 #xbb #x56 #x20 #x8d #x19 #x18 #x76
    #x89 #x33 #x86 #x5b #x5e #x36 #xee #xee #x04 #xa4 #x9f #x22 #x26 #xb9 #xe3 #x9f
    #x77 #x2a #x04 #xe3 #x9e #x1d #xde #xc0 #xed #x00 #x4d #x02 #xee #xf9 #x67 #x7a)))

; tcId 30, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '(#x0b #x86 #xa9 #x68 #xf9 #xd4 #x5b #xd3 #x8f #xfc #x23 #x69 #xa9 #x2b #xc6 #x6d) '(#xe1 #xdf #xec #xb2 #x87 #x87 #xa9 #x31 #x33 #x76 #x3b #xa4 #x76 #x0a #x55 #xa2
    #xc2 #x0a #xb4 #x07))
  '() 20)
  '(#x54 #xe3 #x38 #x76 #xf2 #xaf #x24 #x93 #xfe #xbb #xfa #x0d #xca #xbf #xad #x73
    #xee #x1f #x6b #xbb)))

; tcId 31, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '(#xea #xca #xd2 #x91 #x55 #x34 #xaf #x81 #x06 #xc4 #xab #xc6 #x69 #x70 #xff #x0d) '(#x09 #x41 #xf7 #xaf #x65 #xe6 #x84 #x8c #xc2 #x18 #x31 #x7a #x9e #xc1 #xec #xf2
    #x6d #x21 #xae #x3f))
  '() 42)
  '(#x56 #xcb #xfb #xb3 #x9d #x34 #xd2 #x85 #xed #xdb #x29 #x4d #x66 #xbd #x63 #x7b
    #x01 #x32 #x16 #x0d #xa2 #x1a #x75 #xe9 #xaa #x30 #x9c #x2a #xbb #x48 #x47 #x18
    #x48 #x32 #x7a #x39 #x9e #xd2 #x26 #x3c #xa1 #x97)))

; tcId 32, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '(#x73 #x18 #x74 #x0e #xb2 #x05 #xa7 #x6e #xe4 #xed #x0d #xf4 #x5d #x0d #xac #x47) '(#x1e #x24 #x26 #x58 #xcb #xd8 #x89 #xdc #xc0 #x09 #x60 #x92 #x31 #x1e #x93 #x11
    #xb9 #x4c #x5b #xf6))
  '() 64)
  '(#x66 #xa7 #xab #xac #x28 #x61 #x23 #xf0 #x62 #x95 #x7e #xd6 #x59 #x17 #x6f #xc6
    #x67 #xde #x16 #x68 #x66 #x8c #x89 #x75 #xde #x32 #xad #x82 #x50 #x93 #x75 #xe3
    #x10 #xc1 #xa6 #xe0 #xa7 #xdb #x76 #x42 #x77 #x1b #x34 #xb3 #x74 #x2b #xd4 #x0e
    #x7e #x86 #x4f #xd1 #xd1 #x94 #xbb #x78 #xab #xef #xc0 #x2c #xd0 #xee #xad #x2a)))

; tcId 33, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '(#x30 #xea #x55 #xb5 #xfd #xc7 #xe5 #x09 #xd0 #x01 #xd7 #x10 #xb3 #xa0 #x32 #xc9) '(#x16 #x3f #x69 #x0d #x44 #x39 #xdb #xdf #x6d #xc5 #x70 #x42 #xfe #xcb #x79 #x35
    #x4b #xd3 #xe7 #xc4))
  '(#x6a #x05 #xfa #x82 #x51 #x5f #x27 #xde #xb3 #xd2 #x7c #x80 #xfa #x63 #xd2 #xb6
    #xed #xcb #xb3 #x72) 20)
  '(#xab #x60 #xd3 #x21 #x4b #xe6 #xc3 #xa6 #x81 #x3f #xd9 #x52 #x2c #xdf #x03 #x1b
    #x90 #x97 #xd8 #x29)))

; tcId 34, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '(#xe3 #x51 #x9f #x32 #xe4 #x49 #x52 #x38 #x53 #x08 #xdb #x54 #x55 #x87 #x8c #xc4) '(#xf7 #xca #x01 #x6f #xf5 #xfa #xe1 #xcc #x11 #x62 #x81 #x96 #xef #xef #x8a #xd1
    #x74 #xc1 #xdc #xb9))
  '(#x53 #xb9 #x4e #xa0 #xd6 #xe0 #xda #x91 #x45 #xa0 #xff #xdb #x5c #xf7 #x08 #x88
    #x9b #x97 #x47 #xfc) 42)
  '(#xe9 #xbf #x62 #x70 #x2c #xe0 #x26 #x93 #x68 #xdb #xed #x62 #x55 #x60 #x33 #xaf
    #x36 #x58 #x33 #xb2 #xd6 #xb0 #xda #xe2 #x82 #xd9 #x6f #xb7 #x9a #xb3 #xc2 #xe3
    #xd1 #xf9 #xbe #xc5 #x2d #x93 #x87 #x91 #x62 #x9d)))

; tcId 35, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '(#xec #xd6 #xa2 #x27 #xd7 #xab #x14 #xc0 #x68 #xbb #x91 #x7c #x86 #x1c #x8e #xc0) '(#x1c #x35 #x2e #x65 #x59 #x0b #x2f #x76 #x3a #xee #x9f #x44 #x04 #xc8 #x01 #xe7
    #xa0 #x4b #x2a #x8c))
  '(#x3a #xcb #x95 #x82 #xaf #x1a #x90 #x19 #x12 #x6d #x09 #x42 #x2e #x71 #x55 #x19
    #xfd #x33 #x50 #x32) 64)
  '(#x1d #xda #xfc #x5f #x50 #x31 #x6e #x20 #x41 #xd7 #xb3 #x22 #x51 #x91 #x2d #xb2
    #x63 #x7e #xe4 #xdb #x2a #xa8 #x51 #x4f #xc3 #xa6 #xf5 #x5e #x30 #xc0 #xd9 #x2d
    #x93 #xfb #xd8 #x7f #x57 #x52 #x06 #xd8 #xa3 #x63 #x47 #x85 #x62 #x41 #x35 #xe2
    #xc3 #x2e #x31 #xd9 #xd5 #x01 #x66 #x1a #x49 #xe3 #x14 #x25 #x68 #x4d #xa5 #x05)))

; tcId 36, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '(#x9d #x5b #x4c #x7c #x1b #x75 #x37 #x30 #x0d #x4d #xec #x31 #xf0 #x39 #x5e #x8d
    #xa6 #xeb #x82 #x6d #x7f #xe3 #x8a #x0a #xbf #x4b #x76 #x2d #x69 #x6b) '(#x2e #x4a #x15 #x69 #x88 #x23 #x52 #x08 #xa9 #x3e #x4a #xef #x61 #x43 #x65 #x3b
    #x55 #xe2 #xed #x41))
  '() 20)
  '(#xfe #xfa #x48 #xd5 #x84 #x95 #x71 #xfa #x4f #x24 #xe0 #xd5 #x17 #x32 #x66 #x60
    #x6a #xcd #x31 #x98)))

; tcId 37, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '(#x80 #xf7 #x68 #xa7 #x58 #xec #x5e #x45 #xc0 #xf2 #xe3 #xfd #x34 #x9e #x43 #x23
    #x47 #xbe #x89 #xd2 #x5e #x00 #x81 #x7a #xae #xa4 #xa1 #xc5 #x10 #xa9) '(#x61 #xa2 #x81 #xd4 #x9f #xc0 #xbd #x30 #x12 #xe1 #xb7 #xf5 #xdc #x17 #xe9 #x80
    #xcf #x61 #x1e #xa9))
  '() 42)
  '(#x19 #xd1 #xcc #x1c #xc2 #x85 #xe5 #xec #xb8 #x7b #x28 #xe2 #xd7 #x9e #x89 #x80
    #x36 #xc7 #xa1 #xbb #xf8 #x48 #x42 #xa5 #x9f #xf3 #xbe #x0a #x33 #x6e #xd8 #x79
    #x0a #x32 #xc4 #x93 #xe3 #xba #x33 #xd8 #x74 #xb9)))

; tcId 38, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '(#x5c #x13 #x9f #xd7 #x76 #x92 #x91 #xe5 #x10 #x1c #xc8 #xc1 #xba #x44 #xa3 #x56
    #xb5 #xc3 #xfe #x3d #x13 #xb0 #xa6 #x8e #x69 #xb6 #xc0 #x9f #x28 #xfe) '(#xe9 #x4a #xc3 #x67 #xc6 #xf7 #xce #x07 #xa3 #xe7 #xf8 #x3a #x1e #xa4 #xa0 #xea
    #x26 #x4d #xdc #xd8))
  '() 64)
  '(#x4f #xa9 #x74 #x8a #xfe #x9c #x8e #x2b #x27 #xc5 #x91 #x77 #xad #xd4 #x57 #x43
    #x23 #xa5 #x88 #x35 #x51 #xc6 #xae #xf7 #xaa #x78 #xa3 #x89 #x69 #x26 #x87 #xf5
    #xba #xee #x38 #x4b #x5c #x19 #x19 #xbb #x16 #x52 #xfa #xd5 #x84 #xef #x08 #x59
    #x90 #x61 #xe9 #x40 #xbb #x70 #x3b #x4f #x76 #x7c #xdc #x18 #xe8 #x50 #x72 #xe0)))

; tcId 39, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '(#x98 #x9b #x8b #x9b #x79 #xab #x82 #x25 #x37 #x03 #xce #x66 #x9a #x05 #x40 #xd3
    #xcf #xed #x69 #xd7 #x54 #xc9 #x02 #xa9 #x36 #x5e #x03 #xc9 #x22 #x36) '(#xf5 #xd2 #x1e #x4a #xac #x89 #xfa #x72 #x56 #x32 #xc7 #x07 #xbd #x89 #xd1 #x00
    #xb9 #x0e #x52 #x88))
  '(#xb0 #x92 #xe1 #xdd #x4f #xaf #xf8 #x17 #x7a #x97 #xe8 #x67 #x16 #xde #x72 #xf9
    #x4b #xee #xcc #x4f) 20)
  '(#xff #x33 #xe4 #xfe #x3d #xde #xdf #xa4 #x08 #xc5 #x9d #x47 #xb0 #xd9 #xd2 #xd9
    #xa5 #x61 #x58 #x0d)))

; tcId 40, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '(#x91 #x38 #xad #x17 #xda #xcd #xd0 #xa2 #xa3 #xa3 #xa3 #x7f #xa7 #x82 #xec #x24
    #x32 #x58 #xae #xc9 #xec #xd6 #xb3 #xfb #x59 #x64 #xb2 #xb3 #xdd #x91) '(#x0d #x39 #x09 #xb7 #xc4 #x59 #x3f #x44 #x69 #xdd #xc4 #x48 #x4a #x20 #x82 #xab
    #x2e #xe1 #x8b #xe3))
  '(#x6e #xe1 #xdf #x3a #x97 #x0b #x95 #x06 #xa3 #x89 #x2b #x59 #xf1 #xac #xea #x5e
    #x3c #xa2 #xcf #x47) 42)
  '(#xef #xe3 #xc9 #xf3 #x50 #x5f #x04 #x3d #x91 #xab #x12 #xf0 #x59 #xf5 #xac #xb6
    #x37 #x58 #xb6 #xc5 #x64 #xaa #x6a #x6a #xae #xad #xe4 #x26 #x9e #x62 #xfc #x3d
    #xd9 #x98 #x18 #xce #x98 #x59 #x24 #x33 #x55 #x2b)))

; tcId 41, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '(#x4f #x7e #x27 #xc2 #xef #xd4 #xe2 #xae #x37 #x74 #xfd #x94 #x8d #x95 #xe3 #x0d
    #x40 #xa1 #x6f #xf7 #x99 #xd3 #x1b #xad #x27 #xb3 #x7e #xda #x9b #xc7) '(#x61 #x17 #x10 #x55 #x7b #x5f #x54 #xc9 #x1e #xe6 #x35 #xc3 #x8f #x16 #x22 #x2b
    #x00 #xa7 #x15 #x33))
  '(#xf3 #xcf #xd0 #xfe #x40 #x90 #xc2 #x92 #x72 #x17 #x40 #x5f #x33 #x9b #x45 #x05
    #x53 #xa5 #x11 #x40) 64)
  '(#xaf #x1d #x2c #x65 #x54 #x56 #x7b #x1e #xe6 #xc0 #xbc #x59 #x3c #x6b #xec #x53
    #xe7 #x18 #xef #x47 #x01 #xd0 #xa2 #xd6 #x72 #x11 #x17 #x91 #x8f #xd6 #xde #x8b
    #xb9 #xdf #x4b #xb4 #x19 #xd1 #xec #x0f #x49 #x60 #x17 #x3d #x46 #x00 #xba #x8b
    #x38 #x96 #x27 #xe8 #x4f #xf5 #x1a #xa7 #x16 #x64 #x13 #x76 #x50 #x00 #x5c #xc1)))

; tcId 42, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '(#xbd #x76 #xfd #x16 #x3a #x2b #xea #x5c #x84 #x07 #x30 #xb4 #x87 #x0d #x16 #x8d
    #x09 #x7c #xba #x61 #xab #x3a #xa0 #x60 #xa3 #x88 #x16 #xa0 #x07 #x11 #x7d #xbc
    #x24 #x5d #x28 #x8c #x67 #x1b #x6a #xe1 #xd2 #xd1 #x18 #x2a #x6c #x67 #x65 #xb1
    #x3f #xf2 #x91 #x05 #x65 #x66 #x0f #x85 #x3d #x0d #x87 #x1d #x0b #xaf #xfd #xa3) '(#x87 #x59 #xcc #xbb #x7c #x28 #xd9 #x5d #x8f #x6c #xd6 #x5c #x3f #x5f #xb5 #x17
    #x45 #x1f #x37 #x68))
  '() 42)
  '(#xe7 #x63 #xda #xdc #xea #x82 #x05 #x8b #x35 #x83 #x2b #xe4 #x80 #x3d #xe5 #x89
    #x74 #x29 #x1d #xd8 #xc7 #x5c #x5f #xf8 #x42 #xe7 #x38 #xbe #xd1 #x50 #xd9 #xb4
    #xb2 #x4f #x38 #x43 #xda #xdc #x46 #x23 #xe9 #x5f)))

; tcId 43, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '(#xd6 #x3f #x8c #xaf #x65 #xf4 #x3c #x2b #x4a #x5e #xfc #x56 #xb6 #xf5 #x86 #x04
    #x50 #xe2 #x37 #xcf #x17 #x25 #x52 #xb1 #x84 #xb0 #x98 #x20 #x78 #x4e #x32 #x96
    #x7f #x5b #xa6 #x40 #x0e #x14 #x31 #x5c #x7e #x78 #x18 #x2c #x1e #xd2 #xf5 #xd6
    #x96 #x4a #x23 #x9d #x92 #x55 #x9c #x5d #xdb #xe1 #x6c #x8e #x27 #xe6 #x20 #x79) '(#x3b #x93 #x04 #xbe #xbc #x85 #x47 #x50 #x10 #x91 #x85 #x7b #x81 #xf4 #xe7 #x70
    #x12 #x18 #x90 #x1f))
  '(#xe2 #x39 #xa9 #xe8 #x8d #xad #x23 #x7d #x55 #x57 #x33 #x6e #xcb #xd7 #x27 #x37
    #x12 #x2a #xb7 #x52) 42)
  '(#x68 #x08 #x19 #x86 #xf7 #xa0 #xba #x75 #x0e #x2c #xf9 #xb5 #x7b #x71 #x4c #xc3
    #xe3 #x4f #xdc #x7e #x36 #xf5 #x2b #x57 #xbc #x99 #x9a #xf1 #xac #xf4 #x4f #x91
    #xae #x55 #xe3 #xd5 #x3f #x64 #xda #x75 #xc5 #x31)))

; tcId 45, invalid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '(#xd9 #xd4 #x93 #xc2 #x1b #x80 #xbd #xbb #x68 #x4b #x78 #xb2 #x8b #xaf #x39 #x12
    #x14 #x16 #xf8 #xca #x40 #xc5 #x1f #x03 #x03 #x9e #x70 #x01 #x56 #xa4 #x9e #x43
    #xe5 #x0f #x8f #x2b #x18 #x6b #x47 #x9b #xcc #x35 #x3f #xf2 #x40 #x5f #x4b #x70) '(#x66 #x68 #x3e #x47 #xd2 #xc3 #x96 #x1c #x30 #x00 #xdc #x31 #xc5 #xa9 #x1d #xac
    #xd6 #xfe #x40 #xb4))
  '(#xce #x8a #x75 #x06 #xd9 #x96 #xc4 #x74) 12241)
  :invalid))

; tcId 46, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '() '(#x8e #x9d #xfc #xf6 #x68 #xa8 #xb7 #xe2 #x2c #x8d #x40 #x3c #x35 #xaf #x78 #x32
    #x4d #xaf #xea #xdf))
  '(#xb4 #xd6 #xce #x37 #x7e #xe9 #x8d #x0e #x16 #x14 #xe3 #x86 #x53 #x54 #xcd #xa0
    #x2d #xfe #xb9 #x20 #x10 #xff #xba #xde #x5d #x1f #x7e #x43 #x29 #xf1 #x66 #x99
    #x5a #x67 #x41 #x5d #x56 #x22 #x11 #x28 #xb0 #x4d #xe3 #xe8 #xc4 #x94 #x37 #xb9
    #xe3 #x22 #x98 #x6b #x5f #xe1 #x25 #x6c #x7f #x8c #x81 #x02 #x1b #x99 #xea #x96
    #xae) 80)
  '(#x2b #x3b #xc0 #x29 #xf0 #xd4 #x02 #x8e #xf6 #xf7 #x3d #xf5 #xed #x03 #x07 #x38
    #x0c #x2d #x62 #x51 #x75 #xca #x58 #x7b #x99 #x00 #x58 #xe4 #x34 #xfe #x01 #xa9
    #xd8 #x55 #xb8 #x75 #xc3 #x47 #x9e #x98 #x0a #x54 #xb2 #x8f #x03 #xcf #x22 #xe2
    #x2a #xfd #xe1 #x69 #x58 #x38 #xe6 #x67 #xa5 #x4b #x37 #x0a #xce #x61 #x65 #x97
    #x59 #x20 #x47 #x39 #x0a #x04 #x3e #x57 #x67 #xe7 #x83 #x12 #x3b #xd8 #xcb #x85)))
