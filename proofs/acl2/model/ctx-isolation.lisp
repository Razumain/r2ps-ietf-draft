; W4.3 provisional G8. Decisions depend only on receiver-local state.
(in-package "ACL2")
(include-book "ctx-receiver")

(defthm cx-local-decisions
  (implies (equal (cx-project c db) (cx-project c alt))
           (and (equal (cx-receive c x m kind sid f run epk nonce data packet db)
                       (cx-receive c x m kind sid f run epk nonce data packet alt))
                (equal (cx-establish c x sid f run proof db)
                       (cx-establish c x sid f run proof alt))
                (equal (cx-change c x sid f run proof db)
                       (cx-change c x sid f run proof alt))))
  :hints (("Goal" :in-theory (enable cx-ready cx-read cx-live cx-exchange
                                     cx-receive cx-establish cx-change)))
  :rule-classes nil)
(defthm cx-g8-decisions-interleaved
  (let ((all (cx-apply batch db)) (own (cx-apply (cx-keep c batch) db)))
    (and (equal (cx-receive c x m kind sid f run epk nonce data packet all)
                (cx-receive c x m kind sid f run epk nonce data packet own))
         (equal (cx-establish c x sid f run proof all)
                (cx-establish c x sid f run proof own))
         (equal (cx-change c x sid f run proof all)
                (cx-change c x sid f run proof own))))
  :hints (("Goal" :use ((:instance cx-local-decisions
                          (db (cx-apply batch db))
                          (alt (cx-apply (cx-keep c batch) db)))
                        (:instance cx-interleave (d c)))))
  :rule-classes nil)

; Connect verified fields back to ordered party octets and actual KDF
; input. Verified envelopes use a fixed authenticated request direction.
(defthm cx-g8-first-evidence
  (implies (cx-receive c x :1fa kind sid f run epk nonce data packet db)
           (let* ((req (eq kind :request)) (pair (nth 6 (car packet)))
                  (info (nth 3 (cadr packet))))
             (and (equal (r2ps-base64url-decode (car pair)) (mv t (if req x c)))
                  (equal (r2ps-base64url-decode (cadr pair)) (mv t (if req c x)))
                  (equal (r2ps-parse-jose-info info 32)
                         (mv t (list *cx-alg* (cx-octets (if req x c))
                                     (cx-octets (if req c x)))))
                  (equal (cadr (cadr packet)) (cx-agreement req c x))
                  (equal (cadr (caddr packet)) (cx-signing req c x)))))
  :hints (("Goal" :use ((:instance cx-party-decoded (req (eq kind :request)))
                        (:instance cx-info-recover (req (eq kind :request))))
           :in-theory (enable cx-receive cx-exchange cx-ready
                              cx-envelope cx-header cx-channel cx-inner)))
  :rule-classes nil)
(defthm cx-g8-direct-evidence
  (implies (cx-receive c x :2fa kind sid f run epk nonce data packet db)
           (and (equal (nth 4 (car packet)) sid)
                (equal (cadr (cadr packet))
                       (nth 5 (cx-read c (cx-cell :session sid) db)))
                (equal (cadr (caddr packet)) (cx-signing (eq kind :request) c x))
                (implies (eq kind :request)
                         (equal (nth 7 (caddr packet)) (list :hash (car packet))))))
  :hints (("Goal" :use ((:instance cx-accept-lookups (m :2fa)))
           :in-theory (enable cx-envelope cx-header cx-channel cx-inner
                              cx-digest cx-record)))
  :rule-classes nil)
