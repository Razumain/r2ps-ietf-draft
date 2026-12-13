;; W6.6 syntax over the received JWE and the JWS supplied by B3.
;; See receive.lisp for the single-wire interface with provider receipts.
(in-package "ACL2")
(include-book "service")
(include-book "../pkg11/headers")
(include-book "../pkg11/codec")

;; Immutable B0 snapshot. Agreement, signing and FIDO2 ECDH suites
;; are selected independently. Task and sid are pending expectations.
(defun wp-config (dir mode svc mech phase client ctx recipient curve signer alg
                      fido-curve echo sid task)
  (declare (xargs :guard t))
  (list dir mode svc mech phase client ctx recipient curve signer alg
        fido-curve echo sid task))

(defmacro wp-dir (cfg) `(wp-at 0 ,cfg))
(defmacro wp-mode (cfg) `(wp-at 1 ,cfg))
(defmacro wp-svc (cfg) `(wp-at 2 ,cfg))
(defmacro wp-mech (cfg) `(wp-at 3 ,cfg))
(defmacro wp-phase (cfg) `(wp-at 4 ,cfg))
(defmacro wp-client (cfg) `(wp-at 5 ,cfg))
(defmacro wp-ctx (cfg) `(wp-at 6 ,cfg))
(defmacro wp-recipient (cfg) `(wp-at 7 ,cfg))
(defmacro wp-curve (cfg) `(wp-at 8 ,cfg))
(defmacro wp-signer (cfg) `(wp-at 9 ,cfg))
(defmacro wp-alg (cfg) `(wp-at 10 ,cfg))
(defmacro wp-fido-curve (cfg) `(wp-at 11 ,cfg))
(defmacro wp-echo (cfg) `(wp-at 12 ,cfg))
(defmacro wp-sid (cfg) `(wp-at 13 ,cfg))
(defmacro wp-task (cfg) `(wp-at 14 ,cfg))

(defund wp-config-p (cfg)
  (declare (xargs :guard t))
  (and (true-listp cfg) (equal (len cfg) 15)
       (wp-route-p (wp-dir cfg) (wp-mode cfg) (wp-svc cfg) (wp-mech cfg) (wp-phase cfg))
       (r2ps-utf8-stringp (wp-client cfg)) (r2ps-utf8-stringp (wp-ctx cfg))
       (r2ps-utf8-stringp (wp-recipient cfg)) (r2ps-utf8-stringp (wp-signer cfg))
       (or (not (equal (wp-mech cfg) "fido2"))
           (member-equal (wp-fido-curve cfg) '("P-256" "P-384" "P-521")))
       (or (not (eq (wp-dir cfg) :response))
           (and (wp-nonce (wp-echo cfg))
                (or (not (and (equal (wp-svc cfg) "create_session")
                              (equal (wp-phase cfg) "finalize")))
                    (and (stringp (wp-sid cfg))
                         (or (not (wp-task cfg)) (stringp (wp-task cfg)))))))))

(defund wp-envelope-error (cfg outer)
  (declare (xargs :guard t))
  (cond ((not (wp-config-p cfg)) :configuration)
        ((not (r2ps-compact-parse :jwe outer)) :jwe-framing)
        (t (wp-outer-error outer (wp-dir cfg) (wp-mode cfg) (wp-curve cfg)
                           (wp-recipient cfg) (wp-client cfg) (wp-ctx cfg)))))

(defund wp-signature-error (cfg inner)
  (declare (xargs :guard t))
  (if (r2ps-compact-parse :jws inner)
      (wp-inner-error inner (wp-dir cfg) (wp-alg cfg) (wp-signer cfg))
    :jws-framing))

(defund wp-data-error (cfg outer inner)
  (declare (xargs :guard t))
  (let ((x (wp-payload inner)))
    (or (wp-common-error outer (wp-dir cfg) (wp-svc cfg) (wp-echo cfg) x)
        (wp-service-error (wp-dir cfg) (wp-mode cfg) (wp-svc cfg) (wp-mech cfg)
                          (wp-phase cfg) (wp-fido-curve cfg) (wp-sid cfg)
                          (wp-task cfg) (wp-get "data" x)))))

(defund wp-error (cfg outer inner)
  (declare (xargs :guard t))
  (or (wp-envelope-error cfg outer)
      (wp-signature-error cfg inner)
      (wp-data-error cfg outer inner)))

;; The typed view is cached alongside two lossless tuples of decoded
;; octets. Request, success and refusal are disjoint tags. Preserve the
;; complete parsed trees, including optional and service-specific fields.
(defund wp-view (cfg outer inner)
  (declare (xargs :guard t))
  (let* ((x (wp-payload inner)) (d (wp-get "data" x)))
    (list (cond ((eq (wp-dir cfg) :request) :request)
                ((equal d *wp-failure*) :refusal)
                (t :success))
          (wp-mode cfg) (wp-svc cfg) (wp-mech cfg) (wp-phase cfg)
          (wp-at 0 (r2ps-open-compact :jwe outer))
          (wp-at 0 (r2ps-open-compact :jws inner))
          (wp-binary (wp-get "nonce" x)) (wp-get "iat" x)
          (wp-binary (wp-get "jwe_hash" x)) d x)))

(defund wp-alpha (cfg outer inner)
  (declare (xargs :guard t))
  (and (not (wp-error cfg outer inner))
       (list :r2ps (wp-read :jwe outer) (wp-read :jws inner)
             (wp-view cfg outer inner))))

(defund wp-gamma (m)
  (declare (xargs :guard t))
  (list (wp-print (wp-at 1 m)) (wp-print (wp-at 2 m))))

;; Independent domain check for a constructed message. Two well-framed
;; tuples, their semantic constraints, and exactly the corresponding view.
(defund wp-message-p (cfg m)
  (declare (xargs :guard t))
  (let* ((a (wp-at 1 m)) (b (wp-at 2 m))
         (outer (wp-print a)) (inner (wp-print b)))
    (and (wp-octets-p :jwe a) (wp-octets-p :jws b)
         (not (wp-envelope-error cfg outer))
         (not (wp-signature-error cfg inner))
         (not (wp-data-error cfg outer inner))
         (equal m (list :r2ps a b (wp-view cfg outer inner))))))

(defthm wp-valid-framing
  (implies (not (wp-error cfg outer inner))
           (and (wp-config-p cfg)
                (r2ps-compact-parse :jwe outer) (r2ps-compact-parse :jws inner)))
  :hints (("Goal" :in-theory (enable wp-error wp-envelope-error wp-signature-error)))
  :rule-classes nil)

(local
 (defthm wp-node-projections
   (and (equal (wp-at 1 (list :r2ps a b v)) a)
        (equal (wp-at 2 (list :r2ps a b v)) b)
        (equal (wp-at 3 (list :r2ps a b v)) v))
   :hints (("Goal" :in-theory (enable wp-at)))))

(defthm wp-alpha-typed
  (implies (wp-alpha cfg outer inner)
           (wp-message-p cfg (wp-alpha cfg outer inner)))
  :hints (("Goal" :use wp-valid-framing
           :in-theory (enable wp-alpha wp-message-p wp-error)))
  :rule-classes nil)

(defthm wp-alpha-gamma
  (implies (wp-message-p cfg m)
           (equal (wp-alpha cfg (car (wp-gamma m)) (cadr (wp-gamma m))) m))
  :hints (("Goal" :in-theory (enable wp-message-p wp-alpha wp-error wp-gamma)))
  :rule-classes nil)

(defthm wp-gamma-alpha
  (implies (wp-alpha cfg outer inner)
           (equal (wp-gamma (wp-alpha cfg outer inner)) (list outer inner)))
  :hints (("Goal" :use wp-valid-framing :in-theory (enable wp-alpha wp-gamma)))
  :rule-classes nil)

(defthm wp-alpha-injective
  (implies (and (wp-alpha c1 a b)
                (equal (wp-alpha c1 a b) (wp-alpha c2 x y)))
           (and (equal a x) (equal b y)))
  :hints (("Goal"
           :use ((:instance wp-gamma-alpha (cfg c1) (outer a) (inner b))
                 (:instance wp-gamma-alpha (cfg c2) (outer x) (inner y)))))
  :rule-classes nil)

(defthm wp-original-crypto-inputs
  (let ((printed (wp-gamma (wp-alpha cfg outer inner))))
    (implies (wp-alpha cfg outer inner)
             (and (equal (r2ps-jwe-aad (car printed)) (r2ps-jwe-aad outer))
                  (equal (r2ps-jwe-hash (car printed)) (r2ps-jwe-hash outer))
                  (equal (r2ps-jws-signing-input (cadr printed))
                         (r2ps-jws-signing-input inner)))))
  :hints (("Goal" :use wp-gamma-alpha :in-theory (disable r2ps-jwe-aad)))
  :rule-classes nil)

;; Sender entry point. Supply fresh lexical JSON, IV, ciphertext, tag
;; and raw signature as octet strings. wp-print handles base64url and dots.
(defund wp-construct (cfg jwe-header iv ciphertext tag jws-header payload signature)
  (declare (xargs :guard t))
  (let* ((a (list jwe-header "" iv ciphertext tag))
         (b (list jws-header payload signature))
         (m (list :r2ps a b (wp-view cfg (wp-print a) (wp-print b)))))
    (and (wp-message-p cfg m) m)))

(defthm wp-construct-typed
  (let ((m (wp-construct cfg h iv ct tag j payload sig)))
    (implies m
             (and (wp-message-p cfg m)
                  (equal (wp-gamma m)
                         (list (wp-print (list h "" iv ct tag))
                               (wp-print (list j payload sig)))))))
  :hints (("Goal" :in-theory (enable wp-construct wp-gamma)))
  :rule-classes nil)
