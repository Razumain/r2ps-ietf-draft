;; W7.4b. One uniform receive observation. Use the existing W7.3
;; single-flight clients verbatim. Only the standalone OPAQUE
;; registration fixture takes the adapter's explicit deadline.
(in-package "ACL2")
(include-book "registration")
(include-book "shape")

(defund rx-delivery (kind n prior limit reply now)
  (case kind
    (:registration (rx-reg-delivery n prior limit reply now))
    (:opaque (r4-delivery nil n prior reply now))
    (:fido2 (r4-delivery t n prior reply now))
    (otherwise nil)))

(defthm rx-evidence
  (let ((x (rx-delivery kind n prior limit reply now)))
    (implies x
             (and (natp now) (natp (r4-end x)) (< now (r4-end x))
                  (equal (h-get :reply x) reply) (equal (h-get :now x) now)
                  (h-get :next x) (not (h-get :pending (h-get :next x)))
                  (wp-alpha (r4-cfg x) reply (h-get :inner x))
                  (ci-verify-inner (r4-cfg x) :ssk *ci-ssk* (h-get :inner x))
                  (equal (wp-get "jwe_hash" (wp-payload (h-get :inner x)))
                         (ci-bind-exec reply)))))
  :hints (("Goal" :in-theory (enable rx-delivery)
           :use ((:instance rx-reg-evidence (deadline limit))
                 (:instance r4-delivery-evidence (f nil))
                 (:instance r4-delivery-evidence (f t))
                 (:instance r4-client-schema (f nil))
                 (:instance r4-client-schema (f t)))))
  :rule-classes nil)

;; These are consequences of the three authentic send constructions,
;; not guards supplied by the untrusted receiver of the packet.
(defund rx-profile (cfg n)
  (and (eq (wp-dir cfg) :response)
       (equal (wp-client cfg) *ci-client*) (equal (wp-ctx cfg) *ci-context*)
       (equal (wp-signer cfg) "ssk") (equal (wp-alg cfg) "ES384")
       (equal (wp-echo cfg) (hc-nonce n))
       (or (not (equal (wp-mech cfg) "fido2"))
           (equal (wp-fido-curve cfg) "P-384"))))

(local
 (defthm rx-source-profile
   (and (rx-profile (hc-config n prior) n)
        (rx-profile (hfc-config n prior) n)
        (rx-profile (rx-reg-config n) n))
   :hints (("Goal" :in-theory (enable rx-profile hc-config hfc-config
                                       rx-reg-config wp-at)))))

(local
 (defthm rx-sent-proof
   (let ((pair (case kind
                 (:registration (rx-reg-send n prior limit))
                 (:opaque (hc-send n prior))
                 (:fido2 (hfc-send n prior)))))
     (implies pair
              (and (stringp (wp-at 1 pair))
                   (equal (h-get :pending (wp-at 0 pair)) n)
                   (rx-profile (h-get :cfg (wp-at 0 pair)) n))))
   :hints (("Goal" :in-theory (enable hc-send hfc-send rx-reg-send wp-at h-get h-map)))
   :rule-classes nil))

(local
 (defthm rx-empty
   (and (not (r4-receive f nil reply now))
        (not (rx-reg-receive nil reply now)))
   :hints (("Goal" :in-theory (enable r4-receive rx-reg-receive
                                       hc-receive hfc-receive)))))

(defthm rx-delivery-sent
  (let ((x (rx-delivery kind n prior limit reply now)))
    (implies x
             (and (stringp (h-get :send x))
                  (equal (h-get :pending (h-get :pending x)) n)
                  (rx-profile (r4-cfg x) n))))
  :hints (("Goal" :use rx-sent-proof
           :in-theory (enable rx-delivery rx-reg-delivery r4-delivery
                              r4-send r4-cfg h-get h-map)))
  :rule-classes nil)

(local
 (defthm rx-open-protected
   (implies (r2ps-open-compact :jwe wire)
            (r4-protected wire))
   :hints (("Goal" :in-theory (e/d (r4-protected r2ps-open-compact wp-at)
                                     (r2ps-compact-parse r2ps-base64url-decode
                                      r2ps-read-jose-header))))
   :rule-classes nil))

(local
 (defthm rx-open-parts
   (implies (consp (r2ps-open-compact :jwe wire))
            (and (r2ps-compact-parse :jwe wire)
                 (true-listp (r2ps-compact-parse :jwe wire))))
   :hints (("Goal" :in-theory (e/d (r2ps-open-compact)
                                     (r2ps-compact-parse r2ps-base64url-decode
                                      r2ps-read-jose-header))
            :use ((:instance r2ps-compact-parse-sound (kind :jwe)))))
   :rule-classes nil))

(local
 (defthm rx-encoded-width
   (equal (len (wp-encode xs)) (len xs))
   :hints (("Goal" :induct (wp-encode xs)))))

(local
 (defthm rx-third-string
   (implies (and (string-listp xs) (equal (len xs) 5))
            (and (true-listp xs) (stringp (nth 2 xs))))
   :hints (("Goal" :in-theory (enable string-listp)
            :expand ((len xs) (len (cdr xs)) (len (cddr xs))
                     (nth 2 xs) (nth 1 (cdr xs)) (nth 0 (cddr xs))
                     (string-listp xs) (string-listp (cdr xs)) (string-listp (cddr xs)))))
   :rule-classes nil))

(defthm rx-opened
  (implies (consp (r2ps-open-compact :jwe wire))
           (and (r4-protected wire) (stringp (r4-iv wire))))
  :hints (("Goal" :in-theory (e/d (r4-iv wp-at wp-octets-p r2ps-compact-parts-p)
                                      (wp-print-read))
           :use (rx-open-protected rx-open-parts
                 (:instance wp-print-read (kind :jwe))
                 (:instance rx-third-string (xs (wp-read :jwe wire))))))
  :rule-classes nil)
