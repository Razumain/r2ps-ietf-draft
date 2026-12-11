; RFC 4231, sections 4.2--4.8. The fifth test checks a 128-bit truncation.
(in-package "ACL2")
(include-book "hkdf")

; RFC 4231 test 1.
(assert-event (equal (r2ps-hkdf-mac :sha384 '(#x0b #x0b #x0b #x0b #x0b #x0b #x0b #x0b #x0b #x0b #x0b #x0b #x0b #x0b #x0b #x0b
    #x0b #x0b #x0b #x0b) '(#x48 #x69 #x20 #x54 #x68 #x65 #x72 #x65))
  '(#xaf #xd0 #x39 #x44 #xd8 #x48 #x95 #x62 #x6b #x08 #x25 #xf4 #xab #x46 #x90 #x7f
    #x15 #xf9 #xda #xdb #xe4 #x10 #x1e #xc6 #x82 #xaa #x03 #x4c #x7c #xeb #xc5 #x9c
    #xfa #xea #x9e #xa9 #x07 #x6e #xde #x7f #x4a #xf1 #x52 #xe8 #xb2 #xfa #x9c #xb6)))

; RFC 4231 test 2.
(assert-event (equal (r2ps-hkdf-mac :sha384 '(#x4a #x65 #x66 #x65) '(#x77 #x68 #x61 #x74 #x20 #x64 #x6f #x20 #x79 #x61 #x20 #x77 #x61 #x6e #x74 #x20
    #x66 #x6f #x72 #x20 #x6e #x6f #x74 #x68 #x69 #x6e #x67 #x3f))
  '(#xaf #x45 #xd2 #xe3 #x76 #x48 #x40 #x31 #x61 #x7f #x78 #xd2 #xb5 #x8a #x6b #x1b
    #x9c #x7e #xf4 #x64 #xf5 #xa0 #x1b #x47 #xe4 #x2e #xc3 #x73 #x63 #x22 #x44 #x5e
    #x8e #x22 #x40 #xca #x5e #x69 #xe2 #xc7 #x8b #x32 #x39 #xec #xfa #xb2 #x16 #x49)))

; RFC 4231 test 3.
(assert-event (equal (r2ps-hkdf-mac :sha384 '(#xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa
    #xaa #xaa #xaa #xaa) '(#xdd #xdd #xdd #xdd #xdd #xdd #xdd #xdd #xdd #xdd #xdd #xdd #xdd #xdd #xdd #xdd
    #xdd #xdd #xdd #xdd #xdd #xdd #xdd #xdd #xdd #xdd #xdd #xdd #xdd #xdd #xdd #xdd
    #xdd #xdd #xdd #xdd #xdd #xdd #xdd #xdd #xdd #xdd #xdd #xdd #xdd #xdd #xdd #xdd
    #xdd #xdd))
  '(#x88 #x06 #x26 #x08 #xd3 #xe6 #xad #x8a #x0a #xa2 #xac #xe0 #x14 #xc8 #xa8 #x6f
    #x0a #xa6 #x35 #xd9 #x47 #xac #x9f #xeb #xe8 #x3e #xf4 #xe5 #x59 #x66 #x14 #x4b
    #x2a #x5a #xb3 #x9d #xc1 #x38 #x14 #xb9 #x4e #x3a #xb6 #xe1 #x01 #xa3 #x4f #x27)))

; RFC 4231 test 4.
(assert-event (equal (r2ps-hkdf-mac :sha384 '(#x01 #x02 #x03 #x04 #x05 #x06 #x07 #x08 #x09 #x0a #x0b #x0c #x0d #x0e #x0f #x10
    #x11 #x12 #x13 #x14 #x15 #x16 #x17 #x18 #x19) '(#xcd #xcd #xcd #xcd #xcd #xcd #xcd #xcd #xcd #xcd #xcd #xcd #xcd #xcd #xcd #xcd
    #xcd #xcd #xcd #xcd #xcd #xcd #xcd #xcd #xcd #xcd #xcd #xcd #xcd #xcd #xcd #xcd
    #xcd #xcd #xcd #xcd #xcd #xcd #xcd #xcd #xcd #xcd #xcd #xcd #xcd #xcd #xcd #xcd
    #xcd #xcd))
  '(#x3e #x8a #x69 #xb7 #x78 #x3c #x25 #x85 #x19 #x33 #xab #x62 #x90 #xaf #x6c #xa7
    #x7a #x99 #x81 #x48 #x08 #x50 #x00 #x9c #xc5 #x57 #x7c #x6e #x1f #x57 #x3b #x4e
    #x68 #x01 #xdd #x23 #xc4 #xa7 #xd6 #x79 #xcc #xf8 #xa3 #x86 #xc6 #x74 #xcf #xfb)))

; RFC 4231 test 5.
(assert-event (equal (take 16 (r2ps-hkdf-mac :sha384 '(#x0c #x0c #x0c #x0c #x0c #x0c #x0c #x0c #x0c #x0c #x0c #x0c #x0c #x0c #x0c #x0c
    #x0c #x0c #x0c #x0c) '(#x54 #x65 #x73 #x74 #x20 #x57 #x69 #x74 #x68 #x20 #x54 #x72 #x75 #x6e #x63 #x61
    #x74 #x69 #x6f #x6e)))
  '(#x3a #xbf #x34 #xc3 #x50 #x3b #x2a #x23 #xa4 #x6e #xfc #x61 #x9b #xae #xf8 #x97)))

; RFC 4231 test 6.
(assert-event (equal (r2ps-hkdf-mac :sha384 '(#xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa
    #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa
    #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa
    #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa
    #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa
    #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa
    #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa
    #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa
    #xaa #xaa #xaa) '(#x54 #x65 #x73 #x74 #x20 #x55 #x73 #x69 #x6e #x67 #x20 #x4c #x61 #x72 #x67 #x65
    #x72 #x20 #x54 #x68 #x61 #x6e #x20 #x42 #x6c #x6f #x63 #x6b #x2d #x53 #x69 #x7a
    #x65 #x20 #x4b #x65 #x79 #x20 #x2d #x20 #x48 #x61 #x73 #x68 #x20 #x4b #x65 #x79
    #x20 #x46 #x69 #x72 #x73 #x74))
  '(#x4e #xce #x08 #x44 #x85 #x81 #x3e #x90 #x88 #xd2 #xc6 #x3a #x04 #x1b #xc5 #xb4
    #x4f #x9e #xf1 #x01 #x2a #x2b #x58 #x8f #x3c #xd1 #x1f #x05 #x03 #x3a #xc4 #xc6
    #x0c #x2e #xf6 #xab #x40 #x30 #xfe #x82 #x96 #x24 #x8d #xf1 #x63 #xf4 #x49 #x52)))

; RFC 4231 test 7.
(assert-event (equal (r2ps-hkdf-mac :sha384 '(#xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa
    #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa
    #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa
    #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa
    #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa
    #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa
    #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa
    #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa #xaa
    #xaa #xaa #xaa) '(#x54 #x68 #x69 #x73 #x20 #x69 #x73 #x20 #x61 #x20 #x74 #x65 #x73 #x74 #x20 #x75
    #x73 #x69 #x6e #x67 #x20 #x61 #x20 #x6c #x61 #x72 #x67 #x65 #x72 #x20 #x74 #x68
    #x61 #x6e #x20 #x62 #x6c #x6f #x63 #x6b #x2d #x73 #x69 #x7a #x65 #x20 #x6b #x65
    #x79 #x20 #x61 #x6e #x64 #x20 #x61 #x20 #x6c #x61 #x72 #x67 #x65 #x72 #x20 #x74
    #x68 #x61 #x6e #x20 #x62 #x6c #x6f #x63 #x6b #x2d #x73 #x69 #x7a #x65 #x20 #x64
    #x61 #x74 #x61 #x2e #x20 #x54 #x68 #x65 #x20 #x6b #x65 #x79 #x20 #x6e #x65 #x65
    #x64 #x73 #x20 #x74 #x6f #x20 #x62 #x65 #x20 #x68 #x61 #x73 #x68 #x65 #x64 #x20
    #x62 #x65 #x66 #x6f #x72 #x65 #x20 #x62 #x65 #x69 #x6e #x67 #x20 #x75 #x73 #x65
    #x64 #x20 #x62 #x79 #x20 #x74 #x68 #x65 #x20 #x48 #x4d #x41 #x43 #x20 #x61 #x6c
    #x67 #x6f #x72 #x69 #x74 #x68 #x6d #x2e))
  '(#x66 #x17 #x17 #x8e #x94 #x1f #x02 #x0d #x35 #x1e #x2f #x25 #x4e #x8f #xd3 #x2c
    #x60 #x24 #x20 #xfe #xb0 #xb8 #xfb #x9a #xdc #xce #xbb #x82 #x46 #x1e #x99 #xc5
    #xa6 #x78 #xcc #x31 #xe7 #x99 #x17 #x6d #x38 #x60 #xe6 #x11 #x0c #x46 #x52 #x3e)))

; RFC 5869 Appendix A.1, Extract and Expand.
(assert-event (equal (r2ps-hkdf-extract :sha256 '(#x00 #x01 #x02 #x03 #x04 #x05 #x06 #x07 #x08 #x09 #x0a #x0b #x0c) '(#x0b #x0b #x0b #x0b #x0b #x0b #x0b #x0b #x0b #x0b #x0b #x0b #x0b #x0b #x0b #x0b
    #x0b #x0b #x0b #x0b #x0b #x0b))
  '(#x07 #x77 #x09 #x36 #x2c #x2e #x32 #xdf #x0d #xdc #x3f #x0d #xc4 #x7b #xba #x63
    #x90 #xb6 #xc7 #x3b #xb5 #x0f #x9c #x31 #x22 #xec #x84 #x4a #xd7 #xc2 #xb3 #xe5)))
(assert-event (equal (r2ps-hkdf-expand :sha256 '(#x07 #x77 #x09 #x36 #x2c #x2e #x32 #xdf #x0d #xdc #x3f #x0d #xc4 #x7b #xba #x63
    #x90 #xb6 #xc7 #x3b #xb5 #x0f #x9c #x31 #x22 #xec #x84 #x4a #xd7 #xc2 #xb3 #xe5) '(#xf0 #xf1 #xf2 #xf3 #xf4 #xf5 #xf6 #xf7 #xf8 #xf9) 42)
  '(#x3c #xb2 #x5f #x25 #xfa #xac #xd5 #x7a #x90 #x43 #x4f #x64 #xd0 #x36 #x2f #x2a
    #x2d #x2d #x0a #x90 #xcf #x1a #x5a #x4c #x5d #xb0 #x2d #x56 #xec #xc4 #xc5 #xbf
    #x34 #x00 #x72 #x08 #xd5 #xb8 #x87 #x18 #x58 #x65)))

; RFC 5869 Appendix A.2, Extract and Expand.
(assert-event (equal (r2ps-hkdf-extract :sha256 '(#x60 #x61 #x62 #x63 #x64 #x65 #x66 #x67 #x68 #x69 #x6a #x6b #x6c #x6d #x6e #x6f
    #x70 #x71 #x72 #x73 #x74 #x75 #x76 #x77 #x78 #x79 #x7a #x7b #x7c #x7d #x7e #x7f
    #x80 #x81 #x82 #x83 #x84 #x85 #x86 #x87 #x88 #x89 #x8a #x8b #x8c #x8d #x8e #x8f
    #x90 #x91 #x92 #x93 #x94 #x95 #x96 #x97 #x98 #x99 #x9a #x9b #x9c #x9d #x9e #x9f
    #xa0 #xa1 #xa2 #xa3 #xa4 #xa5 #xa6 #xa7 #xa8 #xa9 #xaa #xab #xac #xad #xae #xaf) '(#x00 #x01 #x02 #x03 #x04 #x05 #x06 #x07 #x08 #x09 #x0a #x0b #x0c #x0d #x0e #x0f
    #x10 #x11 #x12 #x13 #x14 #x15 #x16 #x17 #x18 #x19 #x1a #x1b #x1c #x1d #x1e #x1f
    #x20 #x21 #x22 #x23 #x24 #x25 #x26 #x27 #x28 #x29 #x2a #x2b #x2c #x2d #x2e #x2f
    #x30 #x31 #x32 #x33 #x34 #x35 #x36 #x37 #x38 #x39 #x3a #x3b #x3c #x3d #x3e #x3f
    #x40 #x41 #x42 #x43 #x44 #x45 #x46 #x47 #x48 #x49 #x4a #x4b #x4c #x4d #x4e #x4f))
  '(#x06 #xa6 #xb8 #x8c #x58 #x53 #x36 #x1a #x06 #x10 #x4c #x9c #xeb #x35 #xb4 #x5c
    #xef #x76 #x00 #x14 #x90 #x46 #x71 #x01 #x4a #x19 #x3f #x40 #xc1 #x5f #xc2 #x44)))
(assert-event (equal (r2ps-hkdf-expand :sha256 '(#x06 #xa6 #xb8 #x8c #x58 #x53 #x36 #x1a #x06 #x10 #x4c #x9c #xeb #x35 #xb4 #x5c
    #xef #x76 #x00 #x14 #x90 #x46 #x71 #x01 #x4a #x19 #x3f #x40 #xc1 #x5f #xc2 #x44) '(#xb0 #xb1 #xb2 #xb3 #xb4 #xb5 #xb6 #xb7 #xb8 #xb9 #xba #xbb #xbc #xbd #xbe #xbf
    #xc0 #xc1 #xc2 #xc3 #xc4 #xc5 #xc6 #xc7 #xc8 #xc9 #xca #xcb #xcc #xcd #xce #xcf
    #xd0 #xd1 #xd2 #xd3 #xd4 #xd5 #xd6 #xd7 #xd8 #xd9 #xda #xdb #xdc #xdd #xde #xdf
    #xe0 #xe1 #xe2 #xe3 #xe4 #xe5 #xe6 #xe7 #xe8 #xe9 #xea #xeb #xec #xed #xee #xef
    #xf0 #xf1 #xf2 #xf3 #xf4 #xf5 #xf6 #xf7 #xf8 #xf9 #xfa #xfb #xfc #xfd #xfe #xff) 82)
  '(#xb1 #x1e #x39 #x8d #xc8 #x03 #x27 #xa1 #xc8 #xe7 #xf7 #x8c #x59 #x6a #x49 #x34
    #x4f #x01 #x2e #xda #x2d #x4e #xfa #xd8 #xa0 #x50 #xcc #x4c #x19 #xaf #xa9 #x7c
    #x59 #x04 #x5a #x99 #xca #xc7 #x82 #x72 #x71 #xcb #x41 #xc6 #x5e #x59 #x0e #x09
    #xda #x32 #x75 #x60 #x0c #x2f #x09 #xb8 #x36 #x77 #x93 #xa9 #xac #xa3 #xdb #x71
    #xcc #x30 #xc5 #x81 #x79 #xec #x3e #x87 #xc1 #x4c #x01 #xd5 #xc1 #xf3 #x43 #x4f
    #x1d #x87)))

; RFC 5869 Appendix A.3, Extract and Expand.
(assert-event (equal (r2ps-hkdf-extract :sha256 '() '(#x0b #x0b #x0b #x0b #x0b #x0b #x0b #x0b #x0b #x0b #x0b #x0b #x0b #x0b #x0b #x0b
    #x0b #x0b #x0b #x0b #x0b #x0b))
  '(#x19 #xef #x24 #xa3 #x2c #x71 #x7b #x16 #x7f #x33 #xa9 #x1d #x6f #x64 #x8b #xdf
    #x96 #x59 #x67 #x76 #xaf #xdb #x63 #x77 #xac #x43 #x4c #x1c #x29 #x3c #xcb #x04)))
(assert-event (equal (r2ps-hkdf-expand :sha256 '(#x19 #xef #x24 #xa3 #x2c #x71 #x7b #x16 #x7f #x33 #xa9 #x1d #x6f #x64 #x8b #xdf
    #x96 #x59 #x67 #x76 #xaf #xdb #x63 #x77 #xac #x43 #x4c #x1c #x29 #x3c #xcb #x04) '() 42)
  '(#x8d #xa4 #xe7 #x75 #xa5 #x63 #xc1 #x8f #x71 #x5f #x80 #x2a #x06 #x3c #x5a #x31
    #xb8 #xa1 #x1f #x5c #x5e #xe1 #x87 #x9e #xc3 #x45 #x4e #x5f #x3c #x73 #x8d #x2d
    #x9d #x20 #x13 #x95 #xfa #xa4 #xb6 #x1a #x96 #xc8)))
