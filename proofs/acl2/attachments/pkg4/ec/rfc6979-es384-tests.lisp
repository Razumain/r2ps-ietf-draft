(in-package "ACL2")

(include-book "ecdsa")

; RFC 6979, August 2013, Appendix A.2.6, SHA-384 vectors.
; https://www.rfc-editor.org/rfc/rfc6979.html#appendix-A.2.6

(local (defconst *rfc6979-es384-private-key* #x6b9d3dad2e1b8c1c05b19875b6659f4de23c3b667bf297ba9aa47740787137d896d5724e4c70a825f872c9ea60d2edf5))
(local (defconst *rfc6979-es384-public-key*
         (cons #xec3a4e415b4e19a4568618029f427fa5da9a8bc4ae92e02e06aae5286b300c64def8f0ea9055866064a254515480bc13
               #x8015d9b72d7d57244ea8ef9ac0c621896708a59367f9dfb9f54ca84b3f1c9db1288b231c3ae0d4fe7344fd2533264720)))

(assert-event
 (equal (r2ps-ec-public-key *rfc6979-es384-private-key* :p384)
        *rfc6979-es384-public-key*))

(local (defconst *rfc6979-es384-sample-message* '(#x73 #x61 #x6d #x70 #x6c #x65)))
(local (defconst *rfc6979-es384-sample-signature*
         '(#x94 #xed #xbb #x92 #xa5 #xec #xb8 #xaa #xd4 #x73 #x6e #x56
           #xc6 #x91 #x91 #x6b #x3f #x88 #x14 #x06 #x66 #xce #x9f #xa7
           #x3d #x64 #xc4 #xea #x95 #xad #x13 #x3c #x81 #xa6 #x48 #x15
           #x2e #x44 #xac #xf9 #x6e #x36 #xdd #x1e #x80 #xfa #xbe #x46
           #x99 #xef #x4a #xeb #x15 #xf1 #x78 #xce #xa1 #xfe #x40 #xdb
           #x26 #x03 #x13 #x8f #x13 #x0e #x74 #x0a #x19 #x62 #x45 #x26
           #x20 #x3b #x63 #x51 #xd0 #xa3 #xa9 #x4f #xa3 #x29 #xc1 #x45
           #x78 #x6e #x67 #x9e #x7b #x82 #xc7 #x1a #x38 #x62 #x8a #xc8)))

(assert-event
 (let ((digest (r2ps-ecdsa-message-digest *rfc6979-es384-sample-message* :p384)))
   (mv-let (k v) (r2ps-rfc6979-init digest *rfc6979-es384-private-key* :p384)
     (mv-let (next-v candidate) (r2ps-rfc6979-candidate k v :p384)
       (declare (ignore next-v))
       (equal candidate #x94ed910d1a099dad3254e9242ae85abde4ba15168eaf0ca87a555fd56d10fbca2907e3e83ba95368623b8c4686915cf9)))))

(assert-event
 (equal (es384-sign *rfc6979-es384-sample-message* *rfc6979-es384-private-key*)
        *rfc6979-es384-sample-signature*))

(assert-event
 (es384-verify *rfc6979-es384-sample-message*
               *rfc6979-es384-public-key*
               *rfc6979-es384-sample-signature*))

(local (defconst *rfc6979-es384-test-message* '(#x74 #x65 #x73 #x74)))
(local (defconst *rfc6979-es384-test-signature*
         '(#x82 #x03 #xb6 #x3d #x3c #x85 #x3e #x8d #x77 #x22 #x7f #xb3
           #x77 #xbc #xf7 #xb7 #xb7 #x72 #xe9 #x78 #x92 #xa8 #x0f #x36
           #xab #x77 #x5d #x50 #x9d #x7a #x5f #xeb #x05 #x42 #xa7 #xf0
           #x81 #x29 #x98 #xda #x8f #x1d #xd3 #xca #x3c #xf0 #x23 #xdb
           #xdd #xd0 #x76 #x04 #x48 #xd4 #x2d #x8a #x43 #xaf #x45 #xaf
           #x83 #x6f #xce #x4d #xe8 #xbe #x06 #xb4 #x85 #xe9 #xb6 #x1b
           #x82 #x7c #x2f #x13 #x17 #x39 #x23 #xe0 #x6a #x73 #x9f #x04
           #x06 #x49 #xa6 #x67 #xbf #x3b #x82 #x82 #x46 #xba #xa5 #xa5)))

(assert-event
 (let ((digest (r2ps-ecdsa-message-digest *rfc6979-es384-test-message* :p384)))
   (mv-let (k v) (r2ps-rfc6979-init digest *rfc6979-es384-private-key* :p384)
     (mv-let (next-v candidate) (r2ps-rfc6979-candidate k v :p384)
       (declare (ignore next-v))
       (equal candidate #x15ee46a5bf88773ed9123a5ab0807962d193719503c527b031b4c2d225092ada71f4a459bc0da98adb95837db8312ea)))))

(assert-event
 (equal (es384-sign *rfc6979-es384-test-message* *rfc6979-es384-private-key*)
        *rfc6979-es384-test-signature*))

(assert-event
 (es384-verify *rfc6979-es384-test-message*
               *rfc6979-es384-public-key*
               *rfc6979-es384-test-signature*))
