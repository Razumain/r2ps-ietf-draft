; Real constructors and their W4.7 representations. The ceremony
; authenticates the agreement. Public points alone give no such evidence.
(in-package "ACL2")
(include-book "dy-fido")
(include-book "fido/contracts")
(include-book "response/envelope")

(defun mi-auth-input (ch)
  (dy-row (dy-public-label (list :authenticator-data (fi-rp-hash) t t))
          (dy-hash :sha256 (dy-public-label (list :webauthn.get ch (fi-origin))))))
(defun mi-signer (c) (dy-opaque :credential-sign (fi-credential c)))
(defthm mi-verified-signature
  (implies (fi-verify c ch a)
           (and (equal (dy-fi-assertion a)
                       (dy-fi-assertion (fi-assertion c ch nil)))
                (equal (dy-verify (dy-fi-signed (nth 8 a)) (mi-signer c))
                       (list :ok (mi-auth-input ch)))
                (fi-support c ch (fi-auth a))))
  :hints (("Goal" :use fi-verify-fields :in-theory (enable fi-assertion)))
  :rule-classes nil)
(defthm mi-token-open
  (implies (fi-token-ok c ch iat tok)
           (equal (dy-unseal (dy-fi-token tok) k :ideal :challenge-state)
                  (and (equal k (dy-opaque :server-key :fi-token-key))
                       (list :ok (dy-row (dy-public-label ch)
                                         (dy-opaque :protected-state
                                                    (list iat c :ctx)))))))
  :hints (("Goal" :use ((:instance fi-token-ok-fields (token tok)))))
  :rule-classes nil)
(defthm mi-ka-points
  (implies (fi-ka-ok c ch run sid agreement)
           (and (equal (dy-fi-points agreement)
                       (dy-row (dy-public-label (fi-ephemeral :client c ch run))
                               (dy-public-label (fi-ephemeral :server c ch run))))
                (equal (dy-fi-cek agreement suite nonce info)
                       (dy-hkdf suite :fido-session
                                (dy-opaque :agreement-result (fi-ka c ch run sid))
                                nonce info))))
  :hints (("Goal" :in-theory (enable fi-ka-ok fi-ka)))
  :rule-classes nil)
(defthm mi-ka-binding
  (equal (equal (dy-fi-cek (fi-ka c ch run sid) suite nonce info)
                (dy-fi-cek (fi-ka who challenge r session) suite nonce info))
         (and (equal c who) (equal ch challenge)
              (equal run r) (equal sid session)))
  :hints (("Goal" :in-theory (enable fi-ka))))

(defun mi-rkey (a)
  (ra-wrap-key (ra-field 0 a) (ra-field 2 a) (ra-field 3 a) (ra-field 6 a)))
(defthm mi-response-operations
  (and (equal (ra-wire fix a iv)
              (dy-seal (mi-rkey a) iv (ra-field 6 a)
                       (dy-sign (ra-ssk (ra-field 0 a)) (ra-input fix a))))
       (equal (dy-unseal (ra-wire fix a iv) key iv header)
              (and (equal key (mi-rkey a)) (equal header (ra-field 6 a))
                   (list :ok (ra-jws fix a))))
       (equal (dy-verify (ra-jws fix a) signer)
              (and (equal signer (ra-ssk (ra-field 0 a)))
                   (list :ok (ra-input fix a)))))
  :hints (("Goal" :in-theory (enable ra-wire)))
  :rule-classes nil)
; A public hash at the ideal segment boundary. The native signed
; payload is one opaque atom in the deduction language.
(defun mi-digest (h) (dy-hash :sha256 (dy-public-label (cadr (ra-digest h)))))
(defthm mi-digest-reflects
  (iff (equal (mi-digest h) (mi-digest k))
       (equal (ra-digest h) (ra-digest k))))
(defthm mi-digest-public
  (derivable-p (mi-digest h) f)
  :hints (("Goal" :use ((:instance dy-compose-rule (x (mi-digest h)))
                         (:instance dy-metadata (x (cadr (ra-digest h))))
                         (:instance dy-metadata (x :unit)))
           :in-theory (e/d (ds-op) (derivable-p dy-compose-rule dy-metadata)))))
(defthm mi-signature-source
  (implies (and (derivable-p (dy-sign k x) f) (not (derivable-p k f)))
           (member-equal (dy-sign k x) (dy-close f f)))
  :hints (("Goal" :expand (dy-synth (list :sig k x) (dy-close f f))
           :in-theory (enable ds-op dy-dhp)))
  :rule-classes nil)
