;; Trusted interfaces, not wire fields. Provider results are abstract
;; observations supplied by the caller, never evidence accepted from a peer.
;; ticket names one invocation with frozen run, policy and verifier expectations.
(in-package "ACL2")
(include-book "parser")

(defund wp-opened (ticket cfg outer inner)
  (declare (xargs :guard t))
  (list :b3-v1 ticket cfg outer inner))

(defund wp-signed (ticket cfg outer inner)
  (declare (xargs :guard t))
  (list :b4-v1 ticket cfg outer inner))

(defund wp-ceremony (cfg)
  (declare (xargs :guard t))
  (and (eq (wp-dir cfg) :request)
       (equal (wp-mech cfg) "fido2")
       (equal (wp-phase cfg) "finalize")
       (if (equal (wp-svc cfg) "create_session") :get :create)))

;; W6.7. Supply decoded, opaque octets, without any CBOR/COSE or nested
;; clientDataJSON interpretation. Original signed bytes bind the token
;; and all other fields. The verifier owns ceremony and policy checks.
(defund wp-verifier-input (cfg inner)
  (declare (xargs :guard t))
  (let* ((p (wp-get "p_data" (wp-get "data" (wp-payload inner))))
         (assertion (wp-get "assertion" p)))
    (case (wp-ceremony cfg)
      (:get (list :get (wp-get "token" p)
                  (wp-binary (wp-get "credential_id" assertion))
                  (wp-binary (wp-get "client_data" assertion))
                  (wp-binary (wp-get "authenticator_data" assertion))
                  (wp-binary (wp-get "signature" assertion))
                  (wp-binary (wp-get "client_epub" assertion))))
      (:create (list :create (wp-binary (wp-get "credential_id" p))
                     (wp-binary (wp-get "client_data" p))
                     (wp-binary (wp-get "attestation_object" p))))
      (otherwise nil))))

(defund wp-verified (ticket cfg outer inner)
  (declare (xargs :guard t))
  (list :webauthn-v1 :ok ticket cfg outer inner (wp-verifier-input cfg inner)))

(defund wp-receipt-error (ticket cfg outer opening signature verifier)
  (declare (xargs :guard t))
  (let ((inner (wp-at 4 opening)))
    (or (wp-envelope-error cfg outer)
        (and (not ticket) :invocation)
        (and (not (equal opening (wp-opened ticket cfg outer inner))) :opening)
        (wp-signature-error cfg inner)
        (and (not (equal signature (wp-signed ticket cfg outer inner))) :signature)
        (wp-data-error cfg outer inner)
        (and (wp-ceremony cfg)
             (not (equal verifier (wp-verified ticket cfg outer inner))) :webauthn))))

;; Every failing stage has a keyword diagnostic. No unclassified branch.
(local
 (defthm wp-envelope-reason
   (let ((e (wp-envelope-error cfg outer))) (implies e (keywordp e)))
   :hints (("Goal" :in-theory
            (e/d (wp-envelope-error wp-outer-error wp-h-agreement-error
                  wp-h-direct-error wp-h-epk-error) (keywordp))))))

(local
 (defthm wp-signature-reason
   (let ((e (wp-signature-error cfg inner))) (implies e (keywordp e)))
   :hints (("Goal" :in-theory (e/d (wp-signature-error wp-inner-error) (keywordp))))))

(local
 (defthm wp-common-reason
   (let ((e (wp-common-error outer dir svc echo x))) (implies e (keywordp e)))
   :hints (("Goal" :in-theory (e/d (wp-common-error) (r2ps-check-jwe-hash keywordp))))))

(local
 (defthm wp-parameter-reason
   (let ((e (wp-parameters-error svc phase d))) (implies e (keywordp e)))
   :hints (("Goal" :in-theory (e/d (wp-parameters-error wp-registration-error)
                                   (wp-p-octets keywordp))))))

(local
 (defthm wp-service-reason
   (let ((e (wp-service-error dir mode svc mech phase curve sid task d)))
     (implies e (keywordp e)))
   :hints (("Goal" :in-theory (e/d (wp-service-error wp-session-error wp-private-error)
                                   (keywordp))
            :use ((:instance wp-p-rejection-keyword
                             (service svc) (protocol mech) (x (wp-get "p_data" d))))))))

(defthm wp-receipt-reason
  (let ((e (wp-receipt-error ticket cfg outer opening signature verifier)))
    (implies e (keywordp e)))
  :hints (("Goal" :in-theory (e/d (wp-receipt-error wp-data-error) (keywordp))))
  :rule-classes nil)

(defund wp-receive (prior ticket cfg outer opening signature verifier)
  (declare (xargs :guard t))
  (let ((err (wp-receipt-error ticket cfg outer opening signature verifier)))
    (if err
        (list :reject err prior)
      (list :parsed (wp-alpha cfg outer (wp-at 4 opening)) prior))))

(defthm wp-receipt-obligations
  (let ((inner (wp-at 4 opening)))
    (implies (not (wp-receipt-error ticket cfg outer opening signature verifier))
             (and ticket
                  (equal opening (wp-opened ticket cfg outer inner))
                  (equal signature (wp-signed ticket cfg outer inner))
                  (or (not (wp-ceremony cfg))
                      (equal verifier (wp-verified ticket cfg outer inner)))
                  (wp-alpha cfg outer inner))))
  :hints (("Goal" :in-theory (enable wp-receipt-error wp-alpha wp-error)))
  :rule-classes nil)

;; No hypotheses on the input, local configuration, provider values or
;; state. Parse success is distinct from authorization or service success.
(defthm wp-total-post-state
  (let ((out (wp-receive prior ticket cfg outer opening signature verifier)))
    (and (true-listp out) (equal (len out) 3) (equal (caddr out) prior)
         (if (wp-receipt-error ticket cfg outer opening signature verifier)
             (and (equal (car out) :reject) (keywordp (cadr out))
                  (equal (cadr out) (wp-receipt-error ticket cfg outer opening signature verifier)))
           (and (equal (car out) :parsed)
                (wp-message-p cfg (cadr out))
                (equal (wp-gamma (cadr out)) (list outer (wp-at 4 opening)))))))
  :hints (("Goal" :in-theory (enable wp-receive)
           :use (wp-receipt-obligations wp-receipt-reason
                 (:instance wp-alpha-typed (inner (wp-at 4 opening)))
                 (:instance wp-gamma-alpha (inner (wp-at 4 opening))))))
  :rule-classes nil)

(defthm wp-receive-injective-on-wire
  (let ((a (wp-receive p i c w o s v)) (b (wp-receive q j d x h r u)))
    (implies (and (equal (car a) :parsed) (equal (car b) :parsed)
                  (equal (cadr a) (cadr b)))
             (equal w x)))
  :hints (("Goal"
           :use ((:instance wp-total-post-state (prior p) (ticket i) (cfg c)
                            (outer w) (opening o) (signature s) (verifier v))
                 (:instance wp-total-post-state (prior q) (ticket j) (cfg d)
                            (outer x) (opening h) (signature r) (verifier u)))))
  :rule-classes nil)

(defthm wp-no-unverified-ceremony
  (implies (and (wp-ceremony cfg)
                (equal (car (wp-receive prior ticket cfg outer opening signature verifier))
                       :parsed))
           (equal verifier (wp-verified ticket cfg outer (wp-at 4 opening))))
  :hints (("Goal" :in-theory (enable wp-receive) :use wp-receipt-obligations))
  :rule-classes nil)

(local
 (defthm wp-message-is-record
   (implies (wp-message-p cfg m) (consp m))
   :hints (("Goal" :in-theory (enable wp-message-p)))))

;; Conditional right inverse at the provider boundary. Producing the
;; matching observations is intentionally outside the parser.
(defthm wp-receive-printed
  (let ((w (car (wp-gamma m))) (i (cadr (wp-gamma m))))
    (implies (and ticket (wp-message-p cfg m))
             (equal (wp-receive prior ticket cfg w (wp-opened ticket cfg w i)
                                (wp-signed ticket cfg w i) (wp-verified ticket cfg w i))
                    (list :parsed m prior))))
  :hints (("Goal" :use (wp-alpha-gamma wp-message-is-record)
           :in-theory (enable wp-receive wp-receipt-error wp-at wp-opened
                              wp-alpha wp-error)))
  :rule-classes nil)
