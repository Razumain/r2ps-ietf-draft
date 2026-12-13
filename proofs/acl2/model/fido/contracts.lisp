;; W4.1. Positive FIDO2 profile for one context, one fixed registration
;; per client. PLAN 5.3 and GOALS at b7ae03c, lines 83-91, 357-363,
;; 413, 492, 528, 630-632, 690 and 763.
;;
;; All objects are ideal terms. Key labels designate roles. They grant
;; no access to private bytes. Authentic issuance, trusted configuration
;; and local evidence are external A3a/A8/A9/C3/C4/C6 contracts.
;; Neither challenge consumption nor a clock is implemented in this book.

(in-package "ACL2")

(defun fi-credential (c)
  (declare (xargs :guard t))
  (list :fi-registered-credential :ctx c))

(defun fi-credential-id (c)
  (declare (xargs :guard t))
  (list :fi-credential-id :ctx c))

(defun fi-csk (c)
  (declare (xargs :guard t))
  (list :csk c))

(defthm fi-credential-distinct-from-csk
  (not (equal (fi-credential c) (fi-csk other))))

(defthm fi-credential-client-binding
  (equal (equal (fi-credential c) (fi-credential other)) (equal c other)))

;; Token state is opaque outside the ideal server AEAD interface.
;; Its four fields are challenge, issue time, client and context.
;; The caller supplies the expected issue time and checks freshness.
(defund fi-token (c ch iat)
  (declare (xargs :guard t))
  (list :fi-server-aead :fi-token-key (list ch iat c :ctx)))

(defund fi-token-ok (c ch iat token)
  (declare (xargs :guard t))
  (equal token (fi-token c ch iat)))

(defthm fi-token-binding
  (equal (fi-token-ok c ch iat (fi-token client challenge issued))
         (and (equal c client) (equal ch challenge) (equal iat issued)))
  :hints (("Goal" :in-theory (enable fi-token-ok fi-token))))

(defthm fi-token-ok-fields
  (implies (fi-token-ok c ch iat token)
           (equal token (list :fi-server-aead :fi-token-key (list ch iat c :ctx))))
  :rule-classes nil
  :hints (("Goal" :in-theory (enable fi-token-ok fi-token))))

;; Positive local authorization evidence. The authenticator's scoped
;; permission is distinct from the server's challenge token. Only a
;; supporting profile can issue it. A scoped use reuses an authorization
;; and does not count as another local attempt. All times on this branch
;; belong to the separate trusted local verifier.
(defun fi-scope (c ch)
  (declare (xargs :guard t))
  (list :fi-assert :ctx c (fi-credential c) ch))

(defun fi-local-success (c)
  (declare (xargs :guard t))
  (list :fi-local-uv (list :device c) :configured-method :success))

(defund fi-uv (c ch)
  (declare (xargs :guard t))
  (list :fi-direct (fi-local-success c) (fi-scope c ch)))

(defund fi-scoped (c ch issued now expires)
  (declare (xargs :guard t))
  (list :fi-scoped (fi-local-success c) (fi-scope c ch) issued now expires))

(defun fi-current (issued now expires)
  (declare (xargs :guard t))
  (and (natp issued) (natp now) (natp expires)
       (<= issued now) (< now expires)))

(defun fi-field (n fields)
  (declare (xargs :guard (natp n)))
  (if (true-listp fields) (nth n fields) nil))

(defund fi-support (c ch auth)
  (declare (xargs :guard t))
  (or (equal auth (fi-uv c ch))
      (let ((issued (fi-field 3 auth))
            (now (fi-field 4 auth))
            (expires (fi-field 5 auth)))
        (and (equal auth (fi-scoped c ch issued now expires))
             (fi-current issued now expires)))))

(defthm fi-support-direct
  (fi-support c ch (fi-uv c ch))
  :hints (("Goal" :in-theory (enable fi-support))))

(defthm fi-support-scoped
  (equal (fi-support c ch (fi-scoped c ch issued now expires))
         (fi-current issued now expires))
  :hints (("Goal" :in-theory (enable fi-support fi-uv fi-scoped))))

(defthm fi-support-cases
  (implies (fi-support c ch auth)
           (or (equal auth (fi-uv c ch))
               (and (equal auth (fi-scoped c ch (fi-field 3 auth)
                                             (fi-field 4 auth)
                                             (fi-field 5 auth)))
                    (fi-current (fi-field 3 auth) (fi-field 4 auth)
                                (fi-field 5 auth)))))
  :rule-classes nil
  :hints (("Goal" :in-theory (enable fi-support))))

;; Separate external A8 premise, instantiated per device, method and
;; window by the caller. The count includes all LocalUV attempts even
;; when no server request occurs. Reset and recovery remain parameters
;; of that window's externally supplied accounting. No numeric bound
;; follows from challenge handling or from the assertion alone.
(defun fi-a8-window (attempts limit)
  (declare (xargs :guard t))
  (and (natp attempts) (natp limit) (<= attempts limit)))

;; Fixed trusted origin and RP identifier in this context.
(defun fi-origin ()
  (declare (xargs :guard t))
  (list :fi-allowed-origin :ctx))

(defun fi-rp-hash ()
  (declare (xargs :guard t))
  (list :hash (list :fi-rp-id :ctx)))

;; Ideal signature binds both client data and authenticator data.
(defun fi-signature (key challenge origin rp-hash kind up uv)
  (declare (xargs :guard t))
  (list :fi-credential-signature key
        (list :authenticator-data rp-hash up uv)
        (list :client-data-hash kind challenge origin)))

;; Field 9 is private local evidence, separate from the signed inputs
;; and not a public assertion field. The model checks the evidence in
;; addition to the relying party's checks on fields 0 through 8.
(defund fi-assertion (c ch auth)
  (declare (xargs :guard t))
  (list :fi-assertion (fi-credential-id c) ch (fi-origin) (fi-rp-hash)
        :webauthn.get t t
        (fi-signature (fi-credential c) ch (fi-origin) (fi-rp-hash) :webauthn.get t t)
        auth))

(defund fi-auth (assertion)
  (declare (xargs :guard t))
  (fi-field 9 assertion))

(defund fi-verify (c ch assertion)
  (declare (xargs :guard t))
  (and (true-listp assertion) (equal (len assertion) 10)
       (equal (fi-field 0 assertion) :fi-assertion)
       (equal (fi-field 1 assertion) (fi-credential-id c))
       (equal (fi-field 2 assertion) ch)
       (equal (fi-field 3 assertion) (fi-origin))
       (equal (fi-field 4 assertion) (fi-rp-hash))
       (equal (fi-field 5 assertion) :webauthn.get)
       (equal (fi-field 6 assertion) t)
       (equal (fi-field 7 assertion) t)
       (equal (fi-field 8 assertion)
              (fi-signature (fi-credential c)
                            (fi-field 2 assertion) (fi-field 3 assertion)
                            (fi-field 4 assertion) (fi-field 5 assertion)
                            (fi-field 6 assertion) (fi-field 7 assertion)))
       (fi-support c ch (fi-auth assertion))))

(defthm fi-auth-of-assertion
  (equal (fi-auth (fi-assertion c ch auth)) auth)
  :hints (("Goal" :in-theory (enable fi-assertion fi-auth))))

(defthm fi-verify-assertion
  (equal (fi-verify c ch (fi-assertion c ch auth))
         (fi-support c ch auth))
  :hints (("Goal" :in-theory (enable fi-verify fi-assertion fi-auth))))

(defthm fi-verify-fields
  (implies (fi-verify c ch a)
           (and (true-listp a) (equal (len a) 10)
                (equal (fi-field 0 a) :fi-assertion)
                (equal (fi-field 1 a) (fi-credential-id c))
                (equal (fi-field 2 a) ch)
                (equal (fi-field 3 a) (fi-origin))
                (equal (fi-field 4 a) (fi-rp-hash))
                (equal (fi-field 5 a) :webauthn.get)
                (equal (fi-field 6 a) t)
                (equal (fi-field 7 a) t)
                (equal (fi-field 8 a)
                       (fi-signature (fi-credential c) ch (fi-origin)
                                     (fi-rp-hash) :webauthn.get t t))
                (fi-support c ch (fi-auth a))))
  :rule-classes nil
  :hints (("Goal" :in-theory (enable fi-verify))))

(defthm fi-verify-local-evidence
  (implies (fi-verify c ch a) (fi-support c ch (fi-auth a)))
  :hints (("Goal" :use fi-verify-fields)))

(defthm fi-verify-assertion-binding
  (equal (fi-verify c ch (fi-assertion who issued auth))
         (and (equal c who) (equal ch issued) (fi-support c ch auth)))
  :hints (("Goal" :in-theory (enable fi-verify fi-assertion fi-auth))))

;; Recover the canonical record from a successful field-by-field check.
(local
 (defthm fi-ten-fields
   (implies (and (true-listp a) (equal (len a) 10))
            (equal (list (nth 0 a) (nth 1 a) (nth 2 a) (nth 3 a) (nth 4 a)
                         (nth 5 a) (nth 6 a) (nth 7 a) (nth 8 a) (nth 9 a))
                   a))
   :rule-classes nil
   :hints (("Goal" :expand ((len a) (len (cdr a)) (len (cddr a)) (len (cdddr a))
                             (len (cddddr a)) (len (cdr (cddddr a)))
                             (len (cddr (cddddr a))) (len (cdddr (cddddr a)))
                             (len (cddddr (cddddr a))) (len (cdr (cddddr (cddddr a))))
                             (len (cddr (cddddr (cddddr a)))))))))

(defthm fi-verify-canonical
  (implies (fi-verify c ch a)
           (equal a (fi-assertion c ch (fi-auth a))))
  :rule-classes nil
  :hints (("Goal" :use (fi-verify-fields fi-ten-fields)
           :in-theory (enable fi-assertion fi-auth))))

;; C4/C6 abstract authenticated agreement evidence for this client,
;; challenge, run and session. The two ephemeral roles are distinct.
;; No transcript byte encoding or authenticated agreement proof is
;; inferred from successful assertion verification.
(defun fi-ephemeral (role c ch run)
  (declare (xargs :guard t))
  (list :fi-ephemeral role :ctx c ch run))

(defund fi-ka (c ch run sid)
  (declare (xargs :guard t))
  (list :fi-authenticated-agreement :ctx c ch run sid
        (fi-ephemeral :client c ch run) (fi-ephemeral :server c ch run)))

(defund fi-ka-ok (c ch run sid agreement)
  (declare (xargs :guard t))
  (equal agreement (fi-ka c ch run sid)))

(defthm fi-ephemeral-role-separation
  (and (not (equal (fi-ephemeral :client c ch run) (fi-ephemeral :server c ch run)))
       (not (equal (fi-ephemeral role c ch run) (fi-credential other)))
       (not (equal (fi-ephemeral role c ch run) (fi-csk other))))
  :rule-classes nil)

(defthm fi-ka-binding
  (equal (fi-ka-ok c ch run sid (fi-ka client challenge r session))
         (and (equal c client) (equal ch challenge)
              (equal run r) (equal sid session)))
  :hints (("Goal" :in-theory (enable fi-ka-ok fi-ka))))

;; Constructed positive examples for the two local authority sources.
(assert-event (fi-verify :alice :challenge
                         (fi-assertion :alice :challenge (fi-uv :alice :challenge))))
(assert-event (fi-verify :alice :challenge
                         (fi-assertion :alice :challenge
                                       (fi-scoped :alice :challenge 100 101 110))))
