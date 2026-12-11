; C2SP/wycheproof c0cfeee0654850a5f407628a00381e6e685227cd
; testvectors_v1/hkdf_sha512_test.json, tcId 24--46.
(in-package "ACL2")
(include-book "hkdf")

; tcId 24, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '() '(#xfa #x4f #x94 #xe9 #xcd #xbf #x72 #x5c #x1e #xe9 #x8d #xec #xdd #xbe #x42 #xec
    #x06 #x19 #x61 #x16))
  '() 20)
  '(#x1b #xdd #xea #xd2 #x90 #xe9 #x8a #x37 #x26 #xcf #x4f #x2d #xf6 #x5f #x1a #x64
    #x67 #x90 #xab #x88)))

; tcId 25, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '() '(#x09 #x4d #xb4 #xe2 #xea #xae #x8f #xc9 #xdc #xa0 #xd9 #xbc #x14 #xb2 #x93 #x87
    #xfd #x47 #x69 #x21))
  '() 42)
  '(#x5d #x88 #x6d #x50 #x66 #x1c #x06 #xca #x23 #x6f #x75 #x99 #x3f #xe6 #xde #x51
    #x86 #x25 #xe6 #x53 #x8d #xff #x9a #x0d #x0d #x2a #xe9 #xc0 #x8a #x34 #x91 #x8d
    #xf9 #xf3 #x83 #x17 #x5f #x8a #xad #xc8 #x00 #x5a)))

; tcId 26, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '() '(#xbf #xbe #x4f #x1e #xda #xce #x02 #xb2 #xa3 #xaf #xca #xad #xa5 #xf3 #x19 #x10
    #x39 #x96 #xde #xc9))
  '() 64)
  '(#x19 #x38 #x6d #x21 #x48 #xe4 #xd4 #xe1 #x09 #x52 #x27 #x06 #x8d #x7e #x0e #xc5
    #xb4 #x57 #x6c #xf0 #x4c #x70 #x05 #xfa #x9e #x75 #xcb #x35 #xe3 #x84 #x35 #x93
    #xcd #xe6 #xb6 #xa3 #x66 #xa4 #x96 #xd4 #x06 #x16 #xb7 #x66 #xeb #xfc #x01 #x7a
    #xe9 #xd0 #x73 #x75 #x02 #x7c #x42 #x87 #x55 #x70 #xb7 #xa6 #xbd #xdf #x67 #x20)))

; tcId 27, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '() '(#x71 #x22 #x0f #x18 #x5f #x4f #x2d #x43 #x6f #xa8 #x8b #x61 #xf7 #xdd #xf4 #xa1
    #x09 #x48 #x38 #x5e))
  '(#xf3 #x92 #xa6 #x56 #x59 #x0c #xdd #x58 #x5a #x06 #xad #x48 #x92 #xd2 #x38 #x1a
    #xd0 #x61 #x6a #x99) 20)
  '(#x9b #xb6 #x5d #xe8 #x16 #xd6 #xa1 #x0d #xa2 #xf5 #x48 #x5f #xc0 #x68 #xda #x22
    #xb1 #x1e #x0c #x66)))

; tcId 28, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '() '(#x3a #x0c #x2c #x84 #xea #x46 #xc1 #x52 #x10 #x4d #x79 #x42 #x61 #x41 #x34 #x12
    #xba #xd2 #xe8 #x46))
  '(#x1c #xf4 #xf3 #x7e #x0c #xab #x71 #xa2 #x52 #x10 #x0a #x29 #x25 #xa8 #x70 #x32
    #x31 #x29 #x2a #x7e) 42)
  '(#xb6 #x24 #x02 #xa3 #xfc #x2c #xde #xc8 #x0d #xa3 #xf6 #xf3 #xcb #x82 #xd3 #x38
    #x4b #xd4 #x32 #xd8 #xc7 #x0f #x92 #x05 #xf3 #xb4 #xaf #xe0 #xf5 #x36 #x7d #xed
    #xb4 #x9f #x6d #x59 #xf1 #x6c #x81 #x48 #xfa #x5f)))

; tcId 29, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '() '(#x59 #xb7 #xfc #xe0 #x51 #x76 #xa5 #x6f #x9b #x08 #x6b #x2e #x9e #x52 #x6b #x44
    #x91 #xd0 #x5d #x27))
  '(#xd0 #xe4 #x10 #x79 #x2d #x88 #x8f #x35 #x5b #xaa #xae #x8e #x17 #x28 #x8e #x98
    #x20 #x32 #xc2 #x31) 64)
  '(#x79 #x00 #xb7 #x0b #x5d #xe8 #x7e #xae #x64 #x26 #xd1 #xa3 #xf3 #x13 #x46 #xb4
    #xd3 #x16 #x2f #xe5 #x1f #x24 #x00 #x04 #x92 #xff #x9e #x86 #xb3 #x01 #xe7 #x65
    #x2b #x09 #x7f #x66 #x0f #xcd #x6a #x08 #xc5 #x2c #x39 #xb6 #x93 #xee #xa1 #x75
    #xbf #x44 #x62 #x81 #x0b #xf0 #x5f #x4b #xb2 #x0c #x83 #xca #x68 #xea #x23 #xd4)))

; tcId 30, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '(#x0b #x86 #xa9 #x68 #xf9 #xd4 #x5b #xd3 #x8f #xfc #x23 #x69 #xa9 #x2b #xc6 #x6d) '(#xe1 #xdf #xec #xb2 #x87 #x87 #xa9 #x31 #x33 #x76 #x3b #xa4 #x76 #x0a #x55 #xa2
    #xc2 #x0a #xb4 #x07))
  '() 20)
  '(#x5f #x09 #x56 #xba #x2c #x2a #x57 #x91 #xe7 #x9b #x84 #x5f #x21 #x66 #xa3 #x39
    #x1a #x6c #x19 #x2c)))

; tcId 31, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '(#xea #xca #xd2 #x91 #x55 #x34 #xaf #x81 #x06 #xc4 #xab #xc6 #x69 #x70 #xff #x0d) '(#x09 #x41 #xf7 #xaf #x65 #xe6 #x84 #x8c #xc2 #x18 #x31 #x7a #x9e #xc1 #xec #xf2
    #x6d #x21 #xae #x3f))
  '() 42)
  '(#xab #xed #x3b #x78 #x23 #xd1 #x8c #x07 #xa4 #x78 #xb1 #x93 #x46 #x1d #x81 #xdd
    #xe1 #x10 #xa9 #x94 #x3d #x78 #x93 #x02 #xcc #xd6 #x5c #x92 #xfc #x8c #x4c #x2c
    #x64 #xef #xd5 #x28 #x61 #xe4 #xb4 #x0b #x1f #xab)))

; tcId 32, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '(#x73 #x18 #x74 #x0e #xb2 #x05 #xa7 #x6e #xe4 #xed #x0d #xf4 #x5d #x0d #xac #x47) '(#x1e #x24 #x26 #x58 #xcb #xd8 #x89 #xdc #xc0 #x09 #x60 #x92 #x31 #x1e #x93 #x11
    #xb9 #x4c #x5b #xf6))
  '() 64)
  '(#x70 #x4f #x62 #x84 #xac #xf6 #xce #xbb #xfc #x47 #xd8 #x75 #xe6 #x5e #xf8 #xf3
    #x23 #x71 #x9d #x95 #xe3 #x09 #x8a #x09 #xf7 #x66 #x0d #x67 #xce #xcc #xea #xca
    #xe0 #x2d #x5e #x1a #x06 #xf7 #x78 #xf7 #xd8 #x2b #x62 #xd1 #x98 #x80 #xb6 #x05
    #x35 #x60 #x11 #x44 #x01 #x8e #x1e #x91 #x2f #x5f #x2d #x05 #x3c #x52 #x4d #x63)))

; tcId 33, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '(#x30 #xea #x55 #xb5 #xfd #xc7 #xe5 #x09 #xd0 #x01 #xd7 #x10 #xb3 #xa0 #x32 #xc9) '(#x16 #x3f #x69 #x0d #x44 #x39 #xdb #xdf #x6d #xc5 #x70 #x42 #xfe #xcb #x79 #x35
    #x4b #xd3 #xe7 #xc4))
  '(#x6a #x05 #xfa #x82 #x51 #x5f #x27 #xde #xb3 #xd2 #x7c #x80 #xfa #x63 #xd2 #xb6
    #xed #xcb #xb3 #x72) 20)
  '(#xd4 #xe1 #x92 #xb2 #x67 #x8b #x47 #xc9 #xcb #x35 #xba #x4c #x40 #x39 #xc0 #xb4
    #x7e #xd1 #x00 #xe4)))

; tcId 34, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '(#xe3 #x51 #x9f #x32 #xe4 #x49 #x52 #x38 #x53 #x08 #xdb #x54 #x55 #x87 #x8c #xc4) '(#xf7 #xca #x01 #x6f #xf5 #xfa #xe1 #xcc #x11 #x62 #x81 #x96 #xef #xef #x8a #xd1
    #x74 #xc1 #xdc #xb9))
  '(#x53 #xb9 #x4e #xa0 #xd6 #xe0 #xda #x91 #x45 #xa0 #xff #xdb #x5c #xf7 #x08 #x88
    #x9b #x97 #x47 #xfc) 42)
  '(#x21 #xd2 #xa8 #xac #xca #x87 #xa8 #x53 #xff #x2f #x1e #xdb #x90 #x13 #x58 #x78
    #xcb #xd2 #x9b #x63 #x0f #x66 #x86 #x80 #xa4 #x17 #xc0 #x0c #xa7 #x3f #xa8 #xca
    #xcb #x34 #xe8 #x4f #x29 #x48 #x40 #x2c #x19 #x80)))

; tcId 35, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '(#xec #xd6 #xa2 #x27 #xd7 #xab #x14 #xc0 #x68 #xbb #x91 #x7c #x86 #x1c #x8e #xc0) '(#x1c #x35 #x2e #x65 #x59 #x0b #x2f #x76 #x3a #xee #x9f #x44 #x04 #xc8 #x01 #xe7
    #xa0 #x4b #x2a #x8c))
  '(#x3a #xcb #x95 #x82 #xaf #x1a #x90 #x19 #x12 #x6d #x09 #x42 #x2e #x71 #x55 #x19
    #xfd #x33 #x50 #x32) 64)
  '(#xcc #xfe #x34 #x75 #x02 #x99 #x4a #x40 #x7b #x1c #x2b #xf0 #x3d #xb4 #x50 #x39
    #x48 #x50 #x6e #xe2 #xa9 #x9a #x11 #xd7 #x81 #x3a #xe8 #xdd #x57 #xeb #xa2 #x7b
    #x8f #x0a #x65 #xe5 #xc4 #xdb #x66 #x40 #x2d #xa0 #xe4 #x67 #x40 #xfe #xb1 #x79
    #x4f #x85 #x4c #x8c #xf8 #x8b #x3a #x5a #xae #x27 #x56 #x5f #x58 #x80 #xcc #xbf)))

; tcId 36, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '(#x9d #x5b #x4c #x7c #x1b #x75 #x37 #x30 #x0d #x4d #xec #x31 #xf0 #x39 #x5e #x8d
    #xa6 #xeb #x82 #x6d #x7f #xe3 #x8a #x0a #xbf #x4b #x76 #x2d #x69 #x6b) '(#x2e #x4a #x15 #x69 #x88 #x23 #x52 #x08 #xa9 #x3e #x4a #xef #x61 #x43 #x65 #x3b
    #x55 #xe2 #xed #x41))
  '() 20)
  '(#xd9 #xa7 #x9a #x3b #x8f #xce #x13 #xe5 #x5d #xc8 #x5f #x09 #x28 #xb7 #xf9 #xb4
    #x83 #x63 #x24 #x3b)))

; tcId 37, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '(#x80 #xf7 #x68 #xa7 #x58 #xec #x5e #x45 #xc0 #xf2 #xe3 #xfd #x34 #x9e #x43 #x23
    #x47 #xbe #x89 #xd2 #x5e #x00 #x81 #x7a #xae #xa4 #xa1 #xc5 #x10 #xa9) '(#x61 #xa2 #x81 #xd4 #x9f #xc0 #xbd #x30 #x12 #xe1 #xb7 #xf5 #xdc #x17 #xe9 #x80
    #xcf #x61 #x1e #xa9))
  '() 42)
  '(#xe4 #x40 #xde #xd0 #x04 #x51 #x1a #x14 #xdb #xe7 #xfc #xf2 #x60 #x95 #x18 #xe4
    #xbd #x6b #xc6 #x14 #xd1 #xc5 #x62 #x9c #x0d #x08 #x2d #x5c #xa3 #xe5 #xd1 #x26
    #x0b #x46 #xf1 #x08 #xaf #x1e #xa6 #x0d #xc4 #x63)))

; tcId 38, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '(#x5c #x13 #x9f #xd7 #x76 #x92 #x91 #xe5 #x10 #x1c #xc8 #xc1 #xba #x44 #xa3 #x56
    #xb5 #xc3 #xfe #x3d #x13 #xb0 #xa6 #x8e #x69 #xb6 #xc0 #x9f #x28 #xfe) '(#xe9 #x4a #xc3 #x67 #xc6 #xf7 #xce #x07 #xa3 #xe7 #xf8 #x3a #x1e #xa4 #xa0 #xea
    #x26 #x4d #xdc #xd8))
  '() 64)
  '(#x7e #xb2 #xc4 #x4e #x25 #x95 #xf2 #xd5 #x60 #x19 #x89 #x61 #xcc #xae #x66 #x69
    #xfa #xe3 #x85 #xe4 #xb4 #x04 #x05 #x23 #x20 #xa9 #x99 #x48 #x26 #xb3 #x6b #x07
    #x24 #xe6 #x39 #xd0 #x25 #x68 #x53 #x9d #x7b #x12 #xc2 #xc8 #x7d #x3c #x5a #x9b
    #xe0 #x00 #x05 #x2b #xba #x24 #xea #x26 #x2b #x38 #xe8 #x0b #xb7 #x2e #xfd #x54)))

; tcId 39, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '(#x98 #x9b #x8b #x9b #x79 #xab #x82 #x25 #x37 #x03 #xce #x66 #x9a #x05 #x40 #xd3
    #xcf #xed #x69 #xd7 #x54 #xc9 #x02 #xa9 #x36 #x5e #x03 #xc9 #x22 #x36) '(#xf5 #xd2 #x1e #x4a #xac #x89 #xfa #x72 #x56 #x32 #xc7 #x07 #xbd #x89 #xd1 #x00
    #xb9 #x0e #x52 #x88))
  '(#xb0 #x92 #xe1 #xdd #x4f #xaf #xf8 #x17 #x7a #x97 #xe8 #x67 #x16 #xde #x72 #xf9
    #x4b #xee #xcc #x4f) 20)
  '(#x75 #xc3 #xea #xe1 #xd9 #x3d #x28 #xa6 #xa6 #x83 #xa0 #x4f #x44 #x10 #x92 #xe5
    #x6d #x62 #xab #x2d)))

; tcId 40, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '(#x91 #x38 #xad #x17 #xda #xcd #xd0 #xa2 #xa3 #xa3 #xa3 #x7f #xa7 #x82 #xec #x24
    #x32 #x58 #xae #xc9 #xec #xd6 #xb3 #xfb #x59 #x64 #xb2 #xb3 #xdd #x91) '(#x0d #x39 #x09 #xb7 #xc4 #x59 #x3f #x44 #x69 #xdd #xc4 #x48 #x4a #x20 #x82 #xab
    #x2e #xe1 #x8b #xe3))
  '(#x6e #xe1 #xdf #x3a #x97 #x0b #x95 #x06 #xa3 #x89 #x2b #x59 #xf1 #xac #xea #x5e
    #x3c #xa2 #xcf #x47) 42)
  '(#x0c #xa1 #x87 #x6d #x4f #x75 #x44 #x66 #xb9 #x9a #x95 #x73 #x46 #xba #x55 #x6f
    #xbb #xdb #xc8 #x0a #xfa #x6e #x17 #x11 #x19 #x22 #xd5 #x48 #x0a #x0b #x77 #xa2
    #x38 #xf0 #xbc #x40 #x3a #xd6 #xc1 #xb7 #x50 #x53)))

; tcId 41, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '(#x4f #x7e #x27 #xc2 #xef #xd4 #xe2 #xae #x37 #x74 #xfd #x94 #x8d #x95 #xe3 #x0d
    #x40 #xa1 #x6f #xf7 #x99 #xd3 #x1b #xad #x27 #xb3 #x7e #xda #x9b #xc7) '(#x61 #x17 #x10 #x55 #x7b #x5f #x54 #xc9 #x1e #xe6 #x35 #xc3 #x8f #x16 #x22 #x2b
    #x00 #xa7 #x15 #x33))
  '(#xf3 #xcf #xd0 #xfe #x40 #x90 #xc2 #x92 #x72 #x17 #x40 #x5f #x33 #x9b #x45 #x05
    #x53 #xa5 #x11 #x40) 64)
  '(#xa9 #x9a #x33 #x17 #x0d #x65 #x97 #xf7 #xb7 #xc4 #x12 #x5f #x82 #x1b #xff #x6c
    #xc4 #x09 #xf1 #xe2 #x8c #x97 #xfb #xe0 #x25 #x7c #xbf #x15 #xab #xd5 #x32 #xbf
    #x71 #xe8 #x3e #xe5 #x01 #x1e #x01 #xe8 #x08 #x50 #xa0 #x28 #xa5 #x1a #xc8 #xaa
    #xca #x76 #xaf #x6f #x2b #x82 #x4d #x3d #x8e #x33 #x30 #xd0 #x3e #x54 #xd0 #x1c)))

; tcId 42, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '(#xbd #x76 #xfd #x16 #x3a #x2b #xea #x5c #x84 #x07 #x30 #xb4 #x87 #x0d #x16 #x8d
    #x09 #x7c #xba #x61 #xab #x3a #xa0 #x60 #xa3 #x88 #x16 #xa0 #x07 #x11 #x7d #xbc
    #x24 #x5d #x28 #x8c #x67 #x1b #x6a #xe1 #xd2 #xd1 #x18 #x2a #x6c #x67 #x65 #xb1
    #x3f #xf2 #x91 #x05 #x65 #x66 #x0f #x85 #x3d #x0d #x87 #x1d #x0b #xaf #xfd #xa3) '(#x87 #x59 #xcc #xbb #x7c #x28 #xd9 #x5d #x8f #x6c #xd6 #x5c #x3f #x5f #xb5 #x17
    #x45 #x1f #x37 #x68))
  '() 42)
  '(#x30 #x87 #xc9 #x7f #xac #xac #x26 #x28 #xc2 #x5a #x2c #xc9 #x01 #x93 #xe3 #x49
    #xbc #xc5 #x8a #xe6 #xdc #x43 #x5b #x15 #x41 #x41 #xda #x5a #xa1 #x07 #xf0 #xf0
    #x0d #xef #x43 #x14 #x66 #x4a #xcd #xa0 #x96 #xbf)))

; tcId 43, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '(#xd6 #x3f #x8c #xaf #x65 #xf4 #x3c #x2b #x4a #x5e #xfc #x56 #xb6 #xf5 #x86 #x04
    #x50 #xe2 #x37 #xcf #x17 #x25 #x52 #xb1 #x84 #xb0 #x98 #x20 #x78 #x4e #x32 #x96
    #x7f #x5b #xa6 #x40 #x0e #x14 #x31 #x5c #x7e #x78 #x18 #x2c #x1e #xd2 #xf5 #xd6
    #x96 #x4a #x23 #x9d #x92 #x55 #x9c #x5d #xdb #xe1 #x6c #x8e #x27 #xe6 #x20 #x79) '(#x3b #x93 #x04 #xbe #xbc #x85 #x47 #x50 #x10 #x91 #x85 #x7b #x81 #xf4 #xe7 #x70
    #x12 #x18 #x90 #x1f))
  '(#xe2 #x39 #xa9 #xe8 #x8d #xad #x23 #x7d #x55 #x57 #x33 #x6e #xcb #xd7 #x27 #x37
    #x12 #x2a #xb7 #x52) 42)
  '(#xc1 #x95 #xcd #xb2 #x77 #x40 #xe0 #x43 #x43 #xb9 #x4d #x91 #xab #xa2 #x17 #x13
    #xd1 #x3b #xbb #xf9 #xc0 #xa9 #xfe #xc7 #xd9 #x4f #xe1 #x3c #xd0 #xb1 #x16 #xec
    #x28 #x4c #x96 #x69 #x1f #x9c #xcc #xd6 #x2b #x3b)))

; tcId 45, invalid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '(#x4e #x9c #xdb #xfe #x44 #x99 #x15 #x34 #x7c #xe6 #x87 #x13 #xd9 #x71 #x5c #xf8
    #xd0 #xb2 #x55 #x32 #x33 #x10 #xb0 #x86 #xb9 #xf4 #x9c #xc1 #x9c #x37 #x10 #x7a
    #xae #x89 #xcc #x73 #x2e #xa7 #x0c #xd0 #xd7 #xab #x5d #xbb #x77 #xfd #xa8 #xf5
    #xf6 #xe0 #x81 #xde #x73 #x7d #x86 #x75 #xdb #x53 #x73 #xd8 #xfa #x34 #xb3 #x27) '(#xb2 #x01 #x78 #xd1 #xf3 #x66 #x33 #x71 #xd5 #xd3 #x47 #xd7 #xad #xed #x2f #xbc
    #xe4 #xa9 #xc1 #x7d))
  '(#x02 #xf6 #x9f #x05 #x3f #xbe #x21 #x02) 16321)
  :invalid))

; tcId 46, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '() '(#x8e #x9d #xfc #xf6 #x68 #xa8 #xb7 #xe2 #x2c #x8d #x40 #x3c #x35 #xaf #x78 #x32
    #x4d #xaf #xea #xdf))
  '(#xb4 #xd6 #xce #x37 #x7e #xe9 #x8d #x0e #x16 #x14 #xe3 #x86 #x53 #x54 #xcd #xa0
    #x2d #xfe #xb9 #x20 #x10 #xff #xba #xde #x5d #x1f #x7e #x43 #x29 #xf1 #x66 #x99
    #x5a #x67 #x41 #x5d #x56 #x22 #x11 #x28 #xb0 #x4d #xe3 #xe8 #xc4 #x94 #x37 #xb9
    #xe3 #x22 #x98 #x6b #x5f #xe1 #x25 #x6c #x7f #x8c #x81 #x02 #x1b #x99 #xea #x96
    #xae) 80)
  '(#xdd #x84 #xd9 #x50 #x73 #xc8 #x4c #xc9 #xd3 #xd0 #x59 #x85 #x5c #x22 #x0d #x74
    #xf2 #x88 #x64 #x2a #x9f #x73 #xcc #x2f #x20 #xbe #x70 #xbb #xaa #xe2 #x51 #xb4
    #x34 #x1a #x4f #x20 #xa5 #xa9 #xee #x1e #x79 #xf9 #x76 #x12 #x4e #x9e #x32 #x93
    #xf7 #x90 #xc4 #x89 #xa5 #x2a #x00 #xb6 #x40 #x89 #xba #x57 #xdc #x73 #xe0 #xf8
    #x1f #xce #xbb #xcb #x7f #x75 #xc7 #xf9 #xd0 #x2f #x6d #xd4 #xbc #x7b #x54 #x66)))
