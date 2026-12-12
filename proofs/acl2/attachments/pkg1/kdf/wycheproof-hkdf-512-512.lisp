; C2SP/wycheproof c0cfeee0654850a5f407628a00381e6e685227cd
; testvectors_v1/hkdf_sha512_test.json, tcId 70--83.
(in-package "ACL2")
(include-book "hkdf")

; tcId 70, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '(#x10 #x0d #x03 #x24 #x66 #x4c #x4c #x02 #x44 #x3f #xc9 #x7e #x51 #x86 #xe3 #x8a
    #x25 #x61 #x33 #xe8 #x25 #x39 #x8d #x38 #x7f #xd6 #x13 #x8a #xcc #x8b #x47 #x83
    #x3f #x66 #x0f #x52 #xc9 #x60 #xb7 #x4b #xfe #xb3 #x0c #x38 #xfb #xa4 #xb6 #xe4
    #x26 #xc1 #x7d #xbe #xf9 #xd4 #x5e #x58 #x2e #xf2 #x85 #x7a #xfb #xa2 #x29 #xae) '(#x9f #xb3 #x5c #x09 #xd3 #xef #xeb #xdf #xe5 #x22 #xd4 #x87 #x5d #x9a #xda #xc7
    #x4e #xe7 #xeb #x7b #x84 #x54 #x32 #xf1 #xcb #x28 #xa9 #xc9 #xa4 #x8f #xfe #x63
    #xbf #xea #x2f #xab #x94 #x10 #x6d #x96 #xef #xf3 #x96 #x29 #xcf #x57 #xef #x5e
    #x7c #x3e #x94 #xfb #x95 #xff #x80 #x57 #xf0 #x89 #x4c #x1f #x35 #x28 #x06 #xcd))
  '(#xe7 #xbd #x97 #xcd #xac #x7d #x9e #x6b) 64)
  '(#xa5 #x0e #x68 #x39 #x37 #x5e #x2a #x7e #xab #xc5 #xa3 #x61 #x0a #x12 #x22 #x5b
    #x4e #x1d #x6a #x1c #xc0 #xb4 #xf6 #x00 #xa5 #x28 #xcd #x26 #xef #x5f #xee #x12
    #x33 #x6e #x39 #xc5 #x7a #x00 #x16 #x20 #xc8 #xe4 #xcb #x94 #x14 #x31 #x6b #x11
    #xf1 #x18 #x61 #xc3 #x14 #xc3 #xac #xef #x48 #x25 #x18 #x67 #xa2 #x32 #x7c #x9d)))

; tcId 71, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '(#x4c #x35 #x82 #xc8 #x67 #xfa #xb8 #x4c #xa0 #x75 #xda #x5a #xef #x6b #x78 #xb8
    #xdb #x98 #x2e #xe4 #xfe #x33 #xfb #x45 #x00 #x29 #x46 #x59 #xaa #xd6 #x3d #xd7
    #x67 #x7f #x2f #x25 #x6b #xf7 #x19 #xc6 #x79 #x6e #xa8 #xfd #xf1 #x2c #x46 #x86
    #x30 #x64 #x87 #x5a #x52 #x9a #xee #xf9 #x31 #x8f #x34 #x43 #x35 #x61 #x0f #x82) '(#xc1 #x32 #xac #x86 #x1d #x00 #xe8 #xaa #x82 #x47 #x0b #xaf #x3b #xe3 #x85 #x1c
    #x9f #x77 #xf9 #x6b #x19 #xcc #x2c #x3e #xb5 #x55 #x8c #x20 #x91 #x5a #xd1 #x6c
    #xb4 #x5c #x50 #xdb #x9b #x23 #x0c #x52 #x79 #xbf #x7b #x38 #xfb #xf5 #x0c #xe6
    #x8b #x60 #xd7 #xb2 #x30 #x53 #x0f #x3a #x5f #x40 #x16 #x88 #x3f #x21 #x71 #x68))
  '(#x75 #x73 #xb9 #x5f #x1d #x8e #xe5 #xd0) 120)
  '(#xd9 #x36 #x63 #x82 #x59 #x63 #xa4 #xa2 #x32 #x8a #x6e #x56 #xee #x7d #x10 #x8d
    #xe9 #x5b #x7c #x98 #x1c #x3e #x62 #xdc #x8d #xf4 #x01 #x05 #xe4 #x99 #x51 #x37
    #xca #x8c #xfa #x91 #xcb #xff #xb4 #x47 #xff #xd8 #x0b #x0b #x90 #x15 #x78 #xaa
    #xab #xc6 #xc5 #x6b #x3a #xa6 #x67 #x34 #xfb #xe9 #x8b #x95 #xc1 #x12 #x59 #x90
    #xe1 #x45 #x33 #xe1 #x3d #x04 #x9f #x02 #x58 #x80 #xfb #x28 #x34 #xc8 #xe5 #xe2
    #xbb #xc8 #x71 #x9d #xeb #x3b #x20 #x74 #x29 #x39 #x7c #x19 #xbe #xb0 #x16 #x0f
    #x46 #x44 #x1f #x95 #xf8 #xb1 #x1a #xb2 #xea #xd3 #x2c #x64 #xc1 #x2d #x9f #x46
    #xd6 #xaa #xa5 #x8f #x9e #x68 #x57 #x71)))

; tcId 72, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '(#xd2 #x2c #x06 #x4b #x2b #x3a #x63 #xab #xe1 #xb4 #x34 #x8f #xa3 #x8b #x9f #x5a
    #xd4 #x41 #x67 #xa2 #x58 #x8a #x2b #x1a #xf8 #xfa #x86 #x2f #x95 #xa1 #x1d #xa7
    #xa5 #x84 #x7a #x0d #xb6 #x8d #x80 #x81 #x57 #x34 #xf8 #x26 #x0e #xd2 #x9a #x92
    #x26 #xc6 #x78 #xd0 #xa6 #x0f #x7a #xa3 #xcc #x39 #xa0 #xf9 #xe9 #xa0 #x25 #x13) '(#x90 #x89 #x59 #xc6 #xb5 #x18 #xc7 #xcc #x6f #xdf #x24 #xee #x7d #x1c #x05 #x32
    #x7a #x1f #xda #xcd #x08 #xb1 #xd6 #x6c #xf7 #xad #x55 #x4c #xde #xb7 #x24 #xe0
    #x44 #x5a #x37 #x41 #xca #x47 #xd5 #x8f #x5e #x67 #xa7 #x51 #x4f #x48 #x34 #x10
    #x7d #x71 #x0b #xbd #xb6 #xa8 #xc1 #xe2 #xd3 #x73 #x49 #xff #xda #xd7 #xdd #x2a))
  '(#xce #xfa #x42 #x1c #x2b #xac #x05 #x69) 256)
  '(#x62 #x18 #x51 #xc7 #x38 #x76 #xe9 #x2e #x25 #x71 #x13 #xbc #xb8 #xe8 #xdd #xc8
    #x10 #xf6 #x98 #x59 #x10 #x30 #x4c #x5b #x48 #x1e #xbd #x50 #xd6 #x00 #xa0 #x3c
    #x1f #x1a #x77 #x20 #xd7 #x25 #x6a #xab #xcd #x74 #x66 #x15 #x59 #xc6 #x29 #x57
    #x1a #x48 #xcf #x76 #x47 #xac #xf5 #x0e #x80 #x0d #x80 #x69 #x81 #x4a #x00 #xab
    #x01 #xc3 #x47 #x25 #xbf #xfa #x51 #x53 #x77 #xb9 #xbf #x26 #xcc #x30 #x74 #x12
    #x8e #x2d #xc0 #xba #xa1 #xd7 #x65 #x45 #x9b #x92 #xce #x58 #x51 #xbf #xf2 #x17
    #x89 #x5c #x9f #xa3 #x9b #x70 #x87 #x43 #xb0 #xe6 #xbe #x5a #x80 #xaf #x85 #xee
    #xa1 #x9f #x78 #x61 #xdc #x46 #xe7 #x7c #x1d #xad #x0e #xc8 #x9c #xb7 #xc6 #x6b
    #x42 #xb7 #xb6 #xea #xf7 #xcc #x02 #xd9 #x71 #x1e #x70 #x28 #x4d #xab #xbf #x90
    #x86 #x36 #xca #x4c #xee #x11 #x48 #xd0 #x94 #x51 #x9e #xa8 #x83 #x0e #x0c #x7a
    #x4b #xf5 #x5b #xb5 #x75 #x6a #x55 #x6b #xea #x23 #x9f #x20 #x0d #x4f #xaa #x5c
    #x29 #x91 #xe8 #xe9 #x30 #x6c #x65 #xb3 #x81 #x1c #xee #xb8 #x81 #x47 #x4b #xc8
    #x4f #xec #x0a #x9f #xff #xa8 #xda #x77 #x33 #xa5 #x1d #xda #x2e #x95 #xc0 #x4a
    #x3d #x88 #xeb #xc5 #xc4 #x29 #xb2 #xc7 #x00 #xe5 #xa1 #xba #xd5 #x73 #x9f #x89
    #x7c #x67 #x1d #x45 #xe0 #x26 #x59 #x5e #x13 #xc3 #xf7 #x1a #xbb #xe3 #x7e #x79
    #xbe #xfc #xbe #x1e #xa1 #x8c #xfe #x3b #x2e #x33 #xc3 #x87 #xa8 #x48 #x96 #x59)))

; tcId 73, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '() '(#xdd #xba #x77 #xf2 #x27 #xf2 #x37 #xc7 #x91 #xc0 #x7e #xe7 #xe1 #xce #x9d #x93
    #x3e #xca #xd3 #x61 #x42 #x12 #xcc #x98 #xd4 #xf1 #x2a #xfc #x90 #xa3 #xb2 #x1f
    #x4c #x7c #x3b #x4c #x54 #xf4 #x4a #xd7 #xd1 #xe8 #xce #x45 #xcd #x36 #xaa #xd5
    #xcb #x0b #xbf #x84 #xe9 #x0c #xb0 #x54 #xa1 #xe7 #xdc #x55 #x86 #x90 #xc5 #xfa))
  '(#x6b #x47 #x80 #x27 #x23 #x13 #x79 #xb6 #xbb #xed #x6c #x61 #x73 #x2a #xad #x56
    #x36 #xb5 #xaa #xb2) 32)
  '(#x1a #x4d #x9b #xb4 #xae #xbb #x50 #x78 #x0a #x57 #xfe #x8e #x92 #x2d #xfb #xf5
    #xba #x60 #x18 #x23 #x6b #x21 #x96 #xa0 #xf9 #x6d #x70 #x4b #x06 #x3f #x73 #x9e)))

; tcId 74, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '(#x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00
    #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00
    #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00
    #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00) '(#xdd #xba #x77 #xf2 #x27 #xf2 #x37 #xc7 #x91 #xc0 #x7e #xe7 #xe1 #xce #x9d #x93
    #x3e #xca #xd3 #x61 #x42 #x12 #xcc #x98 #xd4 #xf1 #x2a #xfc #x90 #xa3 #xb2 #x1f
    #x4c #x7c #x3b #x4c #x54 #xf4 #x4a #xd7 #xd1 #xe8 #xce #x45 #xcd #x36 #xaa #xd5
    #xcb #x0b #xbf #x84 #xe9 #x0c #xb0 #x54 #xa1 #xe7 #xdc #x55 #x86 #x90 #xc5 #xfa))
  '(#x6b #x47 #x80 #x27 #x23 #x13 #x79 #xb6 #xbb #xed #x6c #x61 #x73 #x2a #xad #x56
    #x36 #xb5 #xaa #xb2) 32)
  '(#x1a #x4d #x9b #xb4 #xae #xbb #x50 #x78 #x0a #x57 #xfe #x8e #x92 #x2d #xfb #xf5
    #xba #x60 #x18 #x23 #x6b #x21 #x96 #xa0 #xf9 #x6d #x70 #x4b #x06 #x3f #x73 #x9e)))

; tcId 75, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '(#xbd #x37 #xd3 #x5e #x91 #x5d #x6a #x34 #x31 #xe8 #xab #x0f #xe1 #xf1 #xa3 #xd1
    #x29 #xd9 #xb6 #xdf #xcd #xcb #x62 #x7a #xe7 #xeb #x6d #x15 #x06 #x81 #x45 #xcf
    #xf0 #x5f #xa3 #x7e #x6b #xca #x07 #x21 #xe9 #xae #x69 #x62 #x81 #x75 #x9f #x6f
    #x1f #x67 #x84 #xdb #x7c #x8d #x30 #xc4 #xb7 #x53 #x42 #xec #x6d #x6a #x1c #xc2
    #xaf) '(#xdd #xba #x77 #xf2 #x27 #xf2 #x37 #xc7 #x91 #xc0 #x7e #xe7 #xe1 #xce #x9d #x93
    #x3e #xca #xd3 #x61 #x42 #x12 #xcc #x98 #xd4 #xf1 #x2a #xfc #x90 #xa3 #xb2 #x1f
    #x4c #x7c #x3b #x4c #x54 #xf4 #x4a #xd7 #xd1 #xe8 #xce #x45 #xcd #x36 #xaa #xd5
    #xcb #x0b #xbf #x84 #xe9 #x0c #xb0 #x54 #xa1 #xe7 #xdc #x55 #x86 #x90 #xc5 #xfa))
  '(#x6b #x47 #x80 #x27 #x23 #x13 #x79 #xb6 #xbb #xed #x6c #x61 #x73 #x2a #xad #x56
    #x36 #xb5 #xaa #xb2) 32)
  '(#x54 #xb3 #xb9 #xa5 #xd7 #xf1 #x71 #x31 #x94 #xb8 #xe0 #x62 #x1d #x8d #x33 #xc6
    #xf2 #x03 #x4b #x50 #x05 #xd4 #x7b #xbc #x90 #xe5 #x88 #x3d #x6a #xf9 #xbc #x42)))

; tcId 76, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '(#x3b #x9a #x27 #x80 #x1b #xe4 #xb5 #xd7 #xae #x71 #x50 #x0e #x2d #x0c #xc8 #x87
    #xbd #x12 #x91 #x12 #x98 #x59 #xf1 #x02 #x78 #xde #x57 #x58 #x43 #xd9 #x14 #xdb
    #xf1 #x1a #x98 #x5f #xd4 #xfd #x3e #xd0 #x39 #x11 #x7b #x53 #xfc #xe0 #x67 #x49
    #x55 #xe9 #x69 #x9c #x22 #xee #x3d #x3c #x7d #xb0 #x5d #x42 #x92 #x01 #xf3 #x52) '(#xdd #xba #x77 #xf2 #x27 #xf2 #x37 #xc7 #x91 #xc0 #x7e #xe7 #xe1 #xce #x9d #x93
    #x3e #xca #xd3 #x61 #x42 #x12 #xcc #x98 #xd4 #xf1 #x2a #xfc #x90 #xa3 #xb2 #x1f
    #x4c #x7c #x3b #x4c #x54 #xf4 #x4a #xd7 #xd1 #xe8 #xce #x45 #xcd #x36 #xaa #xd5
    #xcb #x0b #xbf #x84 #xe9 #x0c #xb0 #x54 #xa1 #xe7 #xdc #x55 #x86 #x90 #xc5 #xfa))
  '(#x6b #x47 #x80 #x27 #x23 #x13 #x79 #xb6 #xbb #xed #x6c #x61 #x73 #x2a #xad #x56
    #x36 #xb5 #xaa #xb2) 32)
  '(#xc3 #x32 #x19 #x80 #x7c #x46 #xe5 #x18 #x22 #x5d #x0b #x37 #xc0 #x2e #xab #x90
    #x32 #xf7 #x01 #xf7 #x91 #x16 #xee #x1d #x7a #x4f #x54 #x72 #xb5 #x7c #x61 #x0c)))

; tcId 77, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '(#x12 #x64 #x27 #x19 #x34 #xb6 #xa4 #x46) '(#xdd #xba #x77 #xf2 #x27 #xf2 #x37 #xc7 #x91 #xc0 #x7e #xe7 #xe1 #xce #x9d #x93
    #x3e #xca #xd3 #x61 #x42 #x12 #xcc #x98 #xd4 #xf1 #x2a #xfc #x90 #xa3 #xb2 #x1f
    #x4c #x7c #x3b #x4c #x54 #xf4 #x4a #xd7 #xd1 #xe8 #xce #x45 #xcd #x36 #xaa #xd5
    #xcb #x0b #xbf #x84 #xe9 #x0c #xb0 #x54 #xa1 #xe7 #xdc #x55 #x86 #x90 #xc5 #xfa))
  '(#x6b #x47 #x80 #x27 #x23 #x13 #x79 #xb6 #xbb #xed #x6c #x61 #x73 #x2a #xad #x56
    #x36 #xb5 #xaa #xb2) 32)
  '(#xa2 #xd9 #xe9 #xa4 #x24 #x8a #x1f #x7f #x42 #xba #x1f #x58 #x11 #x90 #x12 #xd9
    #xbf #xac #x26 #x93 #xd8 #xa7 #xa7 #x57 #x0b #xee #x13 #x22 #x1e #xde #x1f #x98)))

; tcId 78, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '(#x12 #x64 #x27 #x19 #x34 #xb6 #xa4 #x46 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00) '(#xdd #xba #x77 #xf2 #x27 #xf2 #x37 #xc7 #x91 #xc0 #x7e #xe7 #xe1 #xce #x9d #x93
    #x3e #xca #xd3 #x61 #x42 #x12 #xcc #x98 #xd4 #xf1 #x2a #xfc #x90 #xa3 #xb2 #x1f
    #x4c #x7c #x3b #x4c #x54 #xf4 #x4a #xd7 #xd1 #xe8 #xce #x45 #xcd #x36 #xaa #xd5
    #xcb #x0b #xbf #x84 #xe9 #x0c #xb0 #x54 #xa1 #xe7 #xdc #x55 #x86 #x90 #xc5 #xfa))
  '(#x6b #x47 #x80 #x27 #x23 #x13 #x79 #xb6 #xbb #xed #x6c #x61 #x73 #x2a #xad #x56
    #x36 #xb5 #xaa #xb2) 32)
  '(#xa2 #xd9 #xe9 #xa4 #x24 #x8a #x1f #x7f #x42 #xba #x1f #x58 #x11 #x90 #x12 #xd9
    #xbf #xac #x26 #x93 #xd8 #xa7 #xa7 #x57 #x0b #xee #x13 #x22 #x1e #xde #x1f #x98)))

; tcId 79, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '(#x12 #x64 #x27 #x19 #x34 #xb6 #xa4 #x46 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00
    #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00) '(#xdd #xba #x77 #xf2 #x27 #xf2 #x37 #xc7 #x91 #xc0 #x7e #xe7 #xe1 #xce #x9d #x93
    #x3e #xca #xd3 #x61 #x42 #x12 #xcc #x98 #xd4 #xf1 #x2a #xfc #x90 #xa3 #xb2 #x1f
    #x4c #x7c #x3b #x4c #x54 #xf4 #x4a #xd7 #xd1 #xe8 #xce #x45 #xcd #x36 #xaa #xd5
    #xcb #x0b #xbf #x84 #xe9 #x0c #xb0 #x54 #xa1 #xe7 #xdc #x55 #x86 #x90 #xc5 #xfa))
  '(#x6b #x47 #x80 #x27 #x23 #x13 #x79 #xb6 #xbb #xed #x6c #x61 #x73 #x2a #xad #x56
    #x36 #xb5 #xaa #xb2) 32)
  '(#xa2 #xd9 #xe9 #xa4 #x24 #x8a #x1f #x7f #x42 #xba #x1f #x58 #x11 #x90 #x12 #xd9
    #xbf #xac #x26 #x93 #xd8 #xa7 #xa7 #x57 #x0b #xee #x13 #x22 #x1e #xde #x1f #x98)))

; tcId 80, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '(#x12 #x64 #x27 #x19 #x34 #xb6 #xa4 #x46 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00
    #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00) '(#xdd #xba #x77 #xf2 #x27 #xf2 #x37 #xc7 #x91 #xc0 #x7e #xe7 #xe1 #xce #x9d #x93
    #x3e #xca #xd3 #x61 #x42 #x12 #xcc #x98 #xd4 #xf1 #x2a #xfc #x90 #xa3 #xb2 #x1f
    #x4c #x7c #x3b #x4c #x54 #xf4 #x4a #xd7 #xd1 #xe8 #xce #x45 #xcd #x36 #xaa #xd5
    #xcb #x0b #xbf #x84 #xe9 #x0c #xb0 #x54 #xa1 #xe7 #xdc #x55 #x86 #x90 #xc5 #xfa))
  '(#x6b #x47 #x80 #x27 #x23 #x13 #x79 #xb6 #xbb #xed #x6c #x61 #x73 #x2a #xad #x56
    #x36 #xb5 #xaa #xb2) 32)
  '(#xa2 #xd9 #xe9 #xa4 #x24 #x8a #x1f #x7f #x42 #xba #x1f #x58 #x11 #x90 #x12 #xd9
    #xbf #xac #x26 #x93 #xd8 #xa7 #xa7 #x57 #x0b #xee #x13 #x22 #x1e #xde #x1f #x98)))

; tcId 81, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '(#x12 #x64 #x27 #x19 #x34 #xb6 #xa4 #x46 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00
    #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00
    #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00) '(#xdd #xba #x77 #xf2 #x27 #xf2 #x37 #xc7 #x91 #xc0 #x7e #xe7 #xe1 #xce #x9d #x93
    #x3e #xca #xd3 #x61 #x42 #x12 #xcc #x98 #xd4 #xf1 #x2a #xfc #x90 #xa3 #xb2 #x1f
    #x4c #x7c #x3b #x4c #x54 #xf4 #x4a #xd7 #xd1 #xe8 #xce #x45 #xcd #x36 #xaa #xd5
    #xcb #x0b #xbf #x84 #xe9 #x0c #xb0 #x54 #xa1 #xe7 #xdc #x55 #x86 #x90 #xc5 #xfa))
  '(#x6b #x47 #x80 #x27 #x23 #x13 #x79 #xb6 #xbb #xed #x6c #x61 #x73 #x2a #xad #x56
    #x36 #xb5 #xaa #xb2) 32)
  '(#xa2 #xd9 #xe9 #xa4 #x24 #x8a #x1f #x7f #x42 #xba #x1f #x58 #x11 #x90 #x12 #xd9
    #xbf #xac #x26 #x93 #xd8 #xa7 #xa7 #x57 #x0b #xee #x13 #x22 #x1e #xde #x1f #x98)))

; tcId 82, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '(#x12 #x64 #x27 #x19 #x34 #xb6 #xa4 #x46 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00
    #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00
    #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00) '(#xdd #xba #x77 #xf2 #x27 #xf2 #x37 #xc7 #x91 #xc0 #x7e #xe7 #xe1 #xce #x9d #x93
    #x3e #xca #xd3 #x61 #x42 #x12 #xcc #x98 #xd4 #xf1 #x2a #xfc #x90 #xa3 #xb2 #x1f
    #x4c #x7c #x3b #x4c #x54 #xf4 #x4a #xd7 #xd1 #xe8 #xce #x45 #xcd #x36 #xaa #xd5
    #xcb #x0b #xbf #x84 #xe9 #x0c #xb0 #x54 #xa1 #xe7 #xdc #x55 #x86 #x90 #xc5 #xfa))
  '(#x6b #x47 #x80 #x27 #x23 #x13 #x79 #xb6 #xbb #xed #x6c #x61 #x73 #x2a #xad #x56
    #x36 #xb5 #xaa #xb2) 32)
  '(#xa2 #xd9 #xe9 #xa4 #x24 #x8a #x1f #x7f #x42 #xba #x1f #x58 #x11 #x90 #x12 #xd9
    #xbf #xac #x26 #x93 #xd8 #xa7 #xa7 #x57 #x0b #xee #x13 #x22 #x1e #xde #x1f #x98)))

; tcId 83, valid.
(assert-event (equal (r2ps-hkdf-expand :sha512
  (r2ps-hkdf-extract :sha512 '(#x12 #x64 #x27 #x19 #x34 #xb6 #xa4 #x46 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00
    #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00
    #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00
    #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00) '(#xdd #xba #x77 #xf2 #x27 #xf2 #x37 #xc7 #x91 #xc0 #x7e #xe7 #xe1 #xce #x9d #x93
    #x3e #xca #xd3 #x61 #x42 #x12 #xcc #x98 #xd4 #xf1 #x2a #xfc #x90 #xa3 #xb2 #x1f
    #x4c #x7c #x3b #x4c #x54 #xf4 #x4a #xd7 #xd1 #xe8 #xce #x45 #xcd #x36 #xaa #xd5
    #xcb #x0b #xbf #x84 #xe9 #x0c #xb0 #x54 #xa1 #xe7 #xdc #x55 #x86 #x90 #xc5 #xfa))
  '(#x6b #x47 #x80 #x27 #x23 #x13 #x79 #xb6 #xbb #xed #x6c #x61 #x73 #x2a #xad #x56
    #x36 #xb5 #xaa #xb2) 32)
  '(#xa2 #xd9 #xe9 #xa4 #x24 #x8a #x1f #x7f #x42 #xba #x1f #x58 #x11 #x90 #x12 #xd9
    #xbf #xac #x26 #x93 #xd8 #xa7 #xa7 #x57 #x0b #xee #x13 #x22 #x1e #xde #x1f #x98)))
