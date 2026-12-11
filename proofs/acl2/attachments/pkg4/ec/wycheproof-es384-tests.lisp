(in-package "ACL2")

(include-book "ecdsa-verify")

; C2SP Wycheproof, ecdsa_secp384r1_sha384_p1363_test.json.
; Revision c0cfeee0654850a5f407628a00381e6e685227cd.
; https://github.com/C2SP/wycheproof/tree/c0cfeee0654850a5f407628a00381e6e685227cd/testvectors_v1

(local (defconst *wycheproof-es384-public-key-1*
         (cons #x2da57dda1089276a543f9ffdac0bff0d976cad71eb7280e7d9bfd9fee4bdb2f20f47ff888274389772d98cc5752138aa
               #x4b6d054d69dcf3e25ec49df870715e34883b1836197d76f8ad962e78f6571bbc7407b0d6091f9e4d88f014274406174f)))

; Test case 1, signature malleability.
(assert-event
 (let ((message '(#x31 #x32 #x33 #x34 #x30 #x30))
       (signature '(#x12 #xb3 #x0a #xbe #xf6 #xb5 #x47 #x6f #xe6 #xb6 #x12 #xae
           #x55 #x7c #x04 #x25 #x66 #x1e #x26 #xb4 #x4b #x1b #xfe #x19
           #xda #xf2 #xca #x28 #xe3 #x11 #x30 #x83 #xba #x8e #x4a #xe4
           #xcc #x45 #xa0 #x32 #x0a #xbd #x33 #x94 #xf1 #xc5 #x48 #xd7
           #x18 #x40 #xda #x9f #xc1 #xd2 #xf8 #xf8 #x90 #x0c #xf4 #x85
           #xd5 #x41 #x3b #x8c #x25 #x74 #xee #x3a #x8d #x4c #xa0 #x39
           #x95 #xca #x30 #x24 #x0e #x09 #x51 #x38 #x05 #xbf #x62 #x09
           #xb5 #x8a #xc7 #xaa #x9c #xff #x54 #xee #xcd #x82 #xb9 #xf1)))
   (equal (es384-verify message *wycheproof-es384-public-key-1* signature) t)))

; Test case 2, replaced r by r + n.
(assert-event
 (let ((message '(#x31 #x32 #x33 #x34 #x30 #x30))
       (signature '(#x01 #x12 #xb3 #x0a #xbe #xf6 #xb5 #x47 #x6f #xe6 #xb6 #x12
           #xae #x55 #x7c #x04 #x25 #x66 #x1e #x26 #xb4 #x4b #x1b #xfe
           #x19 #xa2 #x56 #x17 #xaa #xd7 #x48 #x5e #x63 #x12 #xa8 #x58
           #x97 #x14 #xf6 #x47 #xac #xf7 #xa9 #x4c #xff #xbe #x8a #x72
           #x4a #x00 #xe7 #xbf #x25 #x60 #x3e #x2d #x07 #x07 #x6f #xf3
           #x0b #x7a #x2a #xbe #xc4 #x73 #xda #x8b #x11 #xc5 #x72 #xb3
           #x5f #xc6 #x31 #x99 #x1d #x5d #xe6 #x2d #xdc #xa7 #x52 #x5a
           #xab #xa8 #x93 #x25 #xdf #xd0 #x4f #xec #xc4 #x7b #xff #x42
           #x6f #x82)))
   (equal (es384-verify message *wycheproof-es384-public-key-1* signature) nil)))

; Test case 4, replaced r by n - r.
(assert-event
 (let ((message '(#x31 #x32 #x33 #x34 #x30 #x30))
       (signature '(#xed #x4c #xf5 #x41 #x09 #x4a #xb8 #x90 #x19 #x49 #xed #x51
           #xaa #x83 #xfb #xda #x99 #xe1 #xd9 #x4b #xb4 #xe4 #x01 #xe5
           #xec #x70 #x83 #x59 #x11 #x25 #xfd #x5b #x9d #x8b #xc2 #xcd
           #x7c #x6b #x07 #x48 #xe2 #x2e #xe5 #xd5 #xda #xff #xe0 #x9c
           #xe7 #xbf #x25 #x60 #x3e #x2d #x07 #x07 #x6f #xf3 #x0b #x7a
           #x2a #xbe #xc4 #x73 #xda #x8b #x11 #xc5 #x72 #xb3 #x5f #xc6
           #x31 #x99 #x1d #x5d #xe6 #x2d #xdc #xa7 #x52 #x5a #xab #xa8
           #x93 #x25 #xdf #xd0 #x4f #xec #xc4 #x7b #xff #x42 #x6f #x82)))
   (equal (es384-verify message *wycheproof-es384-public-key-1* signature) nil)))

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
           #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00)))
   (equal (es384-verify message *wycheproof-es384-public-key-1* signature) nil)))

; Test case 20, Signature with special case values r=1 and s=n.
(assert-event
 (let ((message '(#x31 #x32 #x33 #x34 #x30 #x30))
       (signature '(#x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00
           #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00
           #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00
           #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x01
           #xff #xff #xff #xff #xff #xff #xff #xff #xff #xff #xff #xff
           #xff #xff #xff #xff #xff #xff #xff #xff #xff #xff #xff #xff
           #xc7 #x63 #x4d #x81 #xf4 #x37 #x2d #xdf #x58 #x1a #x0d #xb2
           #x48 #xb0 #xa7 #x7a #xec #xec #x19 #x6a #xcc #xc5 #x29 #x73)))
   (equal (es384-verify message *wycheproof-es384-public-key-1* signature) nil)))

(local (defconst *wycheproof-es384-public-key-2*
         (cons #x4bf4e52f958427ebb5915fb8c9595551b4d3a3fdab67badd9d6c3093f425ba43630df71f42f0eb7ceaa94d9f6448a85d
               #xd30331588249fd2fdc0b309ec7ed8481bc16f27800c13d7db700fc82e1b1c8545aa0c0d3b56e3bfe789fc18a916887c2)))

; Test case 147, k*G has a large x-coordinate.
(assert-event
 (let ((message '(#x31 #x32 #x33 #x34 #x30 #x30))
       (signature '(#x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00
           #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00
           #x38 #x9c #xb2 #x7e #x0b #xc8 #xd2 #x1f #xa7 #xe5 #xf2 #x4c
           #xb7 #x4f #x58 #x85 #x13 #x13 #xe6 #x96 #x33 #x3a #xd6 #x8b
           #xff #xff #xff #xff #xff #xff #xff #xff #xff #xff #xff #xff
           #xff #xff #xff #xff #xff #xff #xff #xff #xff #xff #xff #xff
           #xc7 #x63 #x4d #x81 #xf4 #x37 #x2d #xdf #x58 #x1a #x0d #xb2
           #x48 #xb0 #xa7 #x7a #xec #xec #x19 #x6a #xcc #xc5 #x29 #x70)))
   (equal (es384-verify message *wycheproof-es384-public-key-2* signature) t)))

; Test case 148, r too large.
(assert-event
 (let ((message '(#x31 #x32 #x33 #x34 #x30 #x30))
       (signature '(#xff #xff #xff #xff #xff #xff #xff #xff #xff #xff #xff #xff
           #xff #xff #xff #xff #xff #xff #xff #xff #xff #xff #xff #xff
           #xff #xff #xff #xff #xff #xff #xff #xfe #xff #xff #xff #xff
           #x00 #x00 #x00 #x00 #x00 #x00 #x00 #x00 #xff #xff #xff #xfe
           #xff #xff #xff #xff #xff #xff #xff #xff #xff #xff #xff #xff
           #xff #xff #xff #xff #xff #xff #xff #xff #xff #xff #xff #xff
           #xc7 #x63 #x4d #x81 #xf4 #x37 #x2d #xdf #x58 #x1a #x0d #xb2
           #x48 #xb0 #xa7 #x7a #xec #xec #x19 #x6a #xcc #xc5 #x29 #x70)))
   (equal (es384-verify message *wycheproof-es384-public-key-2* signature) nil)))
