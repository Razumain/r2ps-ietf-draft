; W7.4 G4b. One earlier honest response occurrence is supplied by the
; environment. Compute both the server answer and the client answer.
; Neither the L1 trace predicates nor agreement of the two answers is
; an assumption. No claim about the existence of the earlier row.
(in-package "ACL2")
(include-book "reply-local")
(include-book "core")

(defund r4-server (row)
  (declare (xargs :guard t))
  (and (r-real row)
       (r-enter (h-get :pre row) (h-get :req row) (h-get :now row))
       (stringp (h-get :reply row))))

(defund r4-server-inner (row)
  (declare (xargs :guard t))
  (let* ((st (h-get :pre row)) (req (h-get :req row))
         (header (h-t-response-header st req (h-get :obs row))))
    (h-t-response-inner st header (h-get :nonce req)
                        (h-get :now row) (h-get :body (h-get :plan row)))))

(local
 (defthm r4-step-output
   (let* ((row (r-step st wire now obs)) (req (h-read st wire now obs)))
     (and (equal (h-get :req row) req)
          (implies (r-enter st req now)
                   (equal (h-get :reply row)
                          (h-reply st req now obs (h-get :plan row))))))
   :hints (("Goal" :in-theory (enable h-map h-get r-step r-enter h-handle
                                      h-handle-as h-process wp-at)))
   :rule-classes nil))

(local
 (defthm r4-row-output
   (let* ((st (h-get :pre row)) (req (h-get :req row))
          (now (h-get :now row)) (obs (h-get :obs row)))
     (implies (r4-server row)
              (and (equal req (h-read st (h-get :wire row) now obs))
                   (equal (h-get :reply row)
                          (h-reply st req now obs (h-get :plan row))))))
   :hints (("Goal"
            :use (:instance r4-step-output (st (h-get :pre row)) (wire (h-get :wire row))
                            (now (h-get :now row)) (obs (h-get :obs row)))
            :in-theory (enable r4-server r-real)))
   :rule-classes nil))

(local
 (defthm r4-row-send
   (let* ((st (h-get :pre row)) (req (h-get :req row))
          (body (h-get :body (h-get :plan row))))
     (implies (r4-server row)
              (and (h-reply-schema st req body)
                   (equal (h-get :reply row)
                          (h-send st req (h-get :now row) (h-get :obs row) body)))))
   :hints (("Goal" :in-theory (enable r4-server)
            :use (r4-row-output
                  (:instance h-reply-boundary (st (h-get :pre row)) (req (h-get :req row))
                             (now (h-get :now row)) (obs (h-get :obs row))
                             (plan (h-get :plan row))))))
   :rule-classes nil))

(defthm r4-emission-checked
  (let* ((st (h-get :pre row)) (req (h-get :req row))
         (now (h-get :now row)) (obs (h-get :obs row))
         (wire (h-get :reply row)) (inner (r4-server-inner row))
         (msg (wp-payload inner)) (body (h-get :body (h-get :plan row))))
    (implies (r4-server row)
             (and (equal req (h-read st (h-get :wire row) now obs))
                  (h-reply-schema st req body)
                  (equal wire (h-send st req now obs body))
                  (h-t-transmitted-p st req wire inner now body)
                  (not (wp-get "type" msg))
                  (equal (wp-get "nonce" msg) (h-get :nonce req))
                  (equal (wp-get "iat" msg) now)
                  (equal (wp-get "data" msg) (r2ps-read-json body))
                  (equal (wp-get "jwe_hash" msg) (r2ps-jwe-hash wire)))))
  :hints (("Goal" :in-theory (enable r4-server r4-server-inner)
           :use (r4-row-output r4-row-send
                 (:instance h-send-checked (st (h-get :pre row)) (req (h-get :req row))
                            (now (h-get :now row)) (obs (h-get :obs row))
                            (data-text (h-get :body (h-get :plan row))))
                 (:instance h-send-projections (st (h-get :pre row)) (req (h-get :req row))
                            (now (h-get :now row)) (obs (h-get :obs row))
                            (data-text (h-get :body (h-get :plan row)))))))
  :rule-classes nil)

; C2 is specialized to the two exact compact JWS signing segments at
; the verified and emitted occurrences. Neither signature bytes nor
; envelope identity is required. Segment equality implies equality of
; the signing input and the actual parser's output.
(defund r4-c2 (row x)
  (declare (xargs :guard t))
  (let ((a (r2ps-compact-parse :jws (r4-server-inner row)))
        (b (r2ps-compact-parse :jws (h-get :inner x))))
    (and (consp a) (consp b)
         (equal (wp-at 0 a) (wp-at 0 b))
         (equal (wp-at 1 a) (wp-at 1 b)))))

(local
 (defthm r4-second-part
   (equal (nth 1 parts) (cadr parts))
   :hints (("Goal" :expand ((nth 1 parts))))))

(defthm r4-c2-octets
  (let ((a (r4-server-inner row)) (b (h-get :inner x)))
    (implies (r4-c2 row x)
             (and (equal (r2ps-jws-signing-input a) (r2ps-jws-signing-input b))
                  (equal (wp-payload a) (wp-payload b)))))
  :hints (("Goal" :in-theory (enable r4-c2 r2ps-jws-signing-input wp-at
                                     wp-payload wp-payload-text)))
  :rule-classes nil)

; C1 only at this pair of wires. Hash equality must still follow from
; both checked boundaries and the JWS signing segments.
(defund r4-c1 (row x)
  (declare (xargs :guard t))
  (let ((a (h-get :reply row)) (b (h-get :reply x)))
    (and (stringp a) (implies (equal (r2ps-jwe-hash a) (ci-bind-exec b))
                              (equal (r4-protected a) (r4-protected b))))))

; The concrete conclusion is independent of L1 representability. In
; particular it also covers successful FIDO2 agreement. The two
; observed replies need not have identical IVs or ciphertext.
(defthm r4-exact-reply
  (let* ((x (r4-delivery f n prior reply now)) (msg (wp-payload (h-get :inner x))))
    (implies (and x (r4-server row) (r4-c2 row x) (r4-c1 row x))
             (and (equal (wp-dir (r4-cfg x)) :response)
                  (equal (h-get :nonce (h-get :req row)) (wp-echo (r4-cfg x)))
                  (equal (wp-get "iat" msg) (h-get :now row))
                  (equal (r4-protected (h-get :reply row)) (r4-protected reply))
                  (equal (r4-data (h-get :inner x))
                         (r2ps-read-json (h-get :body (h-get :plan row)))))))
  :hints (("Goal"
           :use (r4-emission-checked r4-delivery-evidence r4-client-schema
                 (:instance wp-alpha-payload (outer reply)
                            (cfg (r4-cfg (r4-delivery f n prior reply now)))
                            (inner (h-get :inner (r4-delivery f n prior reply now))))
                 (:instance r4-c2-octets (x (r4-delivery f n prior reply now))))
           :in-theory (enable r4-c1 r4-data)))
  :rule-classes nil)

; Restrict to one configured authority, registration and compatible
; route. In particular no uniqueness of a historical send follows
; from the signed response nonce. 2FA additionally aligns the session.
(defund r4-scope (row x)
  (declare (xargs :guard t))
  (let* ((st (h-get :pre row)) (req (h-get :req row)) (cfg (r4-cfg x))
         (reg (h-row :regs *ci-client* st)))
    (and (equal (h-get :ctx st) *ci-context*)
         (equal (h-get :ssk-id st) "ssk")
         (equal (ci-j-public-exec :ssk "ES384" (h-get :ssk st)) *ci-ssk*)
         (equal (h-get :csk-id reg) "csk") (equal (h-get :csk reg) *ci-csk*)
         (equal (h-get :cak-id reg) "cak")
         (equal (h-get :cak reg) (ci-a-public :s384 #x1d))
         (equal (h-get :client req) *ci-client*)
         (equal (h-get :mode req) (wp-mode cfg))
         (equal (h-get :sid req) (r4-sid x))
         (equal (h-get :svc req) (wp-svc cfg))
         (equal (h-get :phase req) (wp-phase cfg))
         (equal (h-get :mech req) (wp-mech cfg))
         (natp (h-get :iat req))
         (r4-iv (h-get :reply row)))))

(defund r4-emitted (row)
  (declare (xargs :guard t))
  (r4-answer (h-get :sid (h-get :req row)) (h-get :reply row) (r4-server-inner row)))

(defthm r4-agreement
  (let* ((x (r4-delivery f n prior reply now)) (req (h-get :req row)))
    (implies (and x (r4-fragment x) (r4-server row)
                  (r4-scope row x) (r4-c2 row x) (r4-c1 row x))
             (and (equal (h-get :nonce req) (wp-echo (r4-cfg x)))
                  (equal (r4-protected (h-get :reply row)) (r4-protected reply))
                  (equal (r4-data (h-get :inner x))
                         (r2ps-read-json (h-get :body (h-get :plan row))))
                  (equal (r4-emitted row) (r4-delivered x)))))
  :hints (("Goal" :use (r4-exact-reply r4-delivery-evidence
                        (:instance r4-c2-octets (x (r4-delivery f n prior reply now))))
           :in-theory (enable r4-c1 r4-scope r4-emitted r4-delivered r4-answer r4-data)))
  :rule-classes nil)

; Independent constructions of the abstract server and client events.
(defund r4-server-request (row x)
  (declare (xargs :guard t))
  (let ((req (h-get :req row)))
    (r4-q (h-get :sid req) (h-get :iat req)
          (not (equal (h-get :wire row) (h-get :send x))))))

(defund r4-linked (row x)
  (declare (xargs :guard t))
  (let ((a (r4-delivered x)) (b (r4-emitted row)))
    (list (list :deliver :client :route (ra-wire t a (r4-iv (h-get :reply x))))
          (list :tick (h-get :now x))
          (list :reply 1 b (ra-wire t b (r4-iv (h-get :reply row))))
          (list :request (r4-server-request row x))
          (list :send (r4-q (r4-sid x) (r4-issued x) nil) (r4-end x)))))

(local
 (defthm r4-link
   (let ((sent-iv (r4-iv (h-get :reply row)))
         (received (h-get :iat (h-get :req row))))
     (implies (and (r4-scope row x) (equal (r4-emitted row) (r4-delivered x)))
              (and sent-iv (natp received)
                   (equal (r4-linked row x)
                          (r4-history x received (not (equal (h-get :wire row) (h-get :send x)))
                                      sent-iv)))))
   :hints (("Goal" :in-theory (enable r4-scope r4-linked r4-server-request r4-history r4-prefix)))
   :rule-classes nil))

(defthm r4-g4b
  (let* ((x (r4-delivery f n prior reply now)) (tr (r4-linked row x))
         (e (r4-accept x (r4-iv (h-get :reply row))))
         (cfg (r4-config (r4-sid x))))
    (implies (and x (r4-fragment x) (r4-server row)
                  (r4-scope row x) (r4-c2 row x) (r4-c1 row x))
             (and (ra-valid t cfg tr) (ra-step t cfg e tr)
                  (ra-local-result t cfg e tr)
                  (ra-closed 0 (cons e tr))
                  (ra-peer-result cfg e tr)
                  (equal (r4-emitted row) (r4-delivered x))
                  (equal (h-get :nonce (h-get :req row)) (wp-echo (r4-cfg x)))
                  (equal (r4-data (h-get :inner x))
                         (r2ps-read-json (h-get :body (h-get :plan row)))))))
  :hints (("Goal"
           :use (r4-delivery-evidence r4-client-schema r4-agreement
                 (:instance r4-link (x (r4-delivery f n prior reply now)))
                 (:instance r4-projection
                            (x (r4-delivery f n prior reply now))
                            (other nil)
                            (sent-iv (r4-iv (h-get :reply row)))
                            (received (h-get :iat (h-get :req row)))
                            (distant (not (equal (h-get :wire row)
                                                 (h-get :send (r4-delivery f n prior reply now)))))))))
  :rule-classes nil)
