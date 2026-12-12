(in-package "ACL2")

(include-book "ecdsa-verify")

; C2SP Wycheproof, ecdsa_secp521r1_sha512_p1363_test.json.
; Revision c0cfeee0654850a5f407628a00381e6e685227cd.
; https://github.com/C2SP/wycheproof/tree/c0cfeee0654850a5f407628a00381e6e685227cd/testvectors_v1

(local (defconst *wycheproof-es512-public-key-1*
         (cons #x5c6457ec088d532f482093965ae53ccd07e556ed59e2af945cd8c7a95c1c644f8a56a8a8a3cd77392ddd861e8a924dac99c69069093bd52a52fa6c56004a074508
               #x7878d6d42e4b4dd1e9c0696cb3e19f63033c3db4e60d473259b3ebe079aaf0a986ee6177f8217a78c68b813f7e149a4e56fd9562c07fed3d895942d7d101cb83f6)))

; Test case 1, signature malleability.
(assert-event
 (let ((message '(#x31 #x32 #x33 #x34 #x30 #x30))
       (signature '(#x00 #x4e #x42 #x23 #xee #x43 #xe8 #xcb #x89 #xde #x3b #x13
           #x39 #xff #xc2 #x79 #xe5 #x82 #xf8 #x2c #x7a #xb0 #xf7 #x1b
           #xbd #xe4 #x3d #xbe #x37 #x4a #xc7 #x5f #xfb #xef #x29 #xac
           #xdf #x8e #x70 #x75 #x0b #x9a #x04 #xf6 #x6f #xda #x48 #x35
           #x1d #xe7 #xbb #xfd #x51 #x57 #x20 #xb0 #xec #x5c #xd7 #x36
           #xf9 #xb7 #x3b #xdf #x86 #x45 #x01 #xd7 #x4a #x2f #x6d #x95
           #xbe #x8d #x4c #xb6 #x4f #x02 #xd1 #x6d #x6b #x78 #x5a #x12
           #x46 #xb4 #xeb #xd2 #x06 #xdc #x59 #x68 #x18 #xbb #x95 #x32
           #x53 #x24 #x5f #x5a #x27 #xa2 #x4a #x1a #xae #x1e #x21 #x8f
           #xdc #xcd #x8c #xd7 #xd4 #x99 #x0b #x66 #x6d #x4b #xf4 #x90
           #x2b #x84 #xfd #xad #x12 #x3f #x94 #x1f #xe9 #x06 #xd9 #x48)))
   (equal (es512-verify message *wycheproof-es512-public-key-1* signature) t)))

; Test case 2, replaced r by r + n.
(assert-event
 (let ((message '(#x31 #x32 #x33 #x34 #x30 #x30))
       (signature '(#x02 #x4e #x42 #x23 #xee #x43 #xe8 #xcb #x89 #xde #x3b #x13
           #x39 #xff #xc2 #x79 #xe5 #x82 #xf8 #x2c #x7a #xb0 #xf7 #x1b
           #xbd #xe4 #x3d #xbe #x37 #x4a #xc7 #x5f #xfb #xe9 #x7b #x33
           #x67 #x12 #x2f #xa4 #xa2 #x05 #x84 #xc2 #x71 #x23 #x3f #x3e
           #xc3 #xb7 #xf7 #xb3 #x1b #x0f #xaa #x4d #x34 #x0b #x92 #xa6
           #xb0 #xd5 #xcd #x17 #xea #x4e #x00 #x28 #xb5 #xd0 #x92 #x6a
           #x41 #x72 #xb3 #x49 #xb0 #xfd #x2e #x92 #x94 #x87 #xa5 #xed
           #xb9 #x4b #x14 #x2d #xf9 #x23 #xa6 #x97 #xe7 #x44 #x6a #xcd
           #xac #xdb #xa0 #xa0 #x29 #xe4 #x3d #x69 #x11 #x11 #x74 #xdb
           #xa2 #xfe #x74 #x71 #x22 #x70 #x9a #x69 #xce #x69 #xd5 #x28
           #x5e #x17 #x4a #x01 #xa9 #x30 #x22 #xfe #xa8 #x31 #x8a #xc1)))
   (equal (es512-verify message *wycheproof-es512-public-key-1* signature) nil)))

; Test case 4, replaced r by n - r.
(assert-event
 (let ((message '(#x31 #x32 #x33 #x34 #x30 #x30))
       (signature '(#x01 #xb1 #xbd #xdc #x11 #xbc #x17 #x34 #x76 #x21 #xc4 #xec
           #xc6 #x00 #x3d #x86 #x1a #x7d #x07 #xd3 #x85 #x4f #x08 #xe4
           #x42 #x1b #xc2 #x41 #xc8 #xb5 #x38 #xa0 #x04 #x0b #x27 #xd9
           #xa7 #xf5 #x4e #xba #x8a #xd1 #x7a #xd5 #x91 #x6e #xae #xd4
           #x87 #xe8 #x7f #xb8 #x78 #x61 #x68 #xeb #x5b #x51 #xe4 #x38
           #xbd #x67 #x55 #x58 #xdd #xc4 #x00 #x28 #xb5 #xd0 #x92 #x6a
           #x41 #x72 #xb3 #x49 #xb0 #xfd #x2e #x92 #x94 #x87 #xa5 #xed
           #xb9 #x4b #x14 #x2d #xf9 #x23 #xa6 #x97 #xe7 #x44 #x6a #xcd
           #xac #xdb #xa0 #xa0 #x29 #xe4 #x3d #x69 #x11 #x11 #x74 #xdb
           #xa2 #xfe #x74 #x71 #x22 #x70 #x9a #x69 #xce #x69 #xd5 #x28
           #x5e #x17 #x4a #x01 #xa9 #x30 #x22 #xfe #xa8 #x31 #x8a #xc1)))
   (equal (es512-verify message *wycheproof-es512-public-key-1* signature) nil)))

; Test case 11, Signature with special case values r=0 and s=0.
(assert-event
 (let ((message '(#x31 #x32 #x33 #x34 #x30 #x30))
       (signature '(#x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00
           #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00
           #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00
           #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00
           #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00
           #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00
           #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00
           #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00
           #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00
           #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00
           #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00)))
   (equal (es512-verify message *wycheproof-es512-public-key-1* signature) nil)))

; Test case 20, Signature with special case values r=1 and s=n.
(assert-event
 (let ((message '(#x31 #x32 #x33 #x34 #x30 #x30))
       (signature '(#x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00
           #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00
           #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00
           #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00
           #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00
           #x00 #x00 #x00 #x00 #x00 #x01 #x01 #xff #xff #xff #xff #xff
           #xff #xff #xff #xff #xff #xff #xff #xff #xff #xff #xff #xff
           #xff #xff #xff #xff #xff #xff #xff #xff #xff #xff #xff #xff
           #xff #xff #xff #xfa #x51 #x86 #x87 #x83 #xbf #x2f #x96 #x6b
           #x7f #xcc #x01 #x48 #xf7 #x09 #xa5 #xd0 #x3b #xb5 #xc9 #xb8
           #x89 #x9c #x47 #xae #xbb #x6f #xb7 #x1e #x91 #x38 #x64 #x09)))
   (equal (es512-verify message *wycheproof-es512-public-key-1* signature) nil)))

(local (defconst *wycheproof-es512-public-key-2*
         (cons #x491cd6c5f93b7414d6d45cfe3d264bd077fc4427a4b0afede76cac537a7ca5ee2c44564258260f7691b81fdfecebfd03ba672277875c5b311ea920e74fb3978af5
               #x144a353a251b4297894161bae12d16a89c33b719f904cfccc277df78cea5379198642fd549df919904dc0cf3662eeab01ef11b8e3cb49b51b853d98f042600c0997)))

; Test case 184, k*G has a large x-coordinate.
(assert-event
 (let ((message '(#x31 #x32 #x33 #x34 #x30 #x30))
       (signature '(#x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00
           #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00
           #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x05 #xae #x79
           #x78 #x7c #x40 #xd0 #x69 #x94 #x80 #x33 #xfe #xb7 #x08 #xf6
           #x5a #x2f #xc4 #x4a #x36 #x47 #x76 #x63 #xb8 #x51 #x44 #x90
           #x48 #xe1 #x6e #xc7 #x9b #xf5 #x01 #xff #xff #xff #xff #xff
           #xff #xff #xff #xff #xff #xff #xff #xff #xff #xff #xff #xff
           #xff #xff #xff #xff #xff #xff #xff #xff #xff #xff #xff #xff
           #xff #xff #xff #xfa #x51 #x86 #x87 #x83 #xbf #x2f #x96 #x6b
           #x7f #xcc #x01 #x48 #xf7 #x09 #xa5 #xd0 #x3b #xb5 #xc9 #xb8
           #x89 #x9c #x47 #xae #xbb #x6f #xb7 #x1e #x91 #x38 #x64 #x06)))
   (equal (es512-verify message *wycheproof-es512-public-key-2* signature) t)))

; Test case 185, r too large.
(assert-event
 (let ((message '(#x31 #x32 #x33 #x34 #x30 #x30))
       (signature '(#x01 #xff #xff #xff #xff #xff #xff #xff #xff #xff #xff #xff
           #xff #xff #xff #xff #xff #xff #xff #xff #xff #xff #xff #xff
           #xff #xff #xff #xff #xff #xff #xff #xff #xff #xff #xff #xff
           #xff #xff #xff #xff #xff #xff #xff #xff #xff #xff #xff #xff
           #xff #xff #xff #xff #xff #xff #xff #xff #xff #xff #xff #xff
           #xff #xff #xff #xff #xff #xfe #x01 #xff #xff #xff #xff #xff
           #xff #xff #xff #xff #xff #xff #xff #xff #xff #xff #xff #xff
           #xff #xff #xff #xff #xff #xff #xff #xff #xff #xff #xff #xff
           #xff #xff #xff #xfa #x51 #x86 #x87 #x83 #xbf #x2f #x96 #x6b
           #x7f #xcc #x01 #x48 #xf7 #x09 #xa5 #xd0 #x3b #xb5 #xc9 #xb8
           #x89 #x9c #x47 #xae #xbb #x6f #xb7 #x1e #x91 #x38 #x64 #x06)))
   (equal (es512-verify message *wycheproof-es512-public-key-2* signature) nil)))
