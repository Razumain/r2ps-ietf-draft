(in-package "ACL2")

(include-book "sec1-uncompressed")

; RFC 5903, June 2010, Sections 8.2 and 8.3: both published public keys
; computed from the corresponding private scalars and the curve generator.
; https://www.rfc-editor.org/rfc/rfc5903.html#section-8

(local (defconst *p384-rfc5903-initiator*
         (cons #x667842d7d180ac2cde6f74f37551f55755c7645c20ef73e31634fe72b4c55ee6de3ac808acb4bdb4c88732aee95f41aa
               #x9482ed1fc0eeb9cafc4984625ccfc23f65032149e0e144ada024181535a0f38eeb9fcff3c2c947dae69b4c634573a81c)))

(assert-event
 (equal (p384-point-mul
         #x099f3c7034d4a2c699884d73a375a67f7624ef7c6b3c0f160647b67414dce655e35b538041e649ee3faef896783ab194
         *p384-g*)
        *p384-rfc5903-initiator*))

(assert-event
 (equal (p384-point-mul
         #x41cb0779b4bdb85d47846725fbec3c9430fab46cc8dc5060855cc9bda0aa2942e0308312916b8ed2960e4bd55a7448fc
         *p384-g*)
        (cons #xe558dbef53eecde3d3fccfc1aea08a89a987475d12fd950d83cfa41732bc509d0d1ac43a0336def96fda41d0774a3571
              #xdcfbec7aacf3196472169e838430367f66eebe3c6e70c416dd5f0c68759dd1fff83fa40142209dff5eaad96db9e6386c)))

; The same initiator coordinates as a literal SEC 1 uncompressed point.
(local (defconst *p384-rfc5903-sec1*
         '(#x04 #x66 #x78 #x42 #xd7 #xd1 #x80 #xac #x2c #xde #x6f #x74
             #xf3 #x75 #x51 #xf5 #x57 #x55 #xc7 #x64 #x5c #x20 #xef #x73
             #xe3 #x16 #x34 #xfe #x72 #xb4 #xc5 #x5e #xe6 #xde #x3a #xc8
             #x08 #xac #xb4 #xbd #xb4 #xc8 #x87 #x32 #xae #xe9 #x5f #x41
             #xaa #x94 #x82 #xed #x1f #xc0 #xee #xb9 #xca #xfc #x49 #x84
             #x62 #x5c #xcf #xc2 #x3f #x65 #x03 #x21 #x49 #xe0 #xe1 #x44
             #xad #xa0 #x24 #x18 #x15 #x35 #xa0 #xf3 #x8e #xeb #x9f #xcf
             #xf3 #xc2 #xc9 #x47 #xda #xe6 #x9b #x4c #x63 #x45 #x73 #xa8
             #x1c)))

(assert-event (equal (p384-sec1-encode *p384-rfc5903-initiator*)
                     *p384-rfc5903-sec1*))
(assert-event (equal (p384-sec1-decode *p384-rfc5903-sec1*)
                     *p384-rfc5903-initiator*))

(assert-event
 (and (not (p384-sec1-encode :infinity))
      (not (p384-sec1-decode '(0)))
      (not (p384-sec1-decode (cons 2 (cdr *p384-rfc5903-sec1*))))
      (not (p384-sec1-decode (butlast *p384-rfc5903-sec1* 1)))
      (not (p384-sec1-decode (cons 4 (cons 256 (cddr *p384-rfc5903-sec1*)))))
      (not (p384-sec1-decode
            (sec1-encode-affine (cons *p384-p* 0) *p384-coordinate-bytes*)))
      (not (p384-sec1-decode
            (sec1-encode-affine '(0 . 0) *p384-coordinate-bytes*)))))

(local (defconst *p521-rfc5903-initiator*
         (cons #x0015417e84dbf28c0ad3c278713349dc7df153c897a1891bd98bab4357c9ecbee1e3bf42e00b8e380aeae57c2d107564941885942af5a7f4601723c4195d176ced3e
               #x017cae20b6641d2eeb695786d8c946146239d099e18e1d5a514c739d7cb4a10ad8a788015ac405d7799dc75e7b7d5b6cf2261a6a7f1507438bf01beb6ca3926f9582)))

(assert-event
 (equal (p521-point-mul
         #x0037ade9319a89f4dabdb3ef411aaccca5123c61acab57b5393dce47608172a095aa85a30fe1c2952c6771d937ba9777f5957b2639bab072462f68c27a57382d4a52
         *p521-g*)
        *p521-rfc5903-initiator*))

(assert-event
 (equal (p521-point-mul
         #x0145ba99a847af43793fdd0e872e7cdfa16be30fdc780f97bccc3f078380201e9c677d600b343757a3bdbf2a3163e4c2f869cca7458aa4a4effc311f5cb151685eb9
         *p521-g*)
        (cons #x00d0b3975ac4b799f5bea16d5e13e9af971d5e9b984c9f39728b5e5739735a219b97c356436adc6e95bb0352f6be64a6c2912d4ef2d0433ced2b6171640012d9460f
              #x015c68226383956e3bd066e797b623c27ce0eac2f551a10c2c724d9852077b87220b6536c5c408a1d2aebb8e86d678ae49cb57091f4732296579ab44fcd17f0fc56a)))

; The same initiator coordinates as a literal SEC 1 uncompressed point.
(local (defconst *p521-rfc5903-sec1*
         '(#x04 #x00 #x15 #x41 #x7e #x84 #xdb #xf2 #x8c #x0a #xd3 #xc2
             #x78 #x71 #x33 #x49 #xdc #x7d #xf1 #x53 #xc8 #x97 #xa1 #x89
             #x1b #xd9 #x8b #xab #x43 #x57 #xc9 #xec #xbe #xe1 #xe3 #xbf
             #x42 #xe0 #x0b #x8e #x38 #x0a #xea #xe5 #x7c #x2d #x10 #x75
             #x64 #x94 #x18 #x85 #x94 #x2a #xf5 #xa7 #xf4 #x60 #x17 #x23
             #xc4 #x19 #x5d #x17 #x6c #xed #x3e #x01 #x7c #xae #x20 #xb6
             #x64 #x1d #x2e #xeb #x69 #x57 #x86 #xd8 #xc9 #x46 #x14 #x62
             #x39 #xd0 #x99 #xe1 #x8e #x1d #x5a #x51 #x4c #x73 #x9d #x7c
             #xb4 #xa1 #x0a #xd8 #xa7 #x88 #x01 #x5a #xc4 #x05 #xd7 #x79
             #x9d #xc7 #x5e #x7b #x7d #x5b #x6c #xf2 #x26 #x1a #x6a #x7f
             #x15 #x07 #x43 #x8b #xf0 #x1b #xeb #x6c #xa3 #x92 #x6f #x95
             #x82)))

(assert-event (equal (p521-sec1-encode *p521-rfc5903-initiator*)
                     *p521-rfc5903-sec1*))
(assert-event (equal (p521-sec1-decode *p521-rfc5903-sec1*)
                     *p521-rfc5903-initiator*))

(assert-event
 (and (not (p521-sec1-encode :infinity))
      (not (p521-sec1-decode '(0)))
      (not (p521-sec1-decode (cons 2 (cdr *p521-rfc5903-sec1*))))
      (not (p521-sec1-decode (butlast *p521-rfc5903-sec1* 1)))
      (not (p521-sec1-decode (cons 4 (cons 256 (cddr *p521-rfc5903-sec1*)))))
      (not (p521-sec1-decode
            (sec1-encode-affine (cons *p521-p* 0) *p521-coordinate-bytes*)))
      (not (p521-sec1-decode
            (sec1-encode-affine '(0 . 0) *p521-coordinate-bytes*)))))
