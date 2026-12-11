(in-package "ACL2")

; SEC 2 v2.0 (2010), Sections 2.5.1 and 2.6.1.
; https://www.secg.org/sec2-v2.pdf
; The corresponding NIST names appear in SP 800-186, referenced by FIPS 186-5.
; https://doi.org/10.6028/NIST.SP.800-186

(defconst *p384-p*
  #xfffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffeffffffff0000000000000000ffffffff)
(defconst *p384-a* (- *p384-p* 3))
(defconst *p384-b*
  #xb3312fa7e23ee7e4988e056be3f82d19181d9c6efe8141120314088f5013875ac656398d8a2ed19d2a85c8edd3ec2aef)
(defconst *p384-g*
  (cons #xaa87ca22be8b05378eb1c71ef320ad746e1d3b628ba79b9859f741e082542a385502f25dbf55296c3a545e3872760ab7
        #x3617de4a96262c6f5d9e98bf9292dc29f8f41dbd289a147ce9da3113b5f0b8c00a60b1ce1d7e819d7a431d7c90ea0e5f))
(defconst *p384-n*
  #xffffffffffffffffffffffffffffffffffffffffffffffffc7634d81f4372ddf581a0db248b0a77aecec196accc52973)
(defconst *p384-h* 1)
(defconst *p384-coordinate-bytes* 48)

(defconst *p521-p*
  #x01ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff)
(defconst *p521-a* (- *p521-p* 3))
(defconst *p521-b*
  #x0051953eb9618e1c9a1f929a21a0b68540eea2da725b99b315f3b8b489918ef109e156193951ec7e937b1652c0bd3bb1bf073573df883d2c34f1ef451fd46b503f00)
(defconst *p521-g*
  (cons #x00c6858e06b70404e9cd9e3ecb662395b4429c648139053fb521f828af606b4d3dbaa14b5e77efe75928fe1dc127a2ffa8de3348b3c1856a429bf97e7e31c2e5bd66
        #x011839296a789a3bc0045c8a5fb42c7d1bd998f54449579b446817afbd17273e662c97ee72995ef42640c550b9013fad0761353c7086a272c24088be94769fd16650))
(defconst *p521-n*
  #x01fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffa51868783bf2f966b7fcc0148f709a5d03bb5c9b8899c47aebb6fb71e91386409)
(defconst *p521-h* 1)
(defconst *p521-coordinate-bytes* 66)
