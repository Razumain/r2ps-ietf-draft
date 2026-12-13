; Additional observations for UNSUPPORTED rows. A successful role
; check alone cannot witness the pending-entry transition of the client.
(in-package "ACL2")
(include-book "route")
(include-book "session")
(defun w17-profile (mixed)
  (let* ((cfg (if mixed *g9-mixed* *g9-primary*))
         (row (list :response-epk :s384 "res"
                    (r2ps-read-jose-header
                     "{\"kty\":\"EC\",\"crv\":\"P-384\",\"x\":\"Aw\",\"y\":\"BA\"}"))))
    (update-nth 3 (update-nth 5 row (cadddr cfg)) cfg)))
(defconst *w17-outer-response*
  (g9-wrap "{\"typ\":\"r2ps-1fa\",\"alg\":\"ECDH-ES\",\"enc\":\"A256GCM\",\"cty\":\"jose\",\"kid\":\"cak\",\"apu\":\"Y3R4\",\"apv\":\"Y2xpZW50\",\"epk\":{\"kty\":\"EC\",\"crv\":\"P-384\",\"x\":\"Aw\",\"y\":\"BA\"}}"))
(defun w17-profile-pair (mixed kind)
  (let* ((cfg (w17-profile mixed))
         (req (w17-packet :public0 :public))
         (rep (list :response0 :v1 :1fa kind :public :none :none))
         (client (if mixed :s256 :s384))
         (send (g9-receipt req cfg *g9-first*
                           (g9-sign-fixture (if mixed "ES256" "ES384") t)
                           (g9-prepare (g9-required req) req cfg)))
         (reply (g9-receipt rep cfg *w17-outer-response*
                            (g9-sign-fixture "ES384" nil)
                            (g9-prepare (g9-required rep) rep cfg))))
    (and (g9-map-ok cfg)
         (equal (g9-selected :credential cfg) client)
         (not (equal (g9-key :response-epk cfg) (g9-key :request-epk cfg)))
         (nth 6 send) (nth 6 reply)
         (equal (len (nth 5 send)) 4) (equal (len (nth 5 reply)) 4)
         (equal (nth 5 (car (nth 5 send))) :s384)
         (equal (nth 5 (car (nth 5 reply))) :s384)
         (equal (nth 5 (nth 3 (nth 5 send))) client)
         (equal (nth 5 (nth 3 (nth 5 reply))) :s384))))
(defthm w17-role-projection
  (and (w17-profile-pair t :success) (w17-profile-pair t :error)
       (w17-profile-pair nil :success) (w17-profile-pair nil :error))
  :rule-classes nil)
(defthm w17-terminal-projection
  (let* ((id :end) (q (w17-q id)) (s (w17-open-state id))
         (e (list :revoke (car q) (list :revocation-authorized (car q))))
         (after (g7-step q e 100 s)))
    (and (w17-open-ok id) (g7-revoke-p q e)
         (not (g7-revoked s)) (g7-revoked after)
         (not (g7-work after)) (w17-unchanged id (list e))
         (equal (g7-step q (car (w17-service-open q)) 100 after) after)))
  :rule-classes nil)
(defthm w17-automatic-profile-absent
  (let* ((s (w17-subject :auto)) (locked (w17-two s)))
    (and (w17-setup :auto) (w17-account-ok s locked)
         (not (oa-nk-permits '(:reopen-auto 0 0 :authorized) locked *w17-limits*))))
  :rule-classes nil)
