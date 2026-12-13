; W4.3 provisional G8a. These are ideal verified evidence terms.
; No context field is added to the 2FA header, nonce, body or digest.
; Key references in these terms are provider results, not wire fields.
(in-package "ACL2")
(include-book "ctx-address")
(include-book "ctx-keys")

(defund cx-header (m req c x sid epk)
  (if (eq m :1fa)
      (list :r2ps-1fa :ecdh-es :a256gcm :jose epk
            (cx-kid (if req :sak :cak) x) (cx-party req c x))
    (list :r2ps-2fa :dir :a256gcm :jose sid)))
(defund cx-digest (m c x sid epk)
  (list :hash (cx-header m t c x sid epk)))
(defthm cx-equal-direct-digest
  (equal (cx-digest :2fa c x sid epk)
         (cx-digest :2fa d y sid other))
  :hints (("Goal" :in-theory (enable cx-digest cx-header)))
  :rule-classes nil)
(defthm cx-first-address
  (implies (and (cx-idp c) (cx-idp d) (cx-idp x) (cx-idp y)
                (equal (cx-header :1fa req c x sid epk)
                       (cx-header :1fa req d y id other)))
           (and (equal c d) (equal x y) (equal epk other)))
  :hints (("Goal" :use cx-party-binding :in-theory (enable cx-header)))
  :rule-classes nil)

; Authenticate both the selected outer opening key and the verified
; signing key. Direction comes from the signed request/response type.
; Only requests carry jwe_hash. A response is correlated by local state.
(defund cx-channel (m req c x f run epk)
  (if (eq m :1fa)
      (list :ecdh-es (cx-agreement req c x) epk (cx-info req c x))
    (list :dir (cx-cek c x f run))))
(defund cx-inner (m kind c x sid epk nonce data)
  (let ((req (eq kind :request)))
    (list :verified (cx-signing req c x) :es256
          (if req :r2ps-request+jws :r2ps-response+jws)
          kind nonce data (and req (cx-digest m c x sid epk)))))
(defund cx-envelope (m kind c x sid f run epk nonce data)
  (let ((req (eq kind :request)))
    (list (cx-header m req c x sid epk)
          (cx-channel m req c x f run epk)
          (cx-inner m kind c x sid epk nonce data))))

; Both checks give separation independently under disjoint actual keys.
(defthm cx-channel-scoped
  (implies (equal (cx-channel m req c x f run epk)
                  (cx-channel mode dir d y g other public))
           (equal c d))
  :hints (("Goal" :use (cx-agreement-scoped cx-cek-scoped)
           :in-theory (enable cx-channel)))
  :rule-classes nil)
(defthm cx-inner-scoped
  (implies (equal (cx-inner m kind c x sid epk nonce data)
                  (cx-inner mode k d y id public n body))
           (and (equal c d) (equal kind k) (equal nonce n) (equal data body)))
  :hints (("Goal" :use ((:instance cx-signing-scoped
                          (req (eq kind :request)) (dir (eq k :request))))
           :in-theory (enable cx-inner)))
  :rule-classes nil)
(defthm cx-envelope-components
  (equal (cx-envelope m kind c x sid f run epk nonce data)
         (list (cx-header m (eq kind :request) c x sid epk)
               (cx-channel m (eq kind :request) c x f run epk)
               (cx-inner m kind c x sid epk nonce data)))
  :hints (("Goal" :in-theory (enable cx-envelope)))
  :rule-classes nil)
(defthm cx-envelope-scoped
  (implies (equal (cx-envelope m kind c x sid f run epk nonce data)
                  (cx-envelope mode k d y id g other public n body))
           (equal c d))
  :hints (("Goal" :use ((:instance cx-channel-scoped
                          (req (eq kind :request)) (dir (eq k :request))))
           :in-theory (enable cx-envelope)))
  :rule-classes nil)
