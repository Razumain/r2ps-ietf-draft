; C2SP/wycheproof c0cfeee0654850a5f407628a00381e6e685227cd
; testvectors_v1/hkdf_sha384_test.json, tcId 70--83.
(in-package "ACL2")
(include-book "hkdf")

; tcId 70, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '(#x32 #x99 #x75 #xce #x0a #xba #xb1 #x83 #x67 #x41 #x71 #xfe #x82 #x09 #x8d #xb2
    #xb5 #xb5 #xe5 #x94 #x16 #x0e #x7f #x5e #x94 #xc9 #xc6 #x9f #xcf #x9a #x16 #xff
    #x71 #x93 #xa4 #x5f #x57 #x2f #xe7 #xa0 #x8e #xaf #x21 #x22 #x01 #x2a #xbe #x40) '(#x85 #xba #x55 #xd5 #xef #xee #x8d #x65 #xe6 #x61 #x97 #xa8 #x7b #xae #xa0 #x0f
    #x10 #xd5 #x89 #x67 #x0a #xa7 #x3e #x92 #x3c #xf7 #x1c #x84 #x24 #xbf #x21 #x49
    #xc8 #x83 #x66 #xe5 #xb4 #x96 #x75 #x86 #xc1 #x98 #xe8 #xe5 #x40 #xc8 #x59 #x40))
  '(#xff #x95 #x7f #xdd #x4c #x71 #x51 #x8f) 48)
  '(#xae #x4b #x40 #x0a #x00 #xbe #xdb #xba #xfc #xe3 #x3f #xc4 #xe5 #x6a #x57 #x14
    #x6e #xd8 #xc6 #x4a #xe9 #x72 #x3d #x35 #x57 #x99 #x23 #x2b #x15 #xd9 #xbe #x71
    #x72 #x85 #x46 #xd2 #x15 #xd8 #xb0 #xe7 #x37 #x8a #x17 #x40 #xa9 #xef #x9f #x3c)))

; tcId 71, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '(#x71 #x8c #x78 #xbe #x3e #x85 #x76 #x6b #xc4 #x54 #xf1 #x9b #xec #xd4 #x69 #xbc
    #x2e #xb1 #xd5 #x8e #x60 #x68 #x94 #x09 #x17 #x00 #x42 #x0d #x9f #x97 #xbc #xb0
    #x3d #xb0 #x2c #x43 #xe7 #x42 #x80 #x8f #xc2 #xe2 #xba #x88 #x18 #x5f #xdb #xa9) '(#x66 #xc3 #x3e #x63 #xe4 #x26 #x02 #x80 #xac #x52 #x89 #x8e #xff #x61 #xa5 #x15
    #x46 #x5c #xb0 #x05 #xa4 #xb8 #x0e #xc2 #xa6 #x2e #x3d #x43 #x0b #x9e #x9e #x93
    #x81 #xf6 #xe6 #xd9 #xfb #xb1 #xa2 #xa6 #x33 #xe8 #xb7 #x5d #xce #x8c #x29 #x29))
  '(#xad #x03 #xd3 #x2e #xf7 #xb7 #xaa #xf2) 88)
  '(#x73 #x99 #x1e #xcc #x3e #x83 #x34 #xb0 #xac #xe9 #xf9 #xcd #x82 #xd9 #x5b #xb1
    #x4d #xc9 #xe0 #x60 #xa7 #x64 #x01 #x5a #x73 #x5f #xd4 #x43 #x9e #x15 #xb9 #x05
    #xd6 #x06 #x7e #x79 #x7a #x3c #x37 #x61 #xf8 #x98 #x15 #x81 #x68 #xfb #xfc #x21
    #x93 #x95 #xfc #x90 #x18 #x29 #x68 #xac #x63 #x62 #xe8 #x05 #x10 #x0b #x07 #xa9
    #x68 #x30 #x8c #x26 #x1e #xf3 #xd3 #xcc #x10 #x45 #xa2 #x46 #xdc #xf0 #x79 #xd9
    #x03 #x07 #x4e #x24 #xb8 #x80 #x2e #x9c)))

; tcId 72, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '(#xfb #x2e #x11 #xaf #x97 #xa6 #x4c #xf6 #x20 #xd7 #x27 #xca #x79 #xd6 #x4a #xfb
    #xcd #xe3 #xd1 #x45 #x45 #x6c #x1b #x1f #x4f #x67 #xd7 #xef #x3e #xea #xb0 #x59
    #xf6 #x7c #x8e #xcf #x56 #xe1 #x08 #x2f #x1e #x21 #x22 #x82 #x6a #xe2 #x3d #x70) '(#x76 #xe9 #xc1 #xf5 #x41 #xdf #xa1 #x5f #xaf #x84 #x09 #xd2 #x91 #xe4 #x74 #x18
    #xa8 #x63 #x98 #x29 #xdd #xc7 #xd4 #xee #x50 #x0f #x88 #x5e #x8e #x14 #x04 #xc1
    #x52 #xfc #x28 #xce #xb5 #x9b #x7d #x0b #xff #x27 #x6b #x55 #x2d #xbd #xde #x36))
  '(#x80 #x33 #x7d #x09 #xf9 #xac #xd7 #x38) 192)
  '(#xb0 #x60 #xf9 #x35 #x1e #x47 #x8b #xf0 #x70 #x29 #xb8 #x17 #xa2 #xb6 #xab #x46
    #x02 #x63 #x8d #xd2 #x64 #xdc #xd1 #xc5 #x6a #x5b #x70 #x67 #xa3 #x45 #x79 #x2d
    #x11 #xd1 #x44 #x8f #x69 #xf3 #x79 #xc2 #xdd #x5d #x5d #xd3 #x3c #x6f #x2e #xb5
    #xa5 #x85 #xbd #x8c #xa7 #x8a #x92 #x74 #x12 #x1c #x60 #x4d #xa9 #x36 #xe1 #x6b
    #xa8 #x15 #xc3 #x1a #x62 #x05 #xd2 #x03 #x5d #x69 #x93 #x81 #xe9 #x28 #x33 #x7a
    #xfb #xe3 #xf7 #x83 #x39 #x90 #x4a #xb4 #x2d #x8e #xaa #x5f #x38 #x2d #x33 #xc0
    #x2e #x5a #xc9 #x24 #x30 #x7a #x76 #xbe #x29 #xb7 #x36 #xa3 #x7a #x5a #xa3 #x59
    #xce #x09 #xfa #x61 #xc1 #x3b #x40 #x95 #x58 #xe4 #x58 #x4c #x50 #x76 #x26 #x41
    #x80 #x31 #x80 #x8b #x49 #xd2 #x1d #x98 #x9d #x0c #x07 #x55 #xad #xba #xc6 #x25
    #x9b #x15 #x5b #x06 #xce #x3b #x8d #x9f #xfd #x0d #x7b #xab #xf1 #x61 #xa1 #x16
    #xd1 #xff #x4b #x5b #xcb #x93 #x44 #x54 #xe1 #x97 #xc2 #x75 #x74 #xe3 #x13 #x65
    #xb3 #x9c #xfc #xa6 #x00 #xf9 #x3a #xa8 #xc6 #x66 #x42 #xb3 #xf3 #xf2 #x61 #x45)))

; tcId 73, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '() '(#xb7 #x7c #x1b #x4a #x86 #x53 #x39 #xd7 #x8c #x8e #x3e #xd7 #x45 #x4a #xc6 #x82
    #x3b #x67 #x8d #x81 #x12 #x6c #xe6 #x13 #xc9 #xe8 #x2f #xfa #xb9 #xe3 #x8e #xa8
    #x83 #x28 #xd9 #xea #xb8 #xe8 #x8b #x40 #x9c #x1c #xed #xba #x7a #x74 #xe8 #xd7))
  '(#x6a #x52 #x53 #xcb #x80 #x2b #xf8 #x3c #x3b #x39 #x41 #xaa #xbc #x08 #xd5 #x24
    #xbe #xed #xf0 #x03) 32)
  '(#xe3 #x76 #x97 #x37 #x55 #xee #x66 #xc6 #x10 #x61 #x3b #x23 #x6f #x3e #x1f #x99
    #x9e #xd7 #x24 #xd5 #x65 #x1c #x79 #xfd #xbd #x03 #x89 #x18 #x0b #xe3 #x9c #xda)))

; tcId 74, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '(#x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00
    #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00
    #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00) '(#xb7 #x7c #x1b #x4a #x86 #x53 #x39 #xd7 #x8c #x8e #x3e #xd7 #x45 #x4a #xc6 #x82
    #x3b #x67 #x8d #x81 #x12 #x6c #xe6 #x13 #xc9 #xe8 #x2f #xfa #xb9 #xe3 #x8e #xa8
    #x83 #x28 #xd9 #xea #xb8 #xe8 #x8b #x40 #x9c #x1c #xed #xba #x7a #x74 #xe8 #xd7))
  '(#x6a #x52 #x53 #xcb #x80 #x2b #xf8 #x3c #x3b #x39 #x41 #xaa #xbc #x08 #xd5 #x24
    #xbe #xed #xf0 #x03) 32)
  '(#xe3 #x76 #x97 #x37 #x55 #xee #x66 #xc6 #x10 #x61 #x3b #x23 #x6f #x3e #x1f #x99
    #x9e #xd7 #x24 #xd5 #x65 #x1c #x79 #xfd #xbd #x03 #x89 #x18 #x0b #xe3 #x9c #xda)))

; tcId 75, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '(#x1c #xe4 #x59 #xb8 #x8e #xd2 #x52 #x9c #x24 #xad #xe0 #x33 #x44 #x76 #xe8 #x9f
    #x86 #x9d #xe0 #x8e #x78 #x14 #x60 #x40 #x27 #xa9 #xaa #x1c #xbb #xed #x99 #xb5
    #x69 #x18 #x98 #xea #x46 #xc8 #xca #x8f #x51 #xab #x97 #x0d #x6b #xff #xb6 #x98
    #x3a #x81 #x58 #xb0 #xb8 #x2b #xdb #xcb #x98 #xe3 #x01 #x4e #x41 #xd6 #xe6 #x25
    #xc7) '(#xb7 #x7c #x1b #x4a #x86 #x53 #x39 #xd7 #x8c #x8e #x3e #xd7 #x45 #x4a #xc6 #x82
    #x3b #x67 #x8d #x81 #x12 #x6c #xe6 #x13 #xc9 #xe8 #x2f #xfa #xb9 #xe3 #x8e #xa8
    #x83 #x28 #xd9 #xea #xb8 #xe8 #x8b #x40 #x9c #x1c #xed #xba #x7a #x74 #xe8 #xd7))
  '(#x6a #x52 #x53 #xcb #x80 #x2b #xf8 #x3c #x3b #x39 #x41 #xaa #xbc #x08 #xd5 #x24
    #xbe #xed #xf0 #x03) 32)
  '(#x7d #x3f #x1a #x70 #xa9 #x19 #x0c #xd6 #x46 #x13 #xf5 #xeb #x9d #x18 #xb6 #xf0
    #x50 #xb4 #x11 #x3c #xba #x21 #xa9 #x9b #x68 #xc0 #xaf #x39 #x5d #xd7 #x60 #x1e)))

; tcId 76, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '(#x8d #x3d #x37 #xbe #xcc #xa0 #xee #x5e #x80 #x8b #x3c #x98 #x35 #x88 #x8d #x39
    #xc2 #xae #x96 #xed #xe1 #xdc #xeb #x4b #xf6 #xfe #x7f #x0d #x18 #xb9 #xa3 #xa8
    #x23 #x02 #x31 #xce #x28 #xe4 #x93 #xb8 #x65 #x93 #xe3 #x1d #xdd #x58 #x05 #x23) '(#xb7 #x7c #x1b #x4a #x86 #x53 #x39 #xd7 #x8c #x8e #x3e #xd7 #x45 #x4a #xc6 #x82
    #x3b #x67 #x8d #x81 #x12 #x6c #xe6 #x13 #xc9 #xe8 #x2f #xfa #xb9 #xe3 #x8e #xa8
    #x83 #x28 #xd9 #xea #xb8 #xe8 #x8b #x40 #x9c #x1c #xed #xba #x7a #x74 #xe8 #xd7))
  '(#x6a #x52 #x53 #xcb #x80 #x2b #xf8 #x3c #x3b #x39 #x41 #xaa #xbc #x08 #xd5 #x24
    #xbe #xed #xf0 #x03) 32)
  '(#x6a #xf9 #x66 #xe3 #x50 #x62 #xd2 #x4d #x11 #xfe #x89 #xab #x36 #xf2 #xfd #x6c
    #x22 #x6f #x7a #x66 #x5b #xce #xa8 #x3d #xdb #x59 #xc2 #x1f #xf3 #x48 #xf2 #x39)))

; tcId 77, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '(#xc3 #x8f #x0e #x60 #x71 #x1b #xb9 #xd9) '(#xb7 #x7c #x1b #x4a #x86 #x53 #x39 #xd7 #x8c #x8e #x3e #xd7 #x45 #x4a #xc6 #x82
    #x3b #x67 #x8d #x81 #x12 #x6c #xe6 #x13 #xc9 #xe8 #x2f #xfa #xb9 #xe3 #x8e #xa8
    #x83 #x28 #xd9 #xea #xb8 #xe8 #x8b #x40 #x9c #x1c #xed #xba #x7a #x74 #xe8 #xd7))
  '(#x6a #x52 #x53 #xcb #x80 #x2b #xf8 #x3c #x3b #x39 #x41 #xaa #xbc #x08 #xd5 #x24
    #xbe #xed #xf0 #x03) 32)
  '(#x0e #xfa #xb5 #x11 #x4d #x09 #xd9 #xbd #x8d #x80 #x1c #xfa #x59 #x3e #xe7 #x71
    #xa4 #xd0 #xa3 #x63 #x7c #x67 #x6d #xa2 #xef #x9f #x65 #x61 #x27 #x51 #x99 #x50)))

; tcId 78, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '(#xc3 #x8f #x0e #x60 #x71 #x1b #xb9 #xd9 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00) '(#xb7 #x7c #x1b #x4a #x86 #x53 #x39 #xd7 #x8c #x8e #x3e #xd7 #x45 #x4a #xc6 #x82
    #x3b #x67 #x8d #x81 #x12 #x6c #xe6 #x13 #xc9 #xe8 #x2f #xfa #xb9 #xe3 #x8e #xa8
    #x83 #x28 #xd9 #xea #xb8 #xe8 #x8b #x40 #x9c #x1c #xed #xba #x7a #x74 #xe8 #xd7))
  '(#x6a #x52 #x53 #xcb #x80 #x2b #xf8 #x3c #x3b #x39 #x41 #xaa #xbc #x08 #xd5 #x24
    #xbe #xed #xf0 #x03) 32)
  '(#x0e #xfa #xb5 #x11 #x4d #x09 #xd9 #xbd #x8d #x80 #x1c #xfa #x59 #x3e #xe7 #x71
    #xa4 #xd0 #xa3 #x63 #x7c #x67 #x6d #xa2 #xef #x9f #x65 #x61 #x27 #x51 #x99 #x50)))

; tcId 79, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '(#xc3 #x8f #x0e #x60 #x71 #x1b #xb9 #xd9 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00
    #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00) '(#xb7 #x7c #x1b #x4a #x86 #x53 #x39 #xd7 #x8c #x8e #x3e #xd7 #x45 #x4a #xc6 #x82
    #x3b #x67 #x8d #x81 #x12 #x6c #xe6 #x13 #xc9 #xe8 #x2f #xfa #xb9 #xe3 #x8e #xa8
    #x83 #x28 #xd9 #xea #xb8 #xe8 #x8b #x40 #x9c #x1c #xed #xba #x7a #x74 #xe8 #xd7))
  '(#x6a #x52 #x53 #xcb #x80 #x2b #xf8 #x3c #x3b #x39 #x41 #xaa #xbc #x08 #xd5 #x24
    #xbe #xed #xf0 #x03) 32)
  '(#x0e #xfa #xb5 #x11 #x4d #x09 #xd9 #xbd #x8d #x80 #x1c #xfa #x59 #x3e #xe7 #x71
    #xa4 #xd0 #xa3 #x63 #x7c #x67 #x6d #xa2 #xef #x9f #x65 #x61 #x27 #x51 #x99 #x50)))

; tcId 80, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '(#xc3 #x8f #x0e #x60 #x71 #x1b #xb9 #xd9 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00
    #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00) '(#xb7 #x7c #x1b #x4a #x86 #x53 #x39 #xd7 #x8c #x8e #x3e #xd7 #x45 #x4a #xc6 #x82
    #x3b #x67 #x8d #x81 #x12 #x6c #xe6 #x13 #xc9 #xe8 #x2f #xfa #xb9 #xe3 #x8e #xa8
    #x83 #x28 #xd9 #xea #xb8 #xe8 #x8b #x40 #x9c #x1c #xed #xba #x7a #x74 #xe8 #xd7))
  '(#x6a #x52 #x53 #xcb #x80 #x2b #xf8 #x3c #x3b #x39 #x41 #xaa #xbc #x08 #xd5 #x24
    #xbe #xed #xf0 #x03) 32)
  '(#x0e #xfa #xb5 #x11 #x4d #x09 #xd9 #xbd #x8d #x80 #x1c #xfa #x59 #x3e #xe7 #x71
    #xa4 #xd0 #xa3 #x63 #x7c #x67 #x6d #xa2 #xef #x9f #x65 #x61 #x27 #x51 #x99 #x50)))

; tcId 81, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '(#xc3 #x8f #x0e #x60 #x71 #x1b #xb9 #xd9 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00
    #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00
    #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00) '(#xb7 #x7c #x1b #x4a #x86 #x53 #x39 #xd7 #x8c #x8e #x3e #xd7 #x45 #x4a #xc6 #x82
    #x3b #x67 #x8d #x81 #x12 #x6c #xe6 #x13 #xc9 #xe8 #x2f #xfa #xb9 #xe3 #x8e #xa8
    #x83 #x28 #xd9 #xea #xb8 #xe8 #x8b #x40 #x9c #x1c #xed #xba #x7a #x74 #xe8 #xd7))
  '(#x6a #x52 #x53 #xcb #x80 #x2b #xf8 #x3c #x3b #x39 #x41 #xaa #xbc #x08 #xd5 #x24
    #xbe #xed #xf0 #x03) 32)
  '(#x0e #xfa #xb5 #x11 #x4d #x09 #xd9 #xbd #x8d #x80 #x1c #xfa #x59 #x3e #xe7 #x71
    #xa4 #xd0 #xa3 #x63 #x7c #x67 #x6d #xa2 #xef #x9f #x65 #x61 #x27 #x51 #x99 #x50)))

; tcId 82, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '(#xc3 #x8f #x0e #x60 #x71 #x1b #xb9 #xd9 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00
    #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00
    #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00) '(#xb7 #x7c #x1b #x4a #x86 #x53 #x39 #xd7 #x8c #x8e #x3e #xd7 #x45 #x4a #xc6 #x82
    #x3b #x67 #x8d #x81 #x12 #x6c #xe6 #x13 #xc9 #xe8 #x2f #xfa #xb9 #xe3 #x8e #xa8
    #x83 #x28 #xd9 #xea #xb8 #xe8 #x8b #x40 #x9c #x1c #xed #xba #x7a #x74 #xe8 #xd7))
  '(#x6a #x52 #x53 #xcb #x80 #x2b #xf8 #x3c #x3b #x39 #x41 #xaa #xbc #x08 #xd5 #x24
    #xbe #xed #xf0 #x03) 32)
  '(#x0e #xfa #xb5 #x11 #x4d #x09 #xd9 #xbd #x8d #x80 #x1c #xfa #x59 #x3e #xe7 #x71
    #xa4 #xd0 #xa3 #x63 #x7c #x67 #x6d #xa2 #xef #x9f #x65 #x61 #x27 #x51 #x99 #x50)))

; tcId 83, valid.
(assert-event (equal (r2ps-hkdf-expand :sha384
  (r2ps-hkdf-extract :sha384 '(#xc3 #x8f #x0e #x60 #x71 #x1b #xb9 #xd9 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00
    #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00
    #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00
    #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00) '(#xb7 #x7c #x1b #x4a #x86 #x53 #x39 #xd7 #x8c #x8e #x3e #xd7 #x45 #x4a #xc6 #x82
    #x3b #x67 #x8d #x81 #x12 #x6c #xe6 #x13 #xc9 #xe8 #x2f #xfa #xb9 #xe3 #x8e #xa8
    #x83 #x28 #xd9 #xea #xb8 #xe8 #x8b #x40 #x9c #x1c #xed #xba #x7a #x74 #xe8 #xd7))
  '(#x6a #x52 #x53 #xcb #x80 #x2b #xf8 #x3c #x3b #x39 #x41 #xaa #xbc #x08 #xd5 #x24
    #xbe #xed #xf0 #x03) 32)
  '(#x0e #xfa #xb5 #x11 #x4d #x09 #xd9 #xbd #x8d #x80 #x1c #xfa #x59 #x3e #xe7 #x71
    #xa4 #xd0 #xa3 #x63 #x7c #x67 #x6d #xa2 #xef #x9f #x65 #x61 #x27 #x51 #x99 #x50)))
