;; Lift wire checks to a successful alpha. Closed profile 0d6f046.
(in-package "ACL2")
(include-book "parser")

(defthm wp-alpha-fields
  (let ((x (wp-payload inner)))
    (implies (wp-alpha cfg outer inner)
             (and (wp-config-p cfg)
                  (not (wp-outer-error outer (wp-dir cfg) (wp-mode cfg) (wp-curve cfg)
                                       (wp-recipient cfg) (wp-client cfg) (wp-ctx cfg)))
                  (not (wp-inner-error inner (wp-dir cfg) (wp-alg cfg) (wp-signer cfg)))
                  (not (wp-common-error outer (wp-dir cfg) (wp-svc cfg) (wp-echo cfg) x))
                  (not (wp-service-error (wp-dir cfg) (wp-mode cfg) (wp-svc cfg)
                                         (wp-mech cfg) (wp-phase cfg) (wp-fido-curve cfg)
                                         (wp-sid cfg) (wp-task cfg) (wp-get "data" x))))))
  :hints (("Goal" :in-theory (enable wp-alpha wp-error wp-envelope-error
                                    wp-signature-error wp-data-error)))
  :rule-classes nil)

(defthm wp-alpha-payload
  (let ((x (wp-payload inner)))
    (implies (wp-alpha cfg outer inner)
             (and (equal (wp-get "ver" x) "1.0")
                  (integerp (wp-get "iat" x))
                  (wp-nonce (wp-get "nonce" x))
                  (wp-object (wp-get "data" x))
                  (equal (wp-get "jwe_hash" x) (r2ps-jwe-hash outer))
                  (if (equal (wp-dir cfg) :request)
                      (and (stringp (wp-svc cfg)) (equal (wp-get "type" x) (wp-svc cfg)))
                    (and (equal (wp-dir cfg) :response)
                         (equal (wp-get "nonce" x) (wp-echo cfg))
                         (not (wp-get "type" x)))))))
  :hints (("Goal" :use (wp-alpha-fields
                         (:instance wp-common-binds-header-in-both-directions
                                    (x (wp-payload inner)) (dir (wp-dir cfg))
                                    (svc (wp-svc cfg)) (echo (wp-echo cfg))))
           :in-theory (e/d (wp-common-error) (r2ps-check-jwe-hash))))
  :rule-classes nil)

(defthm wp-alpha-response
  (let ((d (wp-get "data" (wp-payload inner))))
    (implies (and (wp-alpha cfg outer inner) (equal (wp-dir cfg) :response))
             (or (equal d *wp-failure*) (equal (wp-get "success" d) :true))))
  :hints (("Goal" :use (wp-alpha-fields
                         (:instance wp-response-failure-or-success
                                    (mode (wp-mode cfg)) (svc (wp-svc cfg))
                                    (mech (wp-mech cfg)) (phase (wp-phase cfg))
                                    (curve (wp-fido-curve cfg)) (sid (wp-sid cfg))
                                    (task (wp-task cfg)) (d (wp-get "data" (wp-payload inner)))))))
  :rule-classes nil)

(defthm wp-alpha-p-data
  (let* ((d (wp-get "data" (wp-payload inner))) (p (wp-get "p_data" d)))
    (implies (and (wp-alpha cfg outer inner) (not (equal (wp-svc cfg) "private"))
                  (or (equal (wp-dir cfg) :request) (not (equal d *wp-failure*))))
             (and p (r2ps-p-data-p p)
                  (not (wp-pdata-error (wp-svc cfg) (wp-mech cfg) (wp-phase cfg)
                                       (wp-dir cfg) (wp-fido-curve cfg) p))
                  (iff (equal p :null)
                       (equal (wp-p-row (wp-svc cfg) (wp-mech cfg) (wp-phase cfg)
                                        (wp-dir cfg)) :null)))))
  :hints (("Goal" :in-theory (disable wp-p-row)
           :use (wp-alpha-fields
                 (:instance wp-protocol-service-obligations
                            (dir (wp-dir cfg)) (mode (wp-mode cfg)) (svc (wp-svc cfg))
                            (mech (wp-mech cfg)) (phase (wp-phase cfg))
                            (curve (wp-fido-curve cfg)) (sid (wp-sid cfg))
                            (task (wp-task cfg)) (d (wp-get "data" (wp-payload inner))))
                 (:instance wp-p-accepted-shape
                            (dir (wp-dir cfg)) (service (wp-svc cfg)) (protocol (wp-mech cfg))
                            (phase (wp-phase cfg)) (curve (wp-fido-curve cfg))
                            (x (wp-get "p_data" (wp-get "data" (wp-payload inner))))))))
  :rule-classes nil)

;; Gap 9. Both protected objects and the signed payload use pkg6.
(defthm wp-header-nested-unique
  (let ((node (r2ps-json-at path (car (r2ps-open-compact kind wire)))))
    (implies (and (r2ps-open-compact kind wire) (equal (car node) :object))
             (no-duplicatesp-equal (strip-cars (cadr node)))))
  :hints (("Goal" :use (r2ps-open-compact-header
                         (:instance r2ps-read-json-nested-names-unique
                                    (text (mv-nth 1 (r2ps-base64url-decode
                                                      (str::implode (cadr (r2ps-open-compact
                                                                           kind wire))))))))
           :in-theory (disable r2ps-base64url-decode r2ps-json-at)))
  :rule-classes nil)
