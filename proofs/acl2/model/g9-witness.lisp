; G9 symbolic provider records with public compact framing fixtures.
; Coordinates and cryptograms are opaque placeholders. No claim that
; these strings are valid EC points, signatures or cryptograms.
(in-package "ACL2")
(include-book "g9-enforce")
(defun g9-sample-point (s)
  (r2ps-read-jose-header
   (concatenate 'string "{\"kty\":\"EC\",\"crv\":\"" (car (g9-suite s))
                "\",\"x\":\"AQ\",\"y\":\"Ag\"}")))
(defun g9-sample-map (server device cak)
  (list "ctx" "client" :v1
    (list (list :ssk server "ssk" :server-sign)
          (list :sak server "sak" :server-agree)
          (list :csk device "csk" :client-sign)
          (list :cak cak "cak" :client-agree)
          (list :request-epk server "req" (g9-sample-point server))
          (list :response-epk cak "res" (g9-sample-point cak))
          (list :credential device "cred" :credential-key)
          (list :client-ephemeral server "ce" :ce)
          (list :server-ephemeral server "se" :se)
          (list :opaque server "opaque" :generation)
          (list :direct :a256gcm "sid" :session-key))))
(defconst *g9-mixed* (g9-sample-map :s384 :s256 :s384))
(defconst *g9-device* (g9-sample-map :s384 :s256 :s256))
(defconst *g9-primary* (g9-sample-map :s384 :s384 :s384))
(defconst *g9-optional* (g9-sample-map :s521 :s521 :s521))
(defun g9-wrap (text)
  (concatenate 'string (r2ps-base64url-encode text)
               "..AAAAAAAAAAAAAAAA.YQ.AAAAAAAAAAAAAAAAAAAAAA"))
(defconst *g9-first*
  (g9-wrap "{\"typ\":\"r2ps-1fa\",\"alg\":\"ECDH-ES\",\"enc\":\"A256GCM\",\"cty\":\"jose\",\"kid\":\"sak\",\"apu\":\"Y2xpZW50\",\"apv\":\"Y3R4\",\"epk\":{\"kty\":\"EC\",\"crv\":\"P-384\",\"x\":\"AQ\",\"y\":\"Ag\"}}"))
(defconst *g9-reply*
  (g9-wrap "{\"typ\":\"r2ps-1fa\",\"alg\":\"ECDH-ES\",\"enc\":\"A256GCM\",\"cty\":\"jose\",\"kid\":\"cak\",\"apu\":\"Y3R4\",\"apv\":\"Y2xpZW50\",\"epk\":{\"kty\":\"EC\",\"crv\":\"P-256\",\"x\":\"AQ\",\"y\":\"Ag\"}}"))
(defconst *g9-dir*
  (g9-wrap "{\"typ\":\"r2ps-2fa\",\"alg\":\"dir\",\"enc\":\"A256GCM\",\"cty\":\"jose\",\"kid\":\"sid\"}"))
(defun g9-sign-fixture (alg req)
  (concatenate 'string
    (r2ps-base64url-encode
     (concatenate 'string "{\"alg\":\"" alg
       (if req "\",\"typ\":\"r2ps-request+jws\",\"kid\":\"csk\"}"
         "\",\"typ\":\"r2ps-response+jws\",\"kid\":\"ssk\"}")))
    ".e30.AQ"))
(defun g9-example (p cfg outer alg)
  (g9-dispatch p cfg outer (g9-sign-fixture alg (g9-req p))
               (g9-prepare (g9-required p) p cfg)))
(defconst *g9-login* '(:rx1 :v1 :1fa :request :create :fido2 :complete))
(defconst *g9-public* '(:rx2 :v1 :1fa :request :public :none :none))
(defconst *g9-sign* '(:rx3 :v1 :2fa :request :sign :none :none))
(defthm g9-positive
  (and (g9-example *g9-login* *g9-mixed* *g9-first* "ES256")
       (g9-example *g9-login* *g9-primary* *g9-first* "ES384")
       (g9-example '(:rx4 :v1 :1fa :success :public :none :none)
                   *g9-device* *g9-reply* "ES384")
       (g9-example '(:rx5 :v1 :2fa :error :sign :none :none)
                   *g9-mixed* *g9-dir* "ES384")
       (g9-example '(:rx6 :v1 :1fa :request :create :opaque :complete)
                   *g9-device* *g9-first* "ES256")
       (g9-example '(:rx7 :v1 :2fa :request :update :fido2 :complete)
                   *g9-mixed* *g9-dir* "ES256")
       (g9-example '(:rx8 :v1 :1fa :request :register :opaque :complete)
                   *g9-primary* *g9-first* "ES384")
       (g9-example '(:rx9 :v1 :2fa :request :update :opaque :complete)
                   *g9-optional* *g9-dir* "ES512"))
  :rule-classes nil)
; Independently written rows, including a positive check of fixed roles.
(defconst *g9-actual*
  '(((:open :direct) :rx3 :v1 "ctx" "client" :a256gcm :session-key "sid"
     :oct nil (:dir :a256gcm 32 :protected-aad))
    ((:verify :csk) :rx3 :v1 "ctx" "client" :s256 :client-sign "csk"
     :ec "P-256" (:jws "ES256" :jwe-hash-sha256))))
(defthm g9-negative
  (let* ((p *g9-login*) (c *g9-mixed*)
         (rows (g9-prepare (g9-required p) p c))
         (bad (g9-sign-fixture "ES256" t))
         (ok (g9-sign-fixture "ES384" t)))
    (and (g9-dispatch *g9-sign* c *g9-dir* bad *g9-actual*)
         (g9-example *g9-public* *g9-primary* *g9-first* "ES384")
         (not (g9-example *g9-public* *g9-primary* *g9-first* "ES256"))
         (equal (g9-log *g9-public* *g9-primary* *g9-first* bad
                        (g9-prepare (g9-required *g9-public*) *g9-public* *g9-primary*))
                (g9-prepare (g9-outer-roles *g9-public*) *g9-public* *g9-primary*))
         (not (g9-dispatch p c *g9-first* bad (take 4 rows)))
         (not (g9-dispatch p c *g9-first* ok rows))
         (not (g9-dispatch p c *g9-first* bad
                  (update-nth 4 (update-nth 5 :s521 (nth 4 rows)) rows)))
         (not (g9-dispatch p c *g9-first* bad
                  (update-nth 5 (update-nth 10 :unchecked (nth 5 rows)) rows)))
         (not (g9-dispatch p c *g9-first* bad
                  (update-nth 0 (update-nth 2 :v0 (car rows)) rows)))
         (not (g9-example p c *g9-dir* "ES256"))))
  :rule-classes nil)
