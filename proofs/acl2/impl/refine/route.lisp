;; W7.4. S384 request receipts. The role table is an A3a snapshot,
;; not built from g9-prepare. Its active handles must denote the actual
;; public keys, parsed ephemeral, and session selector of this invocation.
;; id is the occurrence supplied by the receiver, not an on-wire nonce.
(in-package "ACL2")
(include-book "route-path")
(include-book "../../model/g9-history")

(defund r9-sak (st)
  (ci-a-public :s384 (h-get :sek st)))

(defund r9-session-ref (st obs)
  (list :session (h-get :ctx st) (h-get :version st)
        (h-get :client obs) (h-get :sid obs)))

;; The role table's request-epk selector is local metadata, not a kid
;; on the JWK. Direct material is named by reference, not disclosed.
(defund r9-bind (row cfg)
  (let* ((st (h-get :pre row)) (obs (h-get :obs row)))
    (and (g9-map-ok cfg)
         (equal (car cfg) (h-get :ctx st))
         (equal (cadr cfg) (h-get :client obs))
         (equal (caddr cfg) (h-get :version st))
         (equal (g9-selected :csk cfg) :s384)
         (equal (g9-kid :csk cfg) (r9-csk-id st obs))
         (equal (g9-key :csk cfg) (r9-csk st obs))
         (if (eq (h-get :mode obs) :2fa)
             (and (equal (g9-selected :direct cfg) :a256gcm)
                  (equal (g9-kid :direct cfg) (h-get :sid obs))
                  (equal (g9-key :direct cfg) (r9-session-ref st obs)))
           (and (equal (g9-selected :sak cfg) :s384)
                (equal (g9-kid :sak cfg) (h-get :sek-id st))
                (equal (g9-key :sak cfg) (r9-sak st))
                (equal (g9-selected :request-epk cfg) :s384)
                (equal (g9-key :request-epk cfg) (r9-epk (h-get :wire row))))))))

(local
 (defthm r9-path-kind
   (let ((p (r9-p row id)))
     (and (equal (car p) id) (equal (cadr p) (h-get :version (h-get :pre row)))
          (g9-req p)
          (equal (g9-direct p) (eq (h-get :mode (h-get :req row)) :2fa))))
   :hints (("Goal" :in-theory (enable r9-p r9-path)))))

(local (in-theory (disable g9-req g9-direct g9-key g9-kid g9-selected)))

(defthm r9-headers
  (let ((p (r9-p row id)))
    (implies (and (r9-go row) (r9-bind row cfg) id)
             (and (g9-route p cfg)
                  (g9-outer-ok (h-get :wire row) p cfg)
                  (g9-inner-ok (r9-inner-bytes row) p cfg))))
  :hints (("Goal" :in-theory (enable r9-bind)
           :use (r9-opened r9-routed
                 (:instance r9-inner (p (r9-p row id)) (inner (r9-inner-bytes row)))
                 (:instance r9-direct (p (r9-p row id)) (wire (h-get :wire row))
                            (client (h-get :client (h-get :obs row)))
                            (ctx (h-get :ctx (h-get :pre row))))
                 (:instance r9-agreement (p (r9-p row id)) (wire (h-get :wire row))))))
  :rule-classes nil)

;; Independent projection of the two concrete W7.3 branches. The rows
;; name operations in h-t-open-key, ci-decrypt-exec and ci-verify-inner.
;; L1 has two agreement roles, recording a single ECDH invocation.
(defund r9-observed (row id cfg)
  (let* ((st (h-get :pre row)) (obs (h-get :obs row)) (rev (h-get :version st))
         (ctx (h-get :ctx st)) (client (h-get :client obs))
         (sig (list '(:verify :csk) id rev ctx client :s384 (r9-csk st obs)
                    (r9-csk-id st obs) :ec "P-384" '(:jws "ES384" :jwe-hash-sha256))))
    (if (eq (h-get :mode obs) :2fa)
        (list (list '(:open :direct) id rev ctx client :a256gcm
                    (r9-session-ref st obs) (h-get :sid obs) :oct nil
                    '(:dir :a256gcm 32 :protected-aad)) sig)
      (let ((epk (r9-epk (h-get :wire row))) (sak (r9-sak st))
            (kid (h-get :sek-id st)))
        (list (list '(:transport-ka :sak) id rev ctx client :s384 sak kid :ec "P-384"
                    (list :ecdh-es epk :point-validated :finite 48 :concat-kdf
                          :sha256 :ordered-party-octets :a256gcm 32))
              (list '(:transport-ka :request-epk) id rev ctx client :s384 epk
                    (g9-kid :request-epk cfg) :ec "P-384"
                    (list :ecdh-es sak :point-validated :finite 48 :concat-kdf
                          :sha256 :ordered-party-octets :a256gcm 32))
              (list '(:open :sak) id rev ctx client :s384 sak kid :ec "P-384"
                    '(:ecdh-es :a256gcm 32 :protected-aad)) sig)))))

;; The profile scan consumes all the observed transport stages. A
;; factor completion has additional slots. Do not invent provider rows.
(defthm r9-transport-log
  (let* ((p (r9-p row id)) (rows (r9-observed row id cfg))
         (wire (h-get :wire row)) (inner (r9-inner-bytes row)))
    (implies (and (r9-go row) (r9-bind row cfg) id)
             (and (consp rows)
                  (equal (g9-log p cfg wire inner rows) rows)
                  (iff (g9-dispatch p cfg wire inner rows)
                       (not (g9-factor-roles p))))))
  :hints (("Goal" :in-theory (enable r9-bind r9-observed g9-log g9-dispatch
                                     g9-required g9-expected g9-operation)
           :use (r9-opened r9-headers)))
  :rule-classes nil)

(defund r9-receipt (row id cfg factor-observations)
  (g9-receipt (r9-p row id) cfg (h-get :wire row) (r9-inner-bytes row)
              (append (r9-observed row id cfg) factor-observations)))

;; Isolate the exact residual obligation, rather than assuming or
;; synthesizing a factor transcript. Some :finish operations concern
;; failed factors and are not supposed to discharge the suffix.
(local
 (defthm r9-scan-prepared
   (implies (g9-inner-ok inner p cfg)
            (equal (g9-scan slots (g9-prepare slots p cfg) p cfg inner)
                   (g9-prepare slots p cfg)))
   :hints (("Goal" :induct (g9-prepare slots p cfg)))))

(local
 (defthm r9-size-prepared
   (equal (len (g9-prepare slots p cfg)) (len slots))))

(local
 (defthm r9-tail
   (implies (g9-inner-ok inner p cfg)
            (iff (and (true-listp tail)
                      (equal (len tail) (len slots))
                      (equal (g9-scan slots tail p cfg inner) tail))
                 (equal tail (g9-prepare slots p cfg))))
   :hints (("Goal" :use ((:instance g9-consumed-all (rows tail)))))))

(local
 (defthm r9-count-tail
   (implies (and (natp a) (natp b))
            (equal (equal (+ k a) (+ k b)) (equal a b)))))

(defthm r9-factor-boundary
  (let* ((receipt (r9-receipt row id cfg tail))
         (p (r9-p row id)) (slots (g9-factor-roles p)))
    (implies (and (r9-go row) (r9-bind row cfg) id)
             (iff (nth 6 receipt)
                  (equal tail (g9-prepare slots p cfg)))))
  :hints (("Goal" :in-theory (e/d (r9-receipt r9-bind r9-observed g9-log g9-dispatch
                                              g9-required g9-expected g9-operation)
                                   (g9-factor-roles r9-tail))
           :use (r9-opened r9-headers
                 (:instance r9-tail (inner (r9-inner-bytes row)) (p (r9-p row id))
                            (slots (g9-factor-roles (r9-p row id)))))))
  :rule-classes nil)

(defthm r9-every-transport-stage
  (let* ((rows (r9-observed row id cfg)) (p (r9-p row id)))
    (implies (and (r9-go row) (r9-bind row cfg) id (member-equal actual rows))
             (and (member-equal (car actual) (g9-required p))
                  (equal actual (g9-expected (car actual) p cfg))
                  (equal (nth 10 actual) (g9-operation (car actual) p cfg)))))
  :hints (("Goal" :use (r9-transport-log
                         (:instance g9-each-success (p (r9-p row id))
                                    (rows (r9-observed row id cfg))
                                    (outer (h-get :wire row)) (inner (r9-inner-bytes row)))
                         (:instance g9-stage-details (slot (car actual)) (p (r9-p row id))))))
  :rule-classes nil)
