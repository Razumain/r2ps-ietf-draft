; Receipt-specific expected operations. Trusted handles are scoped by
; (context, client, configuration revision, receipt). No key bytes.
(in-package "ACL2")
(include-book "g9-map")
(defun g9-peer (r)
  (case r
    (:sak :request-epk) (:cak :response-epk)
    (:request-epk :sak) (:response-epk :cak)
    (:client-ephemeral :server-ephemeral) (:server-ephemeral :client-ephemeral)))
(defun g9-opaque-profile (params cfg)
  (list :opaque-3dh (nth 5 params) :modeoprf (car params)
        :compressed :validated :serialized-group
        (list :hkdf :hmac (nth 2 params))
        (list :argon2id 19 :zero-salt-16 65536 3 4
              (if (eq (nth 2 params) :sha384) 48 64) :empty-secret :empty-ad)
        (list :lp "R2PS-1.0-opaque" (g9-selected :opaque cfg) (car cfg))))
(defund g9-operation (slot p cfg)
  (let* ((stage (car slot)) (r (cadr slot))
         (suite (g9-selected r cfg)) (params (g9-suite suite))
         (h (nth 2 params)) (width (nth 3 params)))
    (case stage
      (:transport-ka (list :ecdh-es (g9-key (g9-peer r) cfg)
                           :point-validated :finite width :concat-kdf :sha256
                           :ordered-party-octets :a256gcm 32))
      (:open (list (if (g9-direct p) :dir :ecdh-es) :a256gcm 32 :protected-aad))
      (:verify (list :jws (cadr params) (if (g9-req p) :jwe-hash-sha256 :response)))
      ((:assertion :registration) (list :webauthn :ecdsa h :validated))
      (:factor-ka (list :ecdh (g9-key (g9-peer r) cfg)
                        :point-validated :finite :padded-x width))
      (:device (list :hash-to-curve (nth 4 params) "R2PS-1.0-DE-PWD-"
                     :padded-x width :hkdf h :zero-salt-hash-width))
      ((:opaque-check :opaque-record) (g9-opaque-profile params cfg))
      (:derive
       (if (eq r :opaque)
           (list :hkdf h :opaque-session-input :decoded-finalize-nonce 32
                 :lp "R2PS-1.0-opaque-cek" (g9-opaque-profile params cfg)
                 :client-identity :server-identity :session-id)
         (list :hkdf h :ecdh-x width :decoded-finalize-nonce 32
               "r2ps-2fa_authentication-fido2" :lp-transcript h
               :mode :context :client :session :client-point :server-point
               :task-presence :assertion-signature))))))
; An actual row comes from the operation observer, independently of
; the protected fields. This is the expected row against which it is checked.
(defund g9-expected (slot p cfg)
  (let* ((r (cadr slot)) (s (g9-selected r cfg)))
    (list slot (car p) (cadr p) (car cfg) (cadr cfg)
          s (g9-key r cfg) (g9-kid r cfg)
          (if (eq r :direct) :oct :ec) (car (g9-suite s))
          (g9-operation slot p cfg))))
(defun g9-prepare (slots p cfg)
  (if (atom slots) nil
    (cons (g9-expected (car slots) p cfg) (g9-prepare (cdr slots) p cfg))))
(defthm g9-stage-details
  (implies (equal actual (g9-expected slot p cfg))
           (let ((r (cadr slot)))
             (and (equal (car actual) slot)
                  (equal (cadr actual) (car p))
                  (equal (caddr actual) (cadr p))
                  (equal (nth 5 actual) (g9-selected r cfg))
                  (equal (nth 6 actual) (g9-key r cfg))
                  (equal (nth 7 actual) (g9-kid r cfg))
                  (equal (nth 8 actual) (if (eq r :direct) :oct :ec))
                  (equal (nth 9 actual) (car (g9-suite (g9-selected r cfg))))
                  (equal (nth 10 actual) (g9-operation slot p cfg)))))
  :hints (("Goal" :in-theory (e/d (g9-expected) (g9-key g9-kid g9-selected g9-suite))))
  :rule-classes nil)
