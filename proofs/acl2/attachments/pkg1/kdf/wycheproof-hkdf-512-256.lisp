; C2SP/wycheproof c0cfeee0654850a5f407628a00381e6e685227cd
; testvectors_v1/hkdf_sha512_test.json, tcId 47--69.
(in-package "ACL2")
(include-book "hkdf")

; tcId 47, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '() '(#x7e #xf7 #xd4 #xf8 #xc1 #x1d #x94 #x04 #x71 #xcf #x9a #x30 #x48 #xd6 #x6b #x3b
    #x3a #x3d #x9d #xb9 #xfe #xd5 #xf8 #x14 #x19 #xfe #x75 #xdd #x50 #x11 #x6f #x4e))
  '() 20)
  '(#xdf #x0f #x76 #x3d #x07 #x8a #x4c #xa4 #x7f #x4b #xe5 #xcd #xd0 #xe6 #x3b #xd2
    #x5c #x34 #xdd #x8d)))

; tcId 48, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '() '(#x1b #x6c #x7d #x5d #xa0 #x45 #xbf #x8b #xd4 #xac #x30 #x83 #xe8 #xde #x2b #x90
    #x90 #x4b #xc7 #xf7 #x83 #x0b #xef #x87 #x6e #x35 #x5b #x74 #x46 #x6c #xef #x91))
  '() 42)
  '(#x93 #x40 #x66 #xec #x4d #x94 #x6c #x91 #xf2 #xbc #x57 #xa2 #xf2 #x38 #xe9 #x49
    #x4c #x09 #xef #xc3 #x31 #x3d #x0c #x8a #xf0 #x99 #x7e #x29 #x62 #x6d #xac #x9c
    #x7d #xf4 #x50 #xc1 #x34 #x0d #xdd #xdb #x8e #xa4)))

; tcId 49, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '() '(#xb9 #xda #x24 #x2c #x02 #xbf #xe7 #x93 #x64 #xae #xdd #x7a #x32 #x36 #x92 #x19
    #x10 #x92 #xed #xb2 #x09 #x4f #x11 #x26 #x75 #xc2 #x60 #x9a #x38 #x7c #x3b #x21))
  '() 64)
  '(#x60 #xd9 #x35 #xc3 #x68 #x04 #x51 #xbe #xf0 #xb2 #x2b #x3f #x07 #x7a #xd4 #xd7
    #x09 #x76 #x7d #xc4 #x56 #xfa #xcb #xe4 #xd2 #x36 #x7a #x7e #x2e #x72 #xd8 #x45
    #x7d #xfd #x8a #x9f #x86 #x16 #xd3 #x69 #x05 #x98 #x03 #x3e #x07 #x22 #x8b #x3c
    #xb8 #xcc #x36 #x45 #x2a #x6a #xce #x25 #xe3 #xeb #x6b #xfa #x55 #xa4 #x11 #x67)))

; tcId 50, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '() '(#x23 #x62 #x41 #x91 #x96 #x09 #x16 #xaa #xd7 #x03 #x9c #x8e #x9d #xc2 #xec #x4e
    #x04 #xac #x61 #xa2 #x33 #xa0 #x2e #xc6 #x04 #x50 #x21 #x59 #x81 #x23 #xf0 #xcd))
  '(#x60 #xdd #x0d #x13 #x81 #xa0 #x14 #x49 #x1b #x34 #xf0 #xaf #x15 #xe4 #xbe #xbb
    #x8f #x64 #xcb #xd5) 20)
  '(#x4d #x3b #xf3 #x44 #x0b #xde #xf2 #xe8 #x62 #x4d #x89 #xec #xbb #x31 #xff #x8c
    #x7c #xea #x58 #x35)))

; tcId 51, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '() '(#xad #x75 #xf8 #x3c #x7f #xef #x89 #x8a #xb3 #x3a #x42 #x9a #xf3 #x51 #xc1 #x0c
    #xaa #xf3 #x9e #xf2 #x7b #x16 #x1a #x68 #x06 #xd3 #x4f #x1f #x4f #x8b #xe2 #x29))
  '(#x69 #x54 #x6d #x57 #x8a #x21 #x3b #x7f #x2a #xf1 #x01 #xc8 #xef #x53 #x23 #x39
    #x32 #x4d #x43 #xea) 42)
  '(#x06 #x9b #x7e #xe4 #xb0 #x85 #x1d #x49 #x95 #x6e #xe1 #x81 #x3b #xfe #x18 #x34
    #x76 #x1f #xcb #xf4 #xc2 #x6b #xb7 #x06 #xa7 #xcd #x5b #x3a #xcd #xa3 #x26 #x2c
    #xc0 #xff #x41 #xc6 #x15 #xb6 #x59 #xa1 #xaa #xb8)))

; tcId 52, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '() '(#xcb #x55 #xdb #xea #x8b #x91 #xae #x1c #xe0 #xa0 #x7b #x23 #xb1 #x50 #x8c #x2a
    #x93 #x05 #x60 #xb8 #xfe #x72 #x55 #xfc #xc3 #xe3 #x78 #x35 #x80 #x36 #x61 #xfe))
  '(#xb5 #x7d #x6a #xae #xdf #x30 #xbd #x8e #x25 #x86 #x70 #x59 #x76 #x1a #x02 #xc5
    #xd0 #x47 #x8f #x2e) 64)
  '(#x94 #x93 #x50 #x5c #x48 #xe2 #x7c #x8a #x2b #x65 #x59 #x5f #xe7 #x82 #xc0 #xd9
    #x16 #x41 #x71 #x9a #x73 #x8f #x12 #x52 #x43 #xef #x5c #x5f #xb7 #x01 #x13 #x43
    #x2e #x2f #x66 #xd8 #x5e #xc8 #xde #x09 #x49 #xc3 #xd2 #x48 #x9b #x7c #xe5 #x38
    #xd0 #xee #x76 #xc7 #x59 #xf6 #x3a #x4c #xb4 #x47 #xdb #x91 #xf4 #xf4 #x6f #xcb)))

; tcId 53, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '(#xae #xf1 #x0b #x99 #x3b #xa2 #xf9 #xc3 #x90 #xd4 #x29 #x44 #x1b #xd6 #x61 #x2f) '(#x58 #x3b #xb0 #x4b #x87 #x0b #x4b #x17 #x6e #x58 #x25 #x7b #x67 #xff #xa3 #xb8
    #xd4 #xe3 #x39 #x24 #x8f #xb0 #xc3 #x81 #x05 #x67 #x3f #xe7 #x09 #x7c #xe4 #x7c))
  '() 20)
  '(#xfa #xe7 #x7a #x23 #x52 #x66 #x73 #x88 #x61 #xef #xd6 #xca #xbe #xf3 #xf1 #xea
    #x1f #x56 #x8a #xcb)))

; tcId 54, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '(#xd7 #xb1 #x39 #x71 #x62 #xd3 #x11 #xe6 #x03 #xb5 #x21 #x4f #xbe #xa0 #x9d #xd1) '(#xfd #x4e #x56 #xad #xe6 #x48 #xe1 #xcd #x9d #x79 #x7b #x0e #x34 #x17 #x00 #xc6
    #x37 #xb0 #xfa #x69 #xd6 #x4b #x90 #x88 #xf1 #x87 #x10 #x7f #x22 #xdc #xed #x5c))
  '() 42)
  '(#x3e #xcc #x9f #x4d #x6b #xa3 #xcf #x40 #x96 #x32 #x4c #x58 #xba #xf7 #x55 #x43
    #x0b #x69 #x4f #x29 #xbf #xa0 #x51 #x8e #x98 #xa0 #xf8 #xa1 #x55 #xdb #x14 #x07
    #xfe #x7a #xfa #x06 #xaa #x0a #x95 #xfa #xf0 #xd5)))

; tcId 55, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '(#x56 #xaa #xae #xa7 #x67 #xcb #x8a #x0d #x51 #x78 #xc9 #x4d #x47 #x61 #x45 #x9a) '(#x9e #xe5 #x2b #xce #x03 #x4b #x6c #x2b #x86 #xd2 #x80 #xa1 #x6c #xd6 #x75 #x56
    #xde #x34 #xc3 #x8c #x6f #xed #x21 #x66 #xa0 #x0f #x90 #xc1 #x31 #x64 #xa4 #x35))
  '() 64)
  '(#x8e #xbd #x1e #x1a #xa8 #xfc #x14 #xee #x94 #x64 #x44 #xf7 #x5b #x8d #xc5 #xc2
    #xb1 #x5f #x4b #xfa #xd5 #x04 #x4d #xae #x9d #x3c #x4f #x68 #xd0 #x1e #xa9 #x19
    #x41 #x4c #xc4 #xef #xdb #x02 #xad #x9f #xcc #xa9 #x2d #x33 #x41 #xe9 #xca #xe7
    #xe3 #xaa #x9b #xe3 #x18 #x14 #xe2 #xdd #x1d #x64 #xc7 #x2e #x9a #x2f #x3d #x03)))

; tcId 56, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '(#x54 #x5a #x0d #xe7 #x85 #xe5 #x82 #x0e #xc6 #x52 #x68 #xb6 #x3e #x54 #x3c #x03) '(#xcb #x78 #x5e #x56 #x98 #x37 #xf7 #x30 #xa1 #x47 #xfd #x2d #x4f #x53 #xf6 #xe2
    #x97 #x45 #x38 #x17 #xeb #x11 #x72 #x70 #xe2 #xd5 #xc2 #x86 #xbf #xfa #x69 #x1c))
  '(#x63 #x42 #x1f #xe4 #xd3 #x12 #x83 #xe2 #xdc #x3d #x8d #x09 #xbb #xd3 #xf9 #x50
    #x9b #xfd #x7b #x4b) 20)
  '(#xd2 #xca #x6d #x0f #x5e #x27 #x36 #x20 #x09 #xad #x53 #x4c #x87 #x31 #x37 #xe6
    #x43 #xdf #xb7 #x71)))

; tcId 57, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '(#x31 #x7a #x34 #xd7 #x4b #x04 #x6e #x02 #x14 #x93 #xb7 #x50 #xd0 #x58 #x22 #x7d) '(#x10 #x1f #xe3 #x33 #x5e #x82 #x77 #x89 #x56 #x4e #x7e #xf2 #x3a #x2a #x04 #x01
    #xae #x33 #x6d #x64 #x6a #xb1 #x5e #xd4 #xb5 #xed #xce #x68 #x01 #xf1 #x28 #xf0))
  '(#x8f #x9b #x9f #x4b #xb9 #xed #x5e #xbd #xa3 #x7e #xa2 #x8f #x97 #xae #xe4 #x0d
    #x53 #x3a #x56 #xc9) 42)
  '(#x22 #xb3 #x0c #x78 #x25 #x57 #x0a #xdc #x13 #x0f #x54 #x8a #x2a #x16 #xeb #x50
    #xbb #x08 #x88 #x29 #xb7 #x6a #xe7 #xe1 #x20 #xe3 #x89 #x2c #xd3 #x4c #x89 #x82
    #xc4 #xdd #x02 #x9b #x01 #x1b #x8b #xc1 #xb6 #x90)))

; tcId 58, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '(#x19 #x56 #xce #x69 #xbc #x08 #xe4 #x5c #xe8 #x6f #x5d #xca #x57 #xd0 #x72 #x3a) '(#x62 #xdc #x1c #xec #xc7 #xf4 #x44 #xd9 #x24 #xe2 #x0e #x9e #x3c #xde #xf1 #x83
    #xb5 #x12 #x0b #x1f #x5b #xf8 #x63 #x51 #x98 #x26 #xfa #xd2 #x84 #xc8 #x83 #xd9))
  '(#x0c #xf3 #xa7 #x82 #x3b #x83 #x0f #x35 #x42 #xed #x7e #x66 #xb4 #x7b #xe8 #x7c
    #x47 #xe6 #xda #x99) 64)
  '(#x35 #x1b #x18 #xc9 #x75 #x8f #xc7 #xf1 #x44 #xfd #x79 #xb8 #x1f #xc9 #x87 #x1e
    #xe8 #xa3 #x30 #xd1 #x6a #x0c #x26 #xc7 #xf7 #xf7 #x45 #x61 #x1a #xeb #x98 #xef
    #x00 #x02 #x44 #xe0 #x7e #xd7 #xb3 #xc1 #x4f #x26 #xb3 #xcf #x97 #x8e #xc2 #xb6
    #xaf #xbf #x15 #xb7 #x66 #x95 #xd3 #x21 #x62 #x78 #xd7 #x04 #x0f #x7a #x80 #xb9)))

; tcId 59, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '(#xbe #x74 #x47 #x80 #x20 #x0e #xd6 #xf2 #x02 #x7f #xae #x8b #x64 #xf2 #xde #x0d
    #xa9 #x92 #x36 #x9a #x19 #x50 #x9e #x59 #x0c #x36 #xf8 #x2d #x81 #xf3) '(#x2c #x1f #xdb #xf9 #xa2 #xfe #x9b #xfd #xdc #xcf #xd8 #xed #xd7 #x23 #x55 #x51
    #xfb #x50 #xe6 #x42 #x50 #x0f #x29 #xe5 #x42 #x5e #xf7 #xf0 #xe7 #x8d #x39 #x05))
  '() 20)
  '(#x84 #x6d #xf7 #x95 #xf6 #x55 #x45 #xe0 #x43 #xca #xe9 #x85 #xaf #x72 #xdd #x73
    #x28 #x25 #x26 #x35)))

; tcId 60, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '(#xbb #x86 #x9f #xb1 #x18 #x2f #x74 #xb6 #x51 #x54 #xd5 #xe5 #x3f #x45 #xb0 #xfc
    #x3a #x1d #x8a #x6e #xac #x58 #xea #xe2 #xc0 #x77 #xfb #x29 #x57 #x4c) '(#x99 #xe1 #x68 #x8f #xbc #x1d #x2f #x2c #xab #x80 #xab #x95 #xa8 #x6b #x30 #x1b
    #xe9 #xc6 #xd9 #x96 #xaa #xc4 #xf1 #x3f #xf7 #xe7 #x07 #x48 #x71 #x26 #xbb #x89))
  '() 42)
  '(#x5d #xcf #xea #x78 #x08 #x77 #x67 #x47 #xa6 #x3e #x37 #x21 #x22 #x40 #x4b #x32
    #x07 #x21 #xd0 #x4d #x1e #x93 #xac #xd7 #x20 #xb0 #x6b #x89 #x66 #x68 #xf8 #x6e
    #xcf #x22 #x08 #x1e #x48 #xc7 #x84 #xdf #x71 #x4a)))

; tcId 61, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '(#x02 #x6a #xe3 #xd9 #xc6 #xb5 #x17 #x54 #x26 #xc0 #xcd #x00 #x0b #x06 #xa8 #xea
    #xa9 #x88 #x79 #x41 #x82 #x06 #x08 #x60 #x2a #x01 #xcd #x5f #xd8 #x91) '(#xd8 #xba #x14 #x14 #x5c #x3b #x74 #x9c #x50 #xe2 #x2f #xf5 #x8f #x55 #x2d #xde
    #x9d #xcb #xce #x9f #xce #x3c #x32 #x90 #xca #x3a #x2c #xa0 #x4f #x3d #x1e #xac))
  '() 64)
  '(#xe1 #x82 #x3b #x02 #x92 #x82 #x55 #x42 #x4f #x58 #x18 #xf0 #x24 #xde #x3a #x12
    #x53 #x7f #x7d #x10 #x49 #x95 #x49 #x42 #x9a #x66 #x16 #x64 #xb8 #xc6 #x4a #xec
    #x9f #x15 #xc1 #xd7 #x1b #x49 #x97 #xce #x64 #x48 #x3e #x9a #xb2 #xbe #xf0 #xea
    #x25 #xe2 #x57 #x80 #xa7 #xab #xd9 #xca #x97 #xa3 #x92 #x0f #x45 #xa6 #x7c #x4c)))

; tcId 62, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '(#xf2 #x9d #xf8 #xb8 #x03 #x52 #xca #x0c #x08 #x10 #x9e #x0f #xce #xdd #x4c #x24
    #xdd #x05 #x47 #xf4 #xf2 #xc6 #x7c #xf5 #x1c #xaf #x35 #x53 #xe7 #xcc) '(#x39 #x33 #x36 #x09 #x60 #xbc #xbb #x94 #x26 #x26 #x44 #xf8 #x1f #xc8 #x32 #xb1
    #x5e #xb4 #x78 #x34 #xf7 #x97 #x57 #x7f #xd9 #xfa #x6c #x21 #x10 #xee #x22 #xd0))
  '(#xff #xbb #x2b #x91 #xb5 #x60 #x79 #x0c #xef #x1e #xb6 #x10 #xe0 #x13 #x08 #x29
    #x86 #xb4 #x7f #xdb) 20)
  '(#x55 #x7e #xfb #xdc #x7f #x49 #xf5 #x66 #xab #xe8 #x7d #xac #x7a #x6d #xee #x0f
    #x0c #x63 #x27 #x9f)))

; tcId 63, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '(#x91 #x84 #x03 #x21 #xa9 #xa3 #x03 #x02 #x85 #xdf #x66 #x8a #xfe #xc6 #x0a #x46
    #x57 #x9b #x70 #x95 #xf3 #xc3 #x57 #xbf #xa3 #xe4 #x03 #xeb #x20 #x80) '(#x5a #xd1 #xac #x7e #xb7 #x6f #xa7 #xcc #x05 #xa3 #x0a #x6f #x62 #x36 #xe2 #x5d
    #x90 #x6b #xb0 #x16 #x0c #xbf #x5f #x89 #x35 #x08 #x87 #x52 #x3c #xb3 #xf7 #xfe))
  '(#x7d #xa7 #xc7 #xa7 #x9c #x9d #x94 #xbe #xe3 #xb5 #x61 #xe5 #x32 #x76 #x6f #x8c
    #xb3 #x29 #xa1 #x1e) 42)
  '(#xff #x7f #x4f #xe4 #x77 #xc7 #xe6 #xae #x93 #x29 #x1e #xb1 #x9d #x7d #xff #x4e
    #x5e #x7a #x1e #x75 #x8b #xc1 #xd9 #x16 #xd3 #x97 #x5b #x01 #x11 #x43 #x45 #x9c
    #xa8 #x21 #x92 #xca #xb3 #xe2 #x8b #x5c #xcc #x71)))

; tcId 64, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '(#x31 #xa1 #x44 #xd8 #xfd #x2c #x31 #xec #x7d #x6f #xd6 #x3d #xe0 #xc7 #x0e #x15
    #x14 #x9e #xc0 #xf1 #x05 #x95 #xea #x2d #x3e #x4a #x7d #xb5 #x48 #x26) '(#x59 #xee #x84 #x95 #xdd #x17 #x44 #xf0 #x6c #xd1 #x00 #x98 #x58 #xda #x52 #xfc
    #x81 #x49 #x0e #x15 #x47 #xe0 #xf8 #xb1 #x73 #xda #x08 #x18 #xdc #xfa #x0a #xd3))
  '(#x4d #x5c #xa4 #xab #x21 #xd0 #x9a #xd0 #x4d #x3c #x7a #x71 #xb5 #xc8 #xa8 #x82
    #x2f #x1e #xc8 #x08) 64)
  '(#x9c #xa5 #xae #xbd #x96 #x1d #xc4 #x2f #xc4 #x0e #xea #x99 #xd1 #x2a #x19 #x6f
    #x6c #x34 #xd3 #x6a #xa0 #xf3 #x78 #x41 #x57 #xdb #x68 #xf6 #xe1 #xfe #xae #x71
    #xfe #x45 #xf8 #xae #x63 #x24 #x8b #x12 #xf5 #x2a #x96 #x10 #x9b #x03 #x10 #x19
    #x70 #xf5 #x80 #xea #xed #xb7 #xaf #xc2 #x95 #x15 #x86 #x1c #x75 #xce #x38 #x98)))

; tcId 65, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '(#x80 #x16 #x97 #x81 #xfc #x54 #xf9 #xc4 #x9e #x85 #x2e #x49 #xb7 #x24 #x61 #x74
    #xb7 #x01 #x7e #x02 #xd2 #xce #x71 #xbc #x7c #xe8 #x51 #xb8 #x21 #x51 #x68 #x8b
    #x34 #xce #x1f #x20 #x39 #x30 #xe0 #x0b #x7f #x6e #x8d #x56 #xb5 #x1b #x3d #x33
    #xd6 #x88 #xfe #x24 #xdc #x17 #xa9 #x35 #x33 #x2e #xd3 #x23 #x72 #xca #xd5 #x75) '(#x26 #xc1 #x00 #xdb #x69 #x7f #x01 #xab #x99 #x8b #xe4 #x3a #xfb #xc2 #x94 #xcd
    #xd0 #x55 #x4e #x43 #xad #x75 #xa6 #xce #x5d #xe4 #xc5 #xfa #x42 #x77 #x60 #xdc))
  '() 42)
  '(#xa0 #x48 #x99 #x64 #x20 #xf0 #x32 #x55 #xdb #x20 #x09 #x76 #x4b #x34 #x98 #x59
    #x68 #x3b #xaa #xd2 #x6a #x5c #x8f #xea #x6c #x16 #x51 #xc2 #x2c #x5b #xa0 #xd6
    #x5e #xc1 #x3e #x04 #x92 #x73 #xc5 #x61 #x56 #xca)))

; tcId 66, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '(#xe3 #x65 #xc6 #x8a #x08 #xcc #x9a #x36 #xd6 #x04 #x4c #x5e #x10 #x8d #x78 #x4e
    #x80 #x1d #xa1 #x0f #x66 #xae #x26 #x6f #xec #x61 #x4d #x63 #xc6 #x8c #xaf #x22
    #x2b #xa7 #x5a #xc7 #x69 #x9b #xef #xa2 #xe9 #xf3 #x03 #x03 #x8d #x0e #x2d #x07
    #xfe #x38 #x18 #xff #xf8 #x64 #x06 #x8d #x2b #x71 #x4f #x17 #x58 #xa5 #xf1 #x1d) '(#x5e #x4c #x5e #x30 #x0c #xd1 #x33 #x7f #x3b #x83 #x3c #xe4 #xd3 #xa0 #xbc #x13
    #xb5 #xa4 #x57 #x57 #x7e #x15 #x7a #x94 #x71 #x5b #x04 #x18 #x33 #x88 #x2f #xc2))
  '(#x49 #x6e #xb6 #x08 #x8e #xbc #xfd #x20 #xd1 #x61 #x1b #xd1 #x8a #xe3 #x6e #xa8
    #xb6 #xa6 #x25 #x9e) 42)
  '(#x02 #xad #xb7 #xff #xc8 #x32 #x57 #xe7 #xf2 #x1a #xd3 #xc4 #x93 #xa8 #xcc #x5d
    #x4b #xb4 #x3d #xb6 #x8b #x4d #xef #xd2 #x46 #xe5 #xf8 #x5d #xc9 #xf9 #xee #xad
    #xd5 #x94 #x1e #x93 #x3e #xed #xae #xb3 #xf7 #x95)))

; tcId 68, invalid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '(#x64 #x60 #x0a #x75 #xd1 #xef #xe1 #xf4 #x75 #x21 #x84 #x28 #xfe #x0f #x93 #xcb
    #xb9 #x35 #xe5 #xe3 #x02 #x3b #x09 #xa7 #x5f #xb4 #x22 #xf5 #xb1 #xad #x68 #x65
    #xe2 #xbe #xe1 #xd7 #x79 #x43 #x58 #x33 #x37 #x35 #x4e #x50 #x7e #xb5 #xbb #x43
    #xc5 #x32 #xbb #x40 #x72 #xd8 #x84 #x28 #xd7 #x3f #x72 #xd9 #xe5 #xf3 #xe8 #x3d) '(#x27 #xd5 #xda #xd2 #x65 #x40 #xe3 #xf6 #x57 #x98 #xc7 #xb7 #x4b #x91 #x57 #xfe
    #x35 #x93 #xa5 #xab #x61 #x86 #x48 #x71 #x3d #x7d #x28 #xdf #x3c #x7c #x9c #x0c))
  '(#x3d #x97 #x32 #xf5 #x26 #x8f #x67 #x3d) 16321)
  :invalid))

; tcId 69, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '() '(#xd2 #xee #x68 #x59 #xf3 #xe5 #x2e #x45 #x6f #x4b #x0e #x19 #x25 #x2f #x3b #xa4
    #x53 #x10 #x2f #xb4 #xde #x68 #x5b #x98 #x23 #xa6 #x52 #xac #xb2 #xf8 #x70 #x39))
  '(#x08 #x6e #x8d #xc0 #xaa #x05 #x53 #x89 #x26 #xdc #x74 #xe8 #x98 #x57 #x23 #x2a
    #xa7 #xd1 #xfd #xc3 #xf6 #xca #x29 #xdd #xda #xba #x48 #xdd #x68 #x2b #xcf #x1c
    #xfe #x08 #x70 #x0e #x2a #x5a #x71 #x02 #xd0 #x1e #x57 #xa9 #x3b #xca #x26 #x68
    #xde #xe9 #x53 #x39 #xd5 #xdb #x6b #x6a #x2e #x7e #x5f #xa6 #x66 #x67 #xb8 #xd5
    #xb8) 80)
  '(#xee #x9e #x80 #x55 #x19 #x14 #x98 #xf0 #x09 #xd4 #x97 #xb5 #xd8 #xe5 #x39 #x7a
    #x7b #x60 #x2f #x78 #xbc #xa5 #x2b #x52 #xcb #x30 #x1a #x96 #x73 #xbb #xfc #x07
    #xca #xa9 #x98 #x6b #x95 #x17 #xb7 #x0b #xc0 #x15 #xaa #x5d #x54 #x91 #xc9 #x23
    #x1d #x95 #xcb #x01 #xc6 #xc5 #x4d #xe1 #xf5 #x82 #x19 #xec #xd2 #x75 #xc1 #xc4
    #xd9 #xde #xda #x42 #x33 #x1d #xd7 #x0b #xbb #x5d #x07 #xb0 #x3c #x21 #x9a #x5c)))
