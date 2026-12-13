;; W6.6. D280-321 (0d6f046), handler B5. Untrusted octet strings.
(in-package "ACL2")
(include-book "../pkg7/header")

(defund wp-at (n x)
  (declare (xargs :guard (natp n)))
  (and (true-listp x) (nth n x)))

(defund wp-object (x)
  (declare (xargs :guard t))
  (and (consp x) (eq (car x) :object)
       (consp (cdr x)) (alistp (cadr x)) (not (cddr x))))

(defund wp-get (name x)
  (declare (xargs :guard t :guard-hints (("Goal" :in-theory (enable wp-object)))))
  (and (wp-object x) (cdr (assoc-equal name (cadr x)))))

;; Keys are compared after unescaping. JSON values never include ACL2 nil.
(defund wp-only (keys x)
  (declare (xargs :guard (true-listp keys)
                  :guard-hints (("Goal" :in-theory (enable wp-object)))))
  (and (wp-object x) (subsetp-equal (strip-cars (cadr x)) keys)))

(defund wp-binary (value)
  (declare (xargs :guard t))
  (mv-let (ok bytes) (r2ps-base64-decode value)
    (and ok (stringp bytes) bytes)))

(defund wp-nonce (value)
  (declare (xargs :guard t))
  (let ((bytes (wp-binary value)))
    (and (stringp bytes) (<= 16 (length bytes)))))

(defund wp-compliance (x)
  (declare (xargs :guard t))
  (let ((token (wp-get "compliance_token" x))
        (proof (wp-get "compliance_proof" x))
        (profile (wp-get "compliance_token_type" x)))
    (if token
        (and (stringp token) (or (not proof) (stringp proof))
             (or (not profile) (stringp profile)))
      (not (or proof profile)))))

;; B0 supplies the expected service and, for replies, the pending nonce.
(defund wp-common-error (outer dir svc echo x)
  (declare (xargs :guard t))
  (let ((nonce (wp-get "nonce" x))
        (digest (wp-get "jwe_hash" x)))
    (cond
     ((not (and (r2ps-json-valuep x) (wp-object x))) :payload-object)
     ((not (equal (wp-get "ver" x) "1.0")) :version)
     ((not (integerp (wp-get "iat" x))) :timestamp)
     ((not (wp-nonce nonce)) :nonce)
     ((not (wp-object (wp-get "data" x))) :data-object)
     ((not (and (stringp outer) (stringp digest)
                (r2ps-check-jwe-hash outer digest))) :header-digest)
     ((eq dir :request)
      (cond ((not (and (stringp svc) (equal (wp-get "type" x) svc))) :service-type)
            ((not (wp-compliance x)) :compliance)
            ((not (wp-only '("ver" "iat" "nonce" "data" "jwe_hash" "type"
                             "compliance_token" "compliance_proof"
                             "compliance_token_type") x)) :request-fields)
            (t nil)))
     ((not (eq dir :response)) :direction)
     ((not (equal nonce echo)) :nonce-echo)
     ((or (wp-get "type" x)
          (not (wp-only '("ver" "iat" "nonce" "data" "jwe_hash") x)))
      :response-fields)
     (t nil))))

(defthm wp-common-binds-header-in-both-directions
  (implies (not (wp-common-error outer dir svc echo x))
           (and (stringp outer)
                (equal (wp-get "jwe_hash" x) (r2ps-jwe-hash outer))
                (wp-nonce (wp-get "nonce" x))
                (integerp (wp-get "iat" x))
                (wp-object (wp-get "data" x))
                (if (equal dir :request)
                    (and (stringp svc) (equal (wp-get "type" x) svc))
                  (and (equal dir :response) (equal (wp-get "nonce" x) echo)
                       (not (wp-get "type" x))))))
  :hints (("Goal" :in-theory (enable wp-common-error r2ps-check-jwe-hash)))
  :rule-classes nil)

(defund wp-payload-text (inner)
  (declare (xargs :guard t))
  (let ((part (wp-at 1 (r2ps-compact-parse :jws inner))))
    (and (character-listp part)
         (mv-let (ok bytes) (r2ps-base64url-decode (str::implode part))
           (and ok bytes)))))

(defund wp-payload (inner)
  (declare (xargs :guard t))
  (r2ps-read-json (wp-payload-text inner)))

;; Gap 9. The same pkg6 decoder is used for both protected headers.
(defthm wp-payload-unique-at-every-depth
  (let ((node (r2ps-json-at path (wp-payload inner))))
    (implies (equal (car node) :object)
             (no-duplicatesp-equal (strip-cars (cadr node)))))
  :hints (("Goal" :in-theory (enable wp-payload)
           :use ((:instance r2ps-read-json-nested-names-unique
                            (text (wp-payload-text inner))))))
  :rule-classes nil)
