; W4.3 provisional G8. Authenticated provisioning, ideal C2-C6 references.
; A reference names actual verification or opening material. A local
; kid is only a selector and can repeat freely in another configuration.
(in-package "ACL2")
(include-book "../spike/channel")
(defun cx-role-suite (role)
  (case role
    ((:csk :ssk) :es256)
    ((:cak :sak) :ecdh-es)
    (:credential :registered-assertion)
    (:opaque :opaque-profile)
    (:session :a256gcm)))
(defun cx-kid (role x)
  (list role (if (member-eq role '(:ssk :sak)) :server x)))
(defund cx-ref (c role x)
  (list :key-ref c (cx-kid role x) (cx-role-suite role)))
(defthm cx-key-separation
  (implies (equal (cx-ref c a x) (cx-ref d b y))
           (and (equal c d) (equal a b)
                (equal (cx-role-suite a) (cx-role-suite b))))
  :hints (("Goal" :in-theory (enable cx-ref)))
  :rule-classes nil)
(defund cx-signing (req c x) (cx-ref c (if req :csk :ssk) x))
(defund cx-agreement (req c x) (cx-ref c (if req :sak :cak) x))
(defthm cx-signing-scoped
  (implies (equal (cx-signing req c x) (cx-signing dir d y))
           (and (equal c d) (iff req dir)
                (implies req (equal x y))))
  :hints (("Goal" :in-theory (enable cx-signing cx-ref)))
  :rule-classes nil)
(defthm cx-agreement-scoped
  (implies (equal (cx-agreement req c x) (cx-agreement dir d y))
           (and (equal c d) (iff req dir)
                (implies (not req) (equal x y))))
  :hints (("Goal" :in-theory (enable cx-agreement cx-ref)))
  :rule-classes nil)

; C5/C6 supply a verified factor completion for a local registration.
; The session CEK is an ideal output for that exchange. Sid selects the
; record but does not serve as the key or as input entropy.
(defun cx-factorp (f) (or (eq f :opaque) (eq f :fido2)))
(defund cx-factor (c x f run)
  (list :completed (cx-ref c (if (eq f :opaque) :opaque :credential) x)
        (cx-signing t c x) (cx-signing nil c x) f run))
(defund cx-cek (c x f run)
  (mi-cek (list :context-session (cx-factor c x f run) (cx-role-suite :session))))
(defund cx-record (c x sid f run)
  (list :live x sid f run (cx-cek c x f run)))
(defthm cx-factor-scoped
  (implies (equal (cx-factor c x f run) (cx-factor d y g other))
           (and (equal c d) (equal x y) (equal f g) (equal run other)))
  :hints (("Goal" :in-theory (enable cx-factor cx-signing cx-ref)))
  :rule-classes nil)
(defthm cx-cek-scoped
  (implies (equal (cx-cek c x f run) (cx-cek d y g other))
           (and (equal c d) (equal x y) (equal f g) (equal run other)))
  :hints (("Goal" :use cx-factor-scoped :in-theory (enable cx-cek)))
  :rule-classes nil)
(defthm cx-session-scoped
  (implies (equal (cx-record c x sid f run) (cx-record d y id g other))
           (and (equal c d) (equal x y) (equal sid id)
                (equal f g) (equal run other)))
  :hints (("Goal" :use cx-cek-scoped :in-theory (enable cx-record)))
  :rule-classes nil)
