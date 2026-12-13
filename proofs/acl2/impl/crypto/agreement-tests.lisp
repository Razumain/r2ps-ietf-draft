;; W7.1. Both endpoints of each fixed public ECDH-ES case from W2.5,
;; 0d6f046:proofs/report/w2.5/acl2.txt. Expected CEKs are exactly 32 bytes.
(in-package "ACL2")
(include-book "agreement")

(defconst *ci-a-fixture-client* '(99 49))
(defconst *ci-a-fixture-context* '(99 97 102 195 169))

; S256.request.cek
(assert-event
 (let ((expected '(#x5e #x0d #xa3 #xb7 #x54 #x49 #xd5 #x86
                  #x50 #x2a #x72 #xec #x61 #x3e #x80 #xa1
                  #x65 #x1b #x50 #x6b #x4a #x47 #x0b #x3d
                  #x02 #x50 #xdd #xf8 #x80 #x8a #x0e #x53)))
   (and (equal (ci-a-cek :s256 :request #x11 (ci-a-public :s256 #x13)
                         *ci-a-fixture-client* *ci-a-fixture-context*)
               expected)
        (equal (ci-a-cek :s256 :request #x13 (ci-a-public :s256 #x11)
                         *ci-a-fixture-client* *ci-a-fixture-context*)
               expected))))

; S256.response.cek
(assert-event
 (let ((expected '(#xc3 #x6d #xb9 #x54 #xa4 #x6f #xa5 #x7d
                  #xe0 #xe1 #xb0 #x0f #x13 #xd4 #x2d #xc3
                  #x79 #x34 #x0c #x18 #x25 #xfc #x85 #x6a
                  #xa6 #xd0 #xe9 #xca #x73 #xdc #x11 #x7e)))
   (and (equal (ci-a-cek :s256 :response #x17 (ci-a-public :s256 #x1d)
                         *ci-a-fixture-client* *ci-a-fixture-context*)
               expected)
        (equal (ci-a-cek :s256 :response #x1d (ci-a-public :s256 #x17)
                         *ci-a-fixture-client* *ci-a-fixture-context*)
               expected))))

; S384.request.cek
(assert-event
 (let ((expected '(#x65 #x35 #xd7 #x74 #x3d #xa9 #xeb #x8a
                  #x98 #x9b #x2b #xd4 #xec #xd8 #xf2 #xb1
                  #x5d #x3e #x66 #x0c #xe3 #xd8 #xb1 #x8e
                  #xfc #x44 #x02 #x3f #x70 #xba #x67 #x85)))
   (and (equal (ci-a-cek :s384 :request #x11 (ci-a-public :s384 #x13)
                         *ci-a-fixture-client* *ci-a-fixture-context*)
               expected)
        (equal (ci-a-cek :s384 :request #x13 (ci-a-public :s384 #x11)
                         *ci-a-fixture-client* *ci-a-fixture-context*)
               expected))))

; S384.response.cek
(assert-event
 (let ((expected '(#x5f #x4c #x45 #x2a #x0a #xe9 #xa5 #x79
                  #xf9 #xf8 #xed #x7b #x00 #xcb #x2c #xc1
                  #xb3 #x0a #x04 #x0e #x00 #x94 #x1e #x7b
                  #x26 #x3c #xbd #x65 #x87 #xbc #x77 #x02)))
   (and (equal (ci-a-cek :s384 :response #x17 (ci-a-public :s384 #x1d)
                         *ci-a-fixture-client* *ci-a-fixture-context*)
               expected)
        (equal (ci-a-cek :s384 :response #x1d (ci-a-public :s384 #x17)
                         *ci-a-fixture-client* *ci-a-fixture-context*)
               expected))))

; S521.request.cek
(assert-event
 (let ((expected '(#x86 #x81 #x96 #x8f #x6a #xb1 #x97 #x4e
                  #xcb #xf8 #xe0 #xbe #x30 #x3a #x7b #x92
                  #x34 #x1f #x69 #xb8 #x37 #x38 #xa9 #x0f
                  #x2f #x5f #x1e #xc1 #xfb #x68 #x58 #x57)))
   (and (equal (ci-a-cek :s521 :request #x11 (ci-a-public :s521 #x13)
                         *ci-a-fixture-client* *ci-a-fixture-context*)
               expected)
        (equal (ci-a-cek :s521 :request #x13 (ci-a-public :s521 #x11)
                         *ci-a-fixture-client* *ci-a-fixture-context*)
               expected))))

; S521.response.cek
(assert-event
 (let ((expected '(#x8c #x7a #xd6 #xd4 #x8e #xed #x0a #xcd
                  #xd7 #x7a #x43 #xeb #x4f #x68 #x50 #x72
                  #x35 #xda #x2c #xb4 #x30 #x93 #xad #x5f
                  #xad #x68 #xdd #x24 #x0d #x97 #xf9 #x81)))
   (and (equal (ci-a-cek :s521 :response #x17 (ci-a-public :s521 #x1d)
                         *ci-a-fixture-client* *ci-a-fixture-context*)
               expected)
        (equal (ci-a-cek :s521 :response #x1d (ci-a-public :s521 #x17)
                         *ci-a-fixture-client* *ci-a-fixture-context*)
               expected))))
