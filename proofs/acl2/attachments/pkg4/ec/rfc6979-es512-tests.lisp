(in-package "ACL2")

(include-book "ecdsa")

; RFC 6979, August 2013, Appendix A.2.7, SHA-512 vectors.
; https://www.rfc-editor.org/rfc/rfc6979.html#appendix-A.2.7

(local (defconst *rfc6979-es512-private-key* #xfad06daa62ba3b25d2fb40133da757205de67f5bb0018fee8c86e1b68c7e75caa896eb32f1f47c70855836a6d16fcc1466f6d8fbec67db89ec0c08b0e996b83538))
(local (defconst *rfc6979-es512-public-key*
         (cons #x1894550d0785932e00eaa23b694f213f8c3121f86dc97a04e5a7167db4e5bcd371123d46e45db6b5d5370a7f20fb633155d38ffa16d2bd761dcac474b9a2f5023a4
               #x493101c962cd4d2fddf782285e64584139c2f91b47f87ff82354d6630f746a28a0db25741b5b34a828008b22acc23f924faafbd4d33f81ea66956dfeaa2bfdfcf5)))

(assert-event
 (equal (r2ps-ec-public-key *rfc6979-es512-private-key* :p521)
        *rfc6979-es512-public-key*))

(local (defconst *rfc6979-es512-sample-message* '(#x73 #x61 #x6d #x70 #x6c #x65)))
(local (defconst *rfc6979-es512-sample-signature*
         '(#x00 #xc3 #x28 #xfa #xfc #xbd #x79 #xdd #x77 #x85 #x03 #x70
           #xc4 #x63 #x25 #xd9 #x87 #xcb #x52 #x55 #x69 #xfb #x63 #xc5
           #xd3 #xbc #x53 #x95 #x0e #x6d #x4c #x5f #x17 #x4e #x25 #xa1
           #xee #x90 #x17 #xb5 #xd4 #x50 #x60 #x6a #xdd #x15 #x2b #x53
           #x49 #x31 #xd7 #xd4 #xe8 #x45 #x5c #xc9 #x1f #x9b #x15 #xbf
           #x05 #xec #x36 #xe3 #x77 #xfa #x00 #x61 #x7c #xce #x7c #xf5
           #x06 #x48 #x06 #xc4 #x67 #xf6 #x78 #xd3 #xb4 #x08 #x0d #x6f
           #x1c #xc5 #x0a #xf2 #x6c #xa2 #x09 #x41 #x73 #x08 #x28 #x1b
           #x68 #xaf #x28 #x26 #x23 #xea #xa6 #x3e #x5b #x5c #x07 #x23
           #xd8 #xb8 #xc3 #x7f #xf0 #x77 #x7b #x1a #x20 #xf8 #xcc #xb1
           #xdc #xcc #x43 #x99 #x7f #x1e #xe0 #xe4 #x4d #xa4 #xa6 #x7a)))

(assert-event
 (let ((digest (r2ps-ecdsa-message-digest *rfc6979-es512-sample-message* :p521)))
   (mv-let (k v) (r2ps-rfc6979-init digest *rfc6979-es512-private-key* :p521)
     (mv-let (next-v candidate) (r2ps-rfc6979-candidate k v :p521)
       (declare (ignore next-v))
       (equal candidate #x1dae2ea071f8110dc26882d4d5eae0621a3256fc8847fb9022e2b7d28e6f10198b1574fdd03a9053c08a1854a168aa5a57470ec97dd5ce090124ef52a2f7ecbffd3)))))

(assert-event
 (equal (es512-sign *rfc6979-es512-sample-message* *rfc6979-es512-private-key*)
        *rfc6979-es512-sample-signature*))

(assert-event
 (es512-verify *rfc6979-es512-sample-message*
               *rfc6979-es512-public-key*
               *rfc6979-es512-sample-signature*))

(local (defconst *rfc6979-es512-test-message* '(#x74 #x65 #x73 #x74)))
(local (defconst *rfc6979-es512-test-signature*
         '(#x01 #x3e #x99 #x02 #x0a #xbf #x5c #xee #x75 #x25 #xd1 #x6b
           #x69 #xb2 #x29 #x65 #x2a #xb6 #xbd #xf2 #xaf #xfc #xae #xf3
           #x87 #x73 #xb4 #xb7 #xd0 #x87 #x25 #xf1 #x0c #xdb #x93 #x48
           #x2f #xdc #xc5 #x4e #xdc #xee #x91 #xec #xa4 #x16 #x6b #x2a
           #x7c #x62 #x65 #xef #x0c #xe2 #xbd #x70 #x51 #xb7 #xce #xf9
           #x45 #xba #xbd #x47 #xee #x6d #x01 #xfb #xd0 #x01 #x3c #x67
           #x4a #xa7 #x9c #xb3 #x98 #x49 #x52 #x79 #x16 #xce #x30 #x1c
           #x66 #xea #x7c #xe8 #xb8 #x06 #x82 #x78 #x6a #xd6 #x0f #x98
           #xf7 #xe7 #x8a #x19 #xca #x69 #xef #xf5 #xc5 #x74 #x00 #xe3
           #xb3 #xa0 #xad #x66 #xce #x09 #x78 #x21 #x4d #x13 #xba #xf4
           #xe9 #xac #x60 #x75 #x2f #x7b #x15 #x5e #x2d #xe4 #xdc #xe3)))

(assert-event
 (let ((digest (r2ps-ecdsa-message-digest *rfc6979-es512-test-message* :p521)))
   (mv-let (k v) (r2ps-rfc6979-init digest *rfc6979-es512-private-key* :p521)
     (mv-let (next-v candidate) (r2ps-rfc6979-candidate k v :p521)
       (declare (ignore next-v))
       (equal candidate #x16200813020ec986863bedfc1b121f605c1215645018aea1a7b215a564de9eb1b38a67aa1128b80ce391c4fb71187654aaa3431027bfc7f395766ca988c964dc56d)))))

(assert-event
 (equal (es512-sign *rfc6979-es512-test-message* *rfc6979-es512-private-key*)
        *rfc6979-es512-test-signature*))

(assert-event
 (es512-verify *rfc6979-es512-test-message*
               *rfc6979-es512-public-key*
               *rfc6979-es512-test-signature*))
