; RFC 9380 Appendix J.2.1 and J.3.1. Source fixtures from cfrg/draft-irtf-cfrg-hash-to-curve,
; commit 664b13592116cecc9e52fb192dcde0ade36f904e, poc/vectors/.
; P384_XMD:SHA-384_SSWU_RO_.json
; P521_XMD:SHA-512_SSWU_RO_.json
(in-package "ACL2")
(include-book "rfc9380-test-support")
(include-book "hash-to-curve")

(defconst *r2ps-kat-curve-p384-dst* (r2ps-kat-ascii "QUUX-V01-CS02-with-P384_XMD:SHA-384_SSWU_RO_"))

; P384 fixture 1
(assert-event (equal (p384-hash-to-curve (r2ps-kat-ascii "") *r2ps-kat-curve-p384-dst*)
                     (cons #xeb9fe1b4f4e14e7140803c1d99d0a93cd823d2b024040f9c067a8eca1f5a2eeac9ad604973527a356f3fa3aeff0e4d83 #x0c21708cff382b7f4643c07b105c2eaec2cead93a917d825601e63c8f21f6abd9abc22c93c2bed6f235954b25048bb1a)))

; P384 fixture 2
(assert-event (equal (p384-hash-to-curve (r2ps-kat-ascii "abc") *r2ps-kat-curve-p384-dst*)
                     (cons #xe02fc1a5f44a7519419dd314e29863f30df55a514da2d655775a81d413003c4d4e7fd59af0826dfaad4200ac6f60abe1 #x01f638d04d98677d65bef99aef1a12a70a4cbb9270ec55248c04530d8bc1f8f90f8a6a859a7c1f1ddccedf8f96d675f6)))

; P384 fixture 3
(assert-event (equal (p384-hash-to-curve (r2ps-kat-ascii "abcdef0123456789") *r2ps-kat-curve-p384-dst*)
                     (cons #xbdecc1c1d870624965f19505be50459d363c71a699a496ab672f9a5d6b78676400926fbceee6fcd1780fe86e62b2aa89 #x57cf1f99b5ee00f3c201139b3bfe4dd30a653193778d89a0accc5e0f47e46e4e4b85a0595da29c9494c1814acafe183c)))

; P384 fixture 4
(assert-event (equal (p384-hash-to-curve (r2ps-kat-ascii "q128_qqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqq") *r2ps-kat-curve-p384-dst*)
                     (cons #x03c3a9f401b78c6c36a52f07eeee0ec1289f178adf78448f43a3850e0456f5dd7f7633dd31676d990eda32882ab486c0 #xcc183d0d7bdfd0a3af05f50e16a3f2de4abbc523215bf57c848d5ea662482b8c1f43dc453a93b94a8026db58f3f5d878)))

; P384 fixture 5
(assert-event (equal (p384-hash-to-curve (r2ps-kat-ascii "a512_aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa") *r2ps-kat-curve-p384-dst*)
                     (cons #x7b18d210b1f090ac701f65f606f6ca18fb8d081e3bc6cbd937c5604325f1cdea4c15c10a54ef303aabf2ea58bd9947a4 #xea857285a33abb516732915c353c75c576bf82ccc96adb63c094dde580021eddeafd91f8c0bfee6f636528f3d0c47fd2)))

(defconst *r2ps-kat-curve-p521-dst* (r2ps-kat-ascii "QUUX-V01-CS02-with-P521_XMD:SHA-512_SSWU_RO_"))

; P521 fixture 1
(assert-event (equal (p521-hash-to-curve (r2ps-kat-ascii "") *r2ps-kat-curve-p521-dst*)
                     (cons #x00fd767cebb2452030358d0e9cf907f525f50920c8f607889a6a35680727f64f4d66b161fafeb2654bea0d35086bec0a10b30b14adef3556ed9f7f1bc23cecc9c088 #x0169ba78d8d851e930680322596e39c78f4fe31b97e57629ef6460ddd68f8763fd7bd767a4e94a80d3d21a3c2ee98347e024fc73ee1c27166dc3fe5eeef782be411d)))

; P521 fixture 2
(assert-event (equal (p521-hash-to-curve (r2ps-kat-ascii "abc") *r2ps-kat-curve-p521-dst*)
                     (cons #x002f89a1677b28054b50d15e1f81ed6669b5a2158211118ebdef8a6efc77f8ccaa528f698214e4340155abc1fa08f8f613ef14a043717503d57e267d57155cf784a4 #x010e0be5dc8e753da8ce51091908b72396d3deed14ae166f66d8ebf0a4e7059ead169ea4bead0232e9b700dd380b316e9361cfdba55a08c73545563a80966ecbb86d)))

; P521 fixture 3
(assert-event (equal (p521-hash-to-curve (r2ps-kat-ascii "abcdef0123456789") *r2ps-kat-curve-p521-dst*)
                     (cons #x006e200e276a4a81760099677814d7f8794a4a5f3658442de63c18d2244dcc957c645e94cb0754f95fcf103b2aeaf94411847c24187b89fb7462ad3679066337cbc4 #x001dd8dfa9775b60b1614f6f169089d8140d4b3e4012949b52f98db2deff3e1d97bf73a1fa4d437d1dcdf39b6360cc518d8ebcc0f899018206fded7617b654f6b168)))

; P521 fixture 4
(assert-event (equal (p521-hash-to-curve (r2ps-kat-ascii "q128_qqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqq") *r2ps-kat-curve-p521-dst*)
                     (cons #x01b264a630bd6555be537b000b99a06761a9325c53322b65bdc41bf196711f9708d58d34b3b90faf12640c27b91c70a507998e55940648caa8e71098bf2bc8d24664 #x01ea9f445bee198b3ee4c812dcf7b0f91e0881f0251aab272a12201fd89b1a95733fd2a699c162b639e9acdcc54fdc2f6536129b6beb0432be01aa8da02df5e59aaa)))

; P521 fixture 5
(assert-event (equal (p521-hash-to-curve (r2ps-kat-ascii "a512_aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa") *r2ps-kat-curve-p521-dst*)
                     (cons #x00c12bc3e28db07b6b4d2a2b1167ab9e26fc2fa85c7b0498a17b0347edf52392856d7e28b8fa7a2dd004611159505835b687ecf1a764857e27e9745848c436ef3925 #x01cd287df9a50c22a9231beb452346720bb163344a41c5f5a24e8335b6ccc595fd436aea89737b1281aecb411eb835f0b939073fdd1dd4d5a2492e91ef4a3c55bcbd)))

; DE-PWD failure and successful-result boundaries on P384.
(assert-event (mv-let (ok pt) (p384-de-pwd-finalize-point :infinity)
                (and (not ok) (equal pt nil))))
(assert-event (mv-let (ok pt) (p384-de-pwd-finalize-point *p384-g*)
                (and ok (equal pt *p384-g*))))
(assert-event (equal (p384-hash-to-curve nil nil) :invalid))
(assert-event (mv-let (ok pt) (p384-de-pwd-hash-to-curve nil nil)
                (and (not ok) (equal pt nil))))

; DE-PWD failure and successful-result boundaries on P521.
(assert-event (mv-let (ok pt) (p521-de-pwd-finalize-point :infinity)
                (and (not ok) (equal pt nil))))
(assert-event (mv-let (ok pt) (p521-de-pwd-finalize-point *p521-g*)
                (and ok (equal pt *p521-g*))))
(assert-event (equal (p521-hash-to-curve nil nil) :invalid))
(assert-event (mv-let (ok pt) (p521-de-pwd-hash-to-curve nil nil)
                (and (not ok) (equal pt nil))))
