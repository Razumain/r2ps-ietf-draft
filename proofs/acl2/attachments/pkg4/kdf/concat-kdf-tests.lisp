;; RFC 7518 (May 2015), Appendix C.
;; https://www.rfc-editor.org/rfc/rfc7518#appendix-C
;; The published key is A128GCM. Z is the supplied ECDH-ES result.

(in-package "ACL2")

(include-book "concat-kdf")

(defconst *r2ps-rfc7518-appendix-c-z*
  '(158 86 217 29 129 113 53 211 114 131 66 131 191 132 38 156
    251 49 110 163 218 128 106 72 246 218 167 121 140 254 144 196))

(defconst *r2ps-rfc7518-appendix-c-algorithm-id* '(65 49 50 56 71 67 77))
(defconst *r2ps-rfc7518-appendix-c-party-u* '(65 108 105 99 101))
(defconst *r2ps-rfc7518-appendix-c-party-v* '(66 111 98))

(defthm r2ps-rfc7518-appendix-c-other-info
  (equal (r2ps-jose-concat-other-info *r2ps-rfc7518-appendix-c-algorithm-id*
                                     *r2ps-rfc7518-appendix-c-party-u*
                                     *r2ps-rfc7518-appendix-c-party-v*
                                     16)
         '(0 0 0 7 65 49 50 56 71 67 77 0 0 0 5 65 108 105
           99 101 0 0 0 3 66 111 98 0 0 0 128))
  :rule-classes nil)

(defthm r2ps-rfc7518-appendix-c-hash-input
  (equal (r2ps-jose-concat-hash-input *r2ps-rfc7518-appendix-c-z*
                                     *r2ps-rfc7518-appendix-c-algorithm-id*
                                     *r2ps-rfc7518-appendix-c-party-u*
                                     *r2ps-rfc7518-appendix-c-party-v*
                                     16)
         '(0 0 0 1
           158 86 217 29 129 113 53 211 114 131 66 131 191 132 38
           156 251 49 110 163 218 128 106 72 246 218 167 121 140 254 144 196
           0 0 0 7 65 49 50 56 71 67 77 0 0 0 5 65 108 105 99
           101 0 0 0 3 66 111 98 0 0 0 128))
  :rule-classes nil)

(defthm r2ps-rfc7518-appendix-c-derived-key
  (equal (r2ps-jose-concat-kdf *r2ps-rfc7518-appendix-c-z*
                              *r2ps-rfc7518-appendix-c-algorithm-id*
                              *r2ps-rfc7518-appendix-c-party-u*
                              *r2ps-rfc7518-appendix-c-party-v*
                              16)
         '(86 170 141 234 248 35 109 32 92 34 40 205 113 167 16 26))
  :rule-classes nil)

;; A separate profile check uses no party headers. SuppPubInfo carries
;; 256 bits, while the result is 32 octets.
(defthm r2ps-jose-a256gcm-profile-vector
  (and (equal (r2ps-jose-concat-other-info *r2ps-jose-a256gcm-algorithm-id* nil nil 32)
              '(0 0 0 7 65 50 53 54 71 67 77 0 0 0 0 0 0 0 0 0 0 1 0))
       (equal (len (r2ps-jose-a256gcm-key *r2ps-rfc7518-appendix-c-z* nil nil))
              32))
  :rule-classes nil)

(defthm r2ps-jose-concat-kdf-rejection-vectors
  (and (not (r2ps-jose-a256gcm-key nil nil nil))
       (not (r2ps-jose-a256gcm-key '(256) nil nil))
       (not (r2ps-jose-a256gcm-key *r2ps-rfc7518-appendix-c-z* '(256) nil))
       (not (r2ps-jose-concat-kdf *r2ps-rfc7518-appendix-c-z*
                                 *r2ps-jose-a256gcm-algorithm-id*
                                 nil nil 0))
       (not (r2ps-jose-concat-kdf *r2ps-rfc7518-appendix-c-z*
                                 *r2ps-jose-a256gcm-algorithm-id*
                                 nil nil 33)))
  :rule-classes nil)
