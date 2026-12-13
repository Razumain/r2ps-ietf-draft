;; G8a/G9, active server receive key and exact party order.
(in-package "ACL2")
(include-book "route-path")
(include-book "../../model/ctx-address")

(defund r8-parties (wire)
  (let ((obj (car (r2ps-open-compact :jwe wire))))
    (list (wp-h-get "apu" obj) (wp-h-get "apv" obj))))

(local
 (defthm r8-canonical
   (implies (wp-h-party x s)
            (equal (r2ps-base64url-encode s) x))
   :hints (("Goal" :in-theory (enable wp-h-party)
            :use ((:instance r2ps-base64url-accepted-is-canonical (encoded x)))))
   :rule-classes nil))

(local
 (defthm r8-wp-binding
   (implies (not (wp-outer-error wire :request :1fa "P-384" kid x c))
            (equal (r8-parties wire) (cx-party t c x)))
   :hints (("Goal" :in-theory (e/d (r8-parties wp-outer-error wp-h-agreement-error cx-party)
                                    (r2ps-open-compact r2ps-compact-parse))
            :use ((:instance r8-canonical (s x)
                             (x (wp-h-get "apu" (car (r2ps-open-compact :jwe wire)))))
                  (:instance r8-canonical (s c)
                             (x (wp-h-get "apv" (car (r2ps-open-compact :jwe wire))))))))
   :rule-classes nil))

(local
 (defthm r8-ec
   (implies (equal (len (ci-a-shared :s384 sk peer)) 48)
            (and (r2ps-ec-private-scalar-p sk :p384)
                 (r2ps-ec-finite-p peer :p384)))
   :hints (("Goal" :in-theory (e/d (ci-a-shared r2ps-ecdh)
                                    (r2ps-ec-mul r2ps-ec-finite-p r2ps-ec-private-scalar-p))))
   :rule-classes nil))

(local
 (defthm r8-agreement
   (let ((k (ci-a-cek :s384 :request sk peer u v))
         (z (ci-a-shared :s384 sk peer)))
     (implies k
              (and (equal (len k) 32)
                   (equal (len z) 48)
                   (r2ps-ec-private-scalar-p sk :p384)
                   (r2ps-ec-finite-p peer :p384)
                   (equal k (r2ps-jose-a256gcm-key z u v)))))
   :hints (("Goal" :use (r8-ec
                         (:instance ci-a-cek-octets (suite :s384) (direction :request)
                                    (client u) (context v))
                         (:instance ci-a-cek-order (suite :s384) (direction :request)
                                    (client u) (context v)))))
   :rule-classes nil))

(local
 (defthm r8-octets
   (implies (cx-idp x) (equal (ci-bytes x) (cx-octets x)))
   :hints (("Goal" :in-theory (enable ci-bytes cx-octets)))))

(defthm r8-request-binding
  (let* ((st (h-get :pre row)) (obs (h-get :obs row))
         (c (h-get :ctx st)) (x (h-get :client obs))
         (wire (h-get :wire row)) (key (h-t-open-key st obs wire))
         (peer (ci-ephemeral (h-t-profile st obs) wire))
         (z (ci-a-shared :s384 (h-get :sek st) peer)))
    (implies (and (r9-go row) (eq (h-get :mode obs) :1fa)
                  (cx-idp c) (cx-idp x))
             (and (equal (r8-parties wire) (cx-party t c x))
                  (equal (len key) 32)
                  (equal (len z) 48)
                  (r2ps-ec-finite-p peer :p384)
                  (r2ps-ec-private-scalar-p (h-get :sek st) :p384)
                  (equal key (r2ps-jose-a256gcm-key z (cx-octets x) (cx-octets c)))
                  (equal (r2ps-parse-jose-info (cx-info t c x) 32)
                         (mv t (list *cx-alg* (cx-octets x) (cx-octets c)))))))
  :hints (("Goal" :in-theory (e/d (r9-verified h-t-open-key) (cx-info-recover))
           :use (r9-opened
                 (:instance r8-wp-binding (kid (h-get :sek-id (h-get :pre row)))
                            (wire (h-get :wire row)) (x (h-get :client (h-get :obs row)))
                            (c (h-get :ctx (h-get :pre row))))
                 (:instance cx-info-recover (req t) (x (h-get :client (h-get :obs row)))
                            (c (h-get :ctx (h-get :pre row))))
                 (:instance r8-agreement (sk (h-get :sek (h-get :pre row)))
                            (peer (ci-ephemeral (h-t-profile (h-get :pre row)
                                                            (h-get :obs row))
                                                (h-get :wire row)))
                            (u (ci-bytes (h-get :client (h-get :obs row))))
                            (v (ci-bytes (h-get :ctx (h-get :pre row))))))))
  :rule-classes nil)

(defthm r8-direct-binding
  (let* ((st (h-get :pre row)) (obs (h-get :obs row))
         (key (h-t-open-key st obs (h-get :wire row)))
         (session (h-row :sessions (h-get :sid obs) st))
         (reg (h-row :regs (h-get :client obs) st)))
    (implies (and (r9-go row) (eq (h-get :mode obs) :2fa))
             (and (equal (len key) 32)
                  (equal key (h-get :key session))
                  (equal (h-get :ctx session) (h-get :ctx st))
                  (equal (h-get :client session) (h-get :client obs))
                  (equal (h-get :csk-id session) (h-get :csk-id reg))
                  (equal (h-get :binding session) reg)
                  (equal (h-get :version session) (h-get :version st))
                  (< (h-get :now row) (h-get :expires session)))))
  :hints (("Goal" :in-theory (enable h-t-open-key h-t-session-key r9-verified)
           :use (r9-opened r9-entered
                 (:instance h-read-live-session (st (h-get :pre row)) (obs (h-get :obs row))
                            (wire (h-get :wire row)) (now (h-get :now row)))
                 (:instance h-read-candidate (st (h-get :pre row)) (obs (h-get :obs row))
                            (wire (h-get :wire row)) (now (h-get :now row))))))
  :rule-classes nil)

(defthm r8-same-first-wire
  (let* ((c (h-get :ctx (h-get :pre row))) (x (h-get :client (h-get :obs row)))
         (d (h-get :ctx (h-get :pre alt))) (y (h-get :client (h-get :obs alt))))
    (implies (and (r9-go row) (r9-go alt)
                  (eq (h-get :mode (h-get :obs row)) :1fa)
                  (eq (h-get :mode (h-get :obs alt)) :1fa)
                  (cx-idp c) (cx-idp d) (cx-idp x) (cx-idp y)
                  (equal (h-get :wire row) (h-get :wire alt)))
             (and (equal c d) (equal x y))))
  :hints (("Goal"
           :use (r8-request-binding (:instance r8-request-binding (row alt))
                 (:instance cx-party-binding (req t)
                            (c (h-get :ctx (h-get :pre row)))
                            (d (h-get :ctx (h-get :pre alt)))
                            (x (h-get :client (h-get :obs row)))
                            (y (h-get :client (h-get :obs alt)))))))
  :rule-classes nil)
