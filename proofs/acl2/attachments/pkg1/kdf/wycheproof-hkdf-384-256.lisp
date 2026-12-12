; C2SP/wycheproof c0cfeee0654850a5f407628a00381e6e685227cd
; testvectors_v1/hkdf_sha384_test.json, tcId 47--69.
(in-package "ACL2")
(include-book "hkdf")

; tcId 47, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '() '(#x7e #xf7 #xd4 #xf8 #xc1 #x1d #x94 #x04 #x71 #xcf #x9a #x30 #x48 #xd6 #x6b #x3b
    #x3a #x3d #x9d #xb9 #xfe #xd5 #xf8 #x14 #x19 #xfe #x75 #xdd #x50 #x11 #x6f #x4e))
  '() 20)
  '(#xfb #x61 #x26 #xce #xe3 #xfa #x17 #x03 #x56 #xa8 #x1f #x12 #x5d #xaf #x02 #xb3
    #x01 #xbc #xdc #xce)))

; tcId 48, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '() '(#x1b #x6c #x7d #x5d #xa0 #x45 #xbf #x8b #xd4 #xac #x30 #x83 #xe8 #xde #x2b #x90
    #x90 #x4b #xc7 #xf7 #x83 #x0b #xef #x87 #x6e #x35 #x5b #x74 #x46 #x6c #xef #x91))
  '() 42)
  '(#x45 #xae #x2d #xbb #xa5 #x80 #xd7 #x9c #xf8 #x35 #x28 #xcf #x90 #xe6 #x09 #xc2
    #x86 #xba #xe7 #xc4 #x6d #xbb #x13 #x76 #x89 #x38 #xd8 #x89 #x56 #xdb #x38 #xd5
    #x02 #xe4 #x19 #x51 #x15 #x80 #x12 #xc1 #x50 #xd1)))

; tcId 49, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '() '(#xb9 #xda #x24 #x2c #x02 #xbf #xe7 #x93 #x64 #xae #xdd #x7a #x32 #x36 #x92 #x19
    #x10 #x92 #xed #xb2 #x09 #x4f #x11 #x26 #x75 #xc2 #x60 #x9a #x38 #x7c #x3b #x21))
  '() 64)
  '(#xa2 #xf3 #x4d #x22 #xe3 #x1e #x16 #xdf #xe0 #x65 #xec #x1c #x1a #xd2 #x34 #x51
    #xf4 #xd3 #x5f #xb5 #x88 #x47 #x69 #x27 #x2b #x7d #x3e #x6b #x79 #x4c #x6c #xbb
    #xa1 #xd8 #x22 #xa1 #xc4 #x13 #x39 #x87 #x71 #x0f #xe8 #x52 #x7a #x7f #xba #xfa
    #xa2 #xf6 #x2a #x99 #x60 #x53 #xdd #x86 #x74 #xd2 #x15 #x23 #x9f #x3c #x39 #x4d)))

; tcId 50, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '() '(#x23 #x62 #x41 #x91 #x96 #x09 #x16 #xaa #xd7 #x03 #x9c #x8e #x9d #xc2 #xec #x4e
    #x04 #xac #x61 #xa2 #x33 #xa0 #x2e #xc6 #x04 #x50 #x21 #x59 #x81 #x23 #xf0 #xcd))
  '(#x60 #xdd #x0d #x13 #x81 #xa0 #x14 #x49 #x1b #x34 #xf0 #xaf #x15 #xe4 #xbe #xbb
    #x8f #x64 #xcb #xd5) 20)
  '(#xef #x67 #xa7 #x80 #x12 #xa4 #xe4 #x8a #xef #xaf #x42 #xdb #xd1 #x1e #xf3 #xca
    #x94 #xfb #x81 #xa7)))

; tcId 51, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '() '(#xad #x75 #xf8 #x3c #x7f #xef #x89 #x8a #xb3 #x3a #x42 #x9a #xf3 #x51 #xc1 #x0c
    #xaa #xf3 #x9e #xf2 #x7b #x16 #x1a #x68 #x06 #xd3 #x4f #x1f #x4f #x8b #xe2 #x29))
  '(#x69 #x54 #x6d #x57 #x8a #x21 #x3b #x7f #x2a #xf1 #x01 #xc8 #xef #x53 #x23 #x39
    #x32 #x4d #x43 #xea) 42)
  '(#x3d #x7f #x8c #x5a #x3b #x02 #x50 #xb5 #xa6 #x0f #x03 #x5e #x9b #xab #x29 #xb6
    #xac #x3e #xe9 #xb0 #x1a #xca #x3e #x3a #x64 #x9b #x17 #x7a #x66 #xaf #xb6 #x09
    #x84 #x73 #x69 #x85 #x3a #x57 #x8f #x7e #x0f #x63)))

; tcId 52, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '() '(#xcb #x55 #xdb #xea #x8b #x91 #xae #x1c #xe0 #xa0 #x7b #x23 #xb1 #x50 #x8c #x2a
    #x93 #x05 #x60 #xb8 #xfe #x72 #x55 #xfc #xc3 #xe3 #x78 #x35 #x80 #x36 #x61 #xfe))
  '(#xb5 #x7d #x6a #xae #xdf #x30 #xbd #x8e #x25 #x86 #x70 #x59 #x76 #x1a #x02 #xc5
    #xd0 #x47 #x8f #x2e) 64)
  '(#xbf #xd4 #xc6 #x4e #xe5 #x90 #x6c #x00 #x06 #xc4 #xc8 #x3f #xd8 #xa4 #xb7 #x48
    #xa6 #xe2 #x53 #x31 #xd2 #x04 #xa0 #xa8 #x12 #x83 #x8f #x47 #x3f #x39 #x7d #x13
    #xc3 #x87 #xdd #x0d #x0c #xa1 #xd3 #x64 #x2d #x81 #xe3 #x2a #xab #x5a #xe8 #x5f
    #xc9 #x6d #xcb #xbb #x2c #xd2 #xca #xaf #x72 #xeb #x44 #x50 #x49 #x4d #x17 #x57)))

; tcId 53, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '(#xae #xf1 #x0b #x99 #x3b #xa2 #xf9 #xc3 #x90 #xd4 #x29 #x44 #x1b #xd6 #x61 #x2f) '(#x58 #x3b #xb0 #x4b #x87 #x0b #x4b #x17 #x6e #x58 #x25 #x7b #x67 #xff #xa3 #xb8
    #xd4 #xe3 #x39 #x24 #x8f #xb0 #xc3 #x81 #x05 #x67 #x3f #xe7 #x09 #x7c #xe4 #x7c))
  '() 20)
  '(#xa3 #x43 #xa3 #x10 #x84 #x35 #xe7 #x2b #xa0 #xd9 #x11 #xc8 #x01 #xbc #x7f #x5f
    #x96 #x7d #xda #xf8)))

; tcId 54, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '(#xd7 #xb1 #x39 #x71 #x62 #xd3 #x11 #xe6 #x03 #xb5 #x21 #x4f #xbe #xa0 #x9d #xd1) '(#xfd #x4e #x56 #xad #xe6 #x48 #xe1 #xcd #x9d #x79 #x7b #x0e #x34 #x17 #x00 #xc6
    #x37 #xb0 #xfa #x69 #xd6 #x4b #x90 #x88 #xf1 #x87 #x10 #x7f #x22 #xdc #xed #x5c))
  '() 42)
  '(#x11 #x95 #x35 #x37 #x56 #x87 #x8a #x03 #x0f #x28 #x2b #xcb #x1b #x6a #x4d #xd9
    #xb4 #x41 #x3d #x96 #x07 #x0d #x02 #xae #x45 #x9c #x61 #x67 #xdb #x15 #x1c #xe9
    #x88 #xd8 #xd7 #x77 #x8c #x87 #x2c #x7e #x45 #x45)))

; tcId 55, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '(#x56 #xaa #xae #xa7 #x67 #xcb #x8a #x0d #x51 #x78 #xc9 #x4d #x47 #x61 #x45 #x9a) '(#x9e #xe5 #x2b #xce #x03 #x4b #x6c #x2b #x86 #xd2 #x80 #xa1 #x6c #xd6 #x75 #x56
    #xde #x34 #xc3 #x8c #x6f #xed #x21 #x66 #xa0 #x0f #x90 #xc1 #x31 #x64 #xa4 #x35))
  '() 64)
  '(#x78 #xbe #xd0 #x87 #xc8 #x2d #x9d #x93 #xb9 #x90 #xb8 #xe3 #x79 #x7b #x39 #xa3
    #x94 #x84 #xc2 #xc4 #xeb #x75 #xcc #x23 #x3b #xc9 #x1a #x2a #xe7 #x85 #x65 #xd2
    #x49 #x59 #xc7 #x0b #x1b #x55 #x91 #x8d #x6f #x3d #x52 #xee #x5d #xa7 #x55 #x61
    #xfd #x01 #x5b #xc9 #xdf #x24 #x14 #x8a #xa6 #x3b #x85 #x5c #xcd #x94 #x27 #x45)))

; tcId 56, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '(#x54 #x5a #x0d #xe7 #x85 #xe5 #x82 #x0e #xc6 #x52 #x68 #xb6 #x3e #x54 #x3c #x03) '(#xcb #x78 #x5e #x56 #x98 #x37 #xf7 #x30 #xa1 #x47 #xfd #x2d #x4f #x53 #xf6 #xe2
    #x97 #x45 #x38 #x17 #xeb #x11 #x72 #x70 #xe2 #xd5 #xc2 #x86 #xbf #xfa #x69 #x1c))
  '(#x63 #x42 #x1f #xe4 #xd3 #x12 #x83 #xe2 #xdc #x3d #x8d #x09 #xbb #xd3 #xf9 #x50
    #x9b #xfd #x7b #x4b) 20)
  '(#xc5 #xd6 #xc5 #xd2 #x8d #x7f #xe1 #xfb #x7e #xbe #x39 #x86 #x39 #xc1 #x04 #x40
    #x66 #xc1 #x9c #x14)))

; tcId 57, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '(#x31 #x7a #x34 #xd7 #x4b #x04 #x6e #x02 #x14 #x93 #xb7 #x50 #xd0 #x58 #x22 #x7d) '(#x10 #x1f #xe3 #x33 #x5e #x82 #x77 #x89 #x56 #x4e #x7e #xf2 #x3a #x2a #x04 #x01
    #xae #x33 #x6d #x64 #x6a #xb1 #x5e #xd4 #xb5 #xed #xce #x68 #x01 #xf1 #x28 #xf0))
  '(#x8f #x9b #x9f #x4b #xb9 #xed #x5e #xbd #xa3 #x7e #xa2 #x8f #x97 #xae #xe4 #x0d
    #x53 #x3a #x56 #xc9) 42)
  '(#xa6 #xeb #xd8 #x28 #xa8 #x07 #x49 #x18 #x47 #x77 #xb5 #x88 #x24 #x03 #x29 #xd6
    #xa6 #x28 #xc3 #x3a #xe1 #x0f #xdf #xbf #x3a #x92 #x65 #x20 #x5e #x66 #xd1 #x6a
    #x78 #x47 #xfd #x6b #x46 #x91 #xeb #x8a #x68 #x33)))

; tcId 58, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '(#x19 #x56 #xce #x69 #xbc #x08 #xe4 #x5c #xe8 #x6f #x5d #xca #x57 #xd0 #x72 #x3a) '(#x62 #xdc #x1c #xec #xc7 #xf4 #x44 #xd9 #x24 #xe2 #x0e #x9e #x3c #xde #xf1 #x83
    #xb5 #x12 #x0b #x1f #x5b #xf8 #x63 #x51 #x98 #x26 #xfa #xd2 #x84 #xc8 #x83 #xd9))
  '(#x0c #xf3 #xa7 #x82 #x3b #x83 #x0f #x35 #x42 #xed #x7e #x66 #xb4 #x7b #xe8 #x7c
    #x47 #xe6 #xda #x99) 64)
  '(#xb8 #x29 #xa0 #xd3 #xf4 #xef #x7a #x29 #x7e #x29 #x7c #x1b #x14 #x11 #xce #x3c
    #xb2 #x5b #x76 #x5d #x13 #x69 #x02 #x62 #x34 #x33 #xe4 #x6d #x3b #x45 #xe1 #x78
    #x35 #x91 #x01 #x95 #x61 #xf1 #x1e #xd7 #x77 #x9d #x5d #x4e #x9f #x9e #x93 #x2d
    #xc6 #xeb #x4e #x11 #xb7 #x91 #xc6 #xee #x61 #x3e #xe8 #xb9 #x31 #x96 #x99 #x9b)))

; tcId 59, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '(#xbe #x74 #x47 #x80 #x20 #x0e #xd6 #xf2 #x02 #x7f #xae #x8b #x64 #xf2 #xde #x0d
    #xa9 #x92 #x36 #x9a #x19 #x50 #x9e #x59 #x0c #x36 #xf8 #x2d #x81 #xf3) '(#x2c #x1f #xdb #xf9 #xa2 #xfe #x9b #xfd #xdc #xcf #xd8 #xed #xd7 #x23 #x55 #x51
    #xfb #x50 #xe6 #x42 #x50 #x0f #x29 #xe5 #x42 #x5e #xf7 #xf0 #xe7 #x8d #x39 #x05))
  '() 20)
  '(#xa5 #x28 #x56 #x09 #x61 #x91 #x04 #x69 #xc9 #x7c #x9a #xb5 #x0d #xe0 #x41 #x9a
    #x05 #x71 #x46 #xd1)))

; tcId 60, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '(#xbb #x86 #x9f #xb1 #x18 #x2f #x74 #xb6 #x51 #x54 #xd5 #xe5 #x3f #x45 #xb0 #xfc
    #x3a #x1d #x8a #x6e #xac #x58 #xea #xe2 #xc0 #x77 #xfb #x29 #x57 #x4c) '(#x99 #xe1 #x68 #x8f #xbc #x1d #x2f #x2c #xab #x80 #xab #x95 #xa8 #x6b #x30 #x1b
    #xe9 #xc6 #xd9 #x96 #xaa #xc4 #xf1 #x3f #xf7 #xe7 #x07 #x48 #x71 #x26 #xbb #x89))
  '() 42)
  '(#x68 #x60 #x34 #x83 #x91 #xa1 #x48 #xef #xd7 #xb3 #xbb #x90 #xbc #xa9 #x0b #x4a
    #xe8 #xed #x58 #x96 #xe9 #x23 #x11 #x0e #x7a #x17 #x80 #xe0 #x6f #xdc #xd2 #x48
    #x86 #x1f #x85 #x07 #x5f #x09 #x0a #x40 #x6d #xef)))

; tcId 61, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '(#x02 #x6a #xe3 #xd9 #xc6 #xb5 #x17 #x54 #x26 #xc0 #xcd #x00 #x0b #x06 #xa8 #xea
    #xa9 #x88 #x79 #x41 #x82 #x06 #x08 #x60 #x2a #x01 #xcd #x5f #xd8 #x91) '(#xd8 #xba #x14 #x14 #x5c #x3b #x74 #x9c #x50 #xe2 #x2f #xf5 #x8f #x55 #x2d #xde
    #x9d #xcb #xce #x9f #xce #x3c #x32 #x90 #xca #x3a #x2c #xa0 #x4f #x3d #x1e #xac))
  '() 64)
  '(#x29 #x71 #x19 #x83 #x70 #x62 #x27 #xf9 #xe9 #xcb #x20 #x75 #x4c #x22 #xb0 #xff
    #x22 #x28 #x54 #x7a #x58 #x82 #x72 #x5e #x10 #xc8 #x23 #x0a #x20 #xbe #xd7 #xf8
    #xde #x41 #xf6 #xf5 #xef #x3d #xeb #xa7 #x19 #x4f #x3e #xd3 #xcd #x4c #x14 #xa6
    #xb2 #xc4 #xe1 #x1a #x06 #xbf #x4b #xa4 #x9b #x9a #x7d #x11 #x03 #xa4 #x13 #x0e)))

; tcId 62, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '(#xf2 #x9d #xf8 #xb8 #x03 #x52 #xca #x0c #x08 #x10 #x9e #x0f #xce #xdd #x4c #x24
    #xdd #x05 #x47 #xf4 #xf2 #xc6 #x7c #xf5 #x1c #xaf #x35 #x53 #xe7 #xcc) '(#x39 #x33 #x36 #x09 #x60 #xbc #xbb #x94 #x26 #x26 #x44 #xf8 #x1f #xc8 #x32 #xb1
    #x5e #xb4 #x78 #x34 #xf7 #x97 #x57 #x7f #xd9 #xfa #x6c #x21 #x10 #xee #x22 #xd0))
  '(#xff #xbb #x2b #x91 #xb5 #x60 #x79 #x0c #xef #x1e #xb6 #x10 #xe0 #x13 #x08 #x29
    #x86 #xb4 #x7f #xdb) 20)
  '(#x97 #x11 #xed #x90 #x01 #x37 #xb8 #x37 #xad #x9d #x8f #x6a #xf1 #x4b #x61 #x28
    #x17 #xbf #x4c #x49)))

; tcId 63, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '(#x91 #x84 #x03 #x21 #xa9 #xa3 #x03 #x02 #x85 #xdf #x66 #x8a #xfe #xc6 #x0a #x46
    #x57 #x9b #x70 #x95 #xf3 #xc3 #x57 #xbf #xa3 #xe4 #x03 #xeb #x20 #x80) '(#x5a #xd1 #xac #x7e #xb7 #x6f #xa7 #xcc #x05 #xa3 #x0a #x6f #x62 #x36 #xe2 #x5d
    #x90 #x6b #xb0 #x16 #x0c #xbf #x5f #x89 #x35 #x08 #x87 #x52 #x3c #xb3 #xf7 #xfe))
  '(#x7d #xa7 #xc7 #xa7 #x9c #x9d #x94 #xbe #xe3 #xb5 #x61 #xe5 #x32 #x76 #x6f #x8c
    #xb3 #x29 #xa1 #x1e) 42)
  '(#x53 #xdf #x92 #x65 #x24 #xa4 #xf0 #xb3 #x41 #xe4 #x5b #xea #xa0 #xa5 #x88 #xa4
    #xa5 #xd4 #x62 #xb6 #x47 #xdd #x45 #x9e #x24 #xfc #x17 #x88 #x23 #x7b #x16 #x13
    #x77 #xf5 #xb8 #xa5 #x61 #x23 #x4d #x78 #x73 #x2c)))

; tcId 64, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '(#x31 #xa1 #x44 #xd8 #xfd #x2c #x31 #xec #x7d #x6f #xd6 #x3d #xe0 #xc7 #x0e #x15
    #x14 #x9e #xc0 #xf1 #x05 #x95 #xea #x2d #x3e #x4a #x7d #xb5 #x48 #x26) '(#x59 #xee #x84 #x95 #xdd #x17 #x44 #xf0 #x6c #xd1 #x00 #x98 #x58 #xda #x52 #xfc
    #x81 #x49 #x0e #x15 #x47 #xe0 #xf8 #xb1 #x73 #xda #x08 #x18 #xdc #xfa #x0a #xd3))
  '(#x4d #x5c #xa4 #xab #x21 #xd0 #x9a #xd0 #x4d #x3c #x7a #x71 #xb5 #xc8 #xa8 #x82
    #x2f #x1e #xc8 #x08) 64)
  '(#x87 #x2b #x0f #x00 #x77 #x19 #xa9 #x99 #xf5 #x73 #xdc #x40 #x30 #x4d #x13 #x79
    #x4b #x9e #x6d #x3e #x56 #x34 #x6a #xf1 #x1e #xdc #xf9 #xb2 #x54 #x98 #x29 #x51
    #x11 #x2d #x64 #x3f #x78 #xdb #x42 #x54 #x96 #x8f #x47 #xf6 #x93 #xdb #xbb #xb1
    #x3a #xdb #xe0 #x9f #x46 #x4e #x15 #x44 #x63 #x92 #x91 #xb2 #x74 #x33 #xc5 #x4e)))

; tcId 65, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '(#x80 #x16 #x97 #x81 #xfc #x54 #xf9 #xc4 #x9e #x85 #x2e #x49 #xb7 #x24 #x61 #x74
    #xb7 #x01 #x7e #x02 #xd2 #xce #x71 #xbc #x7c #xe8 #x51 #xb8 #x21 #x51 #x68 #x8b
    #x34 #xce #x1f #x20 #x39 #x30 #xe0 #x0b #x7f #x6e #x8d #x56 #xb5 #x1b #x3d #x33
    #xd6 #x88 #xfe #x24 #xdc #x17 #xa9 #x35 #x33 #x2e #xd3 #x23 #x72 #xca #xd5 #x75) '(#x26 #xc1 #x00 #xdb #x69 #x7f #x01 #xab #x99 #x8b #xe4 #x3a #xfb #xc2 #x94 #xcd
    #xd0 #x55 #x4e #x43 #xad #x75 #xa6 #xce #x5d #xe4 #xc5 #xfa #x42 #x77 #x60 #xdc))
  '() 42)
  '(#x89 #x6f #xc6 #x6a #xa2 #xa5 #xf1 #x6a #x89 #x2d #x91 #x62 #x2b #xbf #xc0 #xc0
    #x44 #xa2 #x6b #x11 #x26 #x30 #x06 #xc3 #x74 #x56 #xf0 #x34 #x93 #x3f #x3c #x54
    #xdd #x9c #xca #x4d #x53 #xac #xa7 #xaf #xc9 #x24)))

; tcId 66, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '(#xe3 #x65 #xc6 #x8a #x08 #xcc #x9a #x36 #xd6 #x04 #x4c #x5e #x10 #x8d #x78 #x4e
    #x80 #x1d #xa1 #x0f #x66 #xae #x26 #x6f #xec #x61 #x4d #x63 #xc6 #x8c #xaf #x22
    #x2b #xa7 #x5a #xc7 #x69 #x9b #xef #xa2 #xe9 #xf3 #x03 #x03 #x8d #x0e #x2d #x07
    #xfe #x38 #x18 #xff #xf8 #x64 #x06 #x8d #x2b #x71 #x4f #x17 #x58 #xa5 #xf1 #x1d) '(#x5e #x4c #x5e #x30 #x0c #xd1 #x33 #x7f #x3b #x83 #x3c #xe4 #xd3 #xa0 #xbc #x13
    #xb5 #xa4 #x57 #x57 #x7e #x15 #x7a #x94 #x71 #x5b #x04 #x18 #x33 #x88 #x2f #xc2))
  '(#x49 #x6e #xb6 #x08 #x8e #xbc #xfd #x20 #xd1 #x61 #x1b #xd1 #x8a #xe3 #x6e #xa8
    #xb6 #xa6 #x25 #x9e) 42)
  '(#x88 #x93 #xb4 #xaf #xc4 #x42 #x8e #xc4 #x53 #x86 #x41 #x12 #xf5 #x91 #x4a #x1e
    #xf8 #xc7 #x14 #xd4 #x8b #x8d #xa2 #x8d #x45 #x7a #x5b #xff #x00 #x5d #x18 #x8d
    #xc9 #x20 #xcf #x9a #x7e #xbc #x83 #x8f #x0d #xd9)))

; tcId 68, invalid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '(#xc1 #xad #x98 #xd3 #xe9 #x8f #xc9 #x7d #x90 #x6d #x73 #x8b #x21 #x5f #xfc #x82
    #xc3 #xc9 #x21 #xb8 #x7d #x7b #xf0 #xaf #x20 #x0b #x9e #xb9 #x7f #xf2 #x9f #x58
    #x31 #xf4 #xf8 #x35 #x55 #x89 #xb4 #xa1 #xc8 #x28 #x5a #x99 #x80 #xe7 #x43 #xc3) '(#x1a #xf5 #xba #xd5 #x97 #x3f #x44 #x91 #x2d #x10 #xa5 #x73 #xd3 #xf4 #x9e #x68
    #x2f #x85 #x04 #x53 #x12 #x1e #x71 #xd4 #xd6 #x3b #xdc #x99 #x09 #x51 #xfc #xff))
  '(#x68 #xbc #x90 #x50 #x09 #xad #xcb #xbe) 12241)
  :invalid))

; tcId 69, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '() '(#xd2 #xee #x68 #x59 #xf3 #xe5 #x2e #x45 #x6f #x4b #x0e #x19 #x25 #x2f #x3b #xa4
    #x53 #x10 #x2f #xb4 #xde #x68 #x5b #x98 #x23 #xa6 #x52 #xac #xb2 #xf8 #x70 #x39))
  '(#x08 #x6e #x8d #xc0 #xaa #x05 #x53 #x89 #x26 #xdc #x74 #xe8 #x98 #x57 #x23 #x2a
    #xa7 #xd1 #xfd #xc3 #xf6 #xca #x29 #xdd #xda #xba #x48 #xdd #x68 #x2b #xcf #x1c
    #xfe #x08 #x70 #x0e #x2a #x5a #x71 #x02 #xd0 #x1e #x57 #xa9 #x3b #xca #x26 #x68
    #xde #xe9 #x53 #x39 #xd5 #xdb #x6b #x6a #x2e #x7e #x5f #xa6 #x66 #x67 #xb8 #xd5
    #xb8) 80)
  '(#x42 #x46 #x8d #xe6 #x83 #x0a #xe8 #x81 #x40 #x15 #xe9 #x0c #x10 #xc7 #x94 #x3f
    #x88 #x67 #x32 #xfa #x4c #x24 #x6e #x3b #x65 #x12 #x45 #x33 #xb7 #xed #xc5 #xcc
    #xa6 #xc2 #xc5 #xae #x69 #xe6 #x3e #x3b #x5b #x35 #xd1 #x8b #x06 #x30 #xdb #x0e
    #xc2 #x9e #x1a #x3f #x4e #xe4 #x19 #xc9 #x24 #xfc #x4d #xe7 #x7d #x16 #xbc #x71
    #x0b #x15 #x33 #x42 #x25 #x4e #x17 #xe5 #x06 #x04 #x54 #x5e #x8e #x59 #xb3 #x93)))
