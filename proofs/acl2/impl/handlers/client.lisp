;; W7.3. Single-flight development client for the finite S384 fixture.
;; Public constants, deterministic draws, simulated OPAQUE provider.
;; No live credentials. Numbers 1..8 name sends, not receive attempts.
(in-package "ACL2")
(include-book "base")
(include-book "../crypto/messages")
(include-book "std/strings/decimal" :dir :system)

(defconst *hc-value* "example")
(defconst *hc-result* "signed-example")
(defconst *hc-offer* '(71 72 73))
(defconst *hc-record* "UFFS")
(defconst *hc-secret1* (repeat 48 61))
(defconst *hc-secret2* (repeat 48 62))

(defund hc-time (n)
  (declare (xargs :guard t))
  (+ 41 (nfix n)))

(defund hc-nonce (n)
  (declare (xargs :guard t))
  (let ((x (ci-text (list 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 n))))
    (and (stringp x) (r2ps-base64-encode x))))

(defund hc-iv (n)
  (declare (xargs :guard t))
  (list 1 2 3 4 5 6 7 8 9 10 11 n))

(defund hc-mode (n)
  (declare (xargs :guard t))
  (if (member-equal n '(3 7 8)) :2fa :1fa))

(defund hc-task (n)
  (declare (xargs :guard t))
  (if (member-equal n '(1 2 3 4)) "sign" "2fa_update"))

(defund hc-service (n)
  (declare (xargs :guard t))
  (cond ((member-equal n '(3 4)) "private")
        ((member-equal n '(7 8)) "2fa_update")
        (t "create_session")))

(defund hc-phase (n)
  (declare (xargs :guard t))
  (cond ((member-equal n '(1 5 7)) "evaluate")
        ((member-equal n '(2 6 8)) "finalize")
        (t nil)))

;; Binary OPAQUE terms are public tags for contracted messages.
;; The supplied continuation comes from a validated offer.
(defund hc-data (n prior)
  (declare (xargs :guard t))
  (if (member-equal n '(3 4))
      (concatenate 'string "{\"value\":" (h-quote *hc-value*) "}")
    (concatenate 'string
      "{\"protocol\":\"opaque\",\"state\":" (h-quote (hc-phase n))
      ",\"p_data\":"
      (if (equal n 8)
          (concatenate 'string "{\"record\":" (h-quote *hc-record*)
                       ",\"continuation\":" (h-quote (h-get :continuation prior)) "}")
        (h-quote (case n (1 "AQ==") (2 "Aw==") (5 "BQ==") (6 "Bw==")
                   (otherwise "CA=="))))
      (if (member-equal n '(1 5))
          (concatenate 'string ",\"session_duration\":120,\"task\":" (h-quote (hc-task n)))
        "")
      "}")))

(defund hc-coordinate (x)
  (declare (xargs :guard t))
  (let ((s (and (natp x) (ci-text (unpackbv 48 8 x)))))
    (and (stringp s) (r2ps-base64url-encode s))))

(defund hc-header (mode scalar sid)
  (declare (xargs :guard t))
  (if (eq mode :2fa)
      (concatenate 'string
        "{\"typ\":\"r2ps-2fa\",\"alg\":\"dir\",\"enc\":\"A256GCM\",\"cty\":\"jose\",\"kid\":"
        (h-quote sid) "}")
    (let ((p (ci-a-public :s384 scalar)))
      (and (consp p)
           (concatenate 'string
             "{\"typ\":\"r2ps-1fa\",\"cty\":\"jose\",\"alg\":\"ECDH-ES\",\"enc\":\"A256GCM\","
             "\"kid\":\"sek\",\"apu\":" (h-quote (r2ps-base64url-encode *ci-client*))
             ",\"apv\":" (h-quote (r2ps-base64url-encode *ci-context*))
             ",\"epk\":{\"kty\":\"EC\",\"crv\":\"P-384\",\"x\":"
             (h-quote (hc-coordinate (car p))) ",\"y\":" (h-quote (hc-coordinate (cdr p)))
             "}}")))))

(defund hc-payload (n header data)
  (declare (xargs :guard t :guard-hints (("Goal" :in-theory (enable hc-time)))))
  (and (stringp data) (stringp header)
       (concatenate 'string
         "{\"ver\":\"1.0\",\"iat\":" (str::natstr (hc-time n))
         ",\"nonce\":" (h-quote (hc-nonce n))
         ",\"jwe_hash\":" (h-quote (ci-bind-exec (wp-print (list header "" "" "" ""))))
         ",\"type\":" (h-quote (hc-service n)) ",\"data\":" data "}")))

(defund hc-wire (n prior)
  (declare (xargs :guard t))
  (let* ((mode (hc-mode n))
         (scalar (+ 100 (nfix n)))
         (header (hc-header mode scalar (h-get :sid prior)))
         (body (hc-payload n header (hc-data n prior)))
         (inner (ci-jws-exec :csk "ES384" 37 *ci-jreq* body))
         (key (if (eq mode :2fa) (h-get :key prior)
                (ci-a-cek :s384 :request scalar (ci-a-public :s384 #x13)
                          (ci-bytes *ci-client*) (ci-bytes *ci-context*)))))
    (ci-wrap-exec key (hc-iv n) header inner)))

;; Admission to each send is local. Stage 4 is a separately labelled
;; negative test. It is never a continuation of an accepted service.
(defund hc-ready (n prior)
  (declare (xargs :guard t :guard-hints (("Goal" :in-theory (enable hc-time)))))
  (and (not (h-get :pending prior))
       (case n
         ((1 4 5) (not prior))
         ((2 6) (and (equal (h-get :stage prior) (if (equal n 2) 1 5))
                     (equal (h-get :task prior) (hc-task n))
                     (wp-p-text (h-get :sid prior))
                     (not (h-get :key prior))))
         ((3 7 8)
          (let ((limit (h-get :expires prior)))
            (and (equal (h-get :stage prior) (case n (3 2) (7 6) (otherwise 7)))
                 (equal (h-get :task prior) (hc-task n))
                 (wp-p-text (h-get :sid prior))
                 (integerp limit) (< (hc-time n) limit)
                 (or (not (equal n 8)) (wp-p-text (h-get :continuation prior))))))
         (otherwise nil))))

(defund hc-config (n prior)
  (declare (xargs :guard t))
  (let ((direct (eq (hc-mode n) :2fa)) (sid (h-get :sid prior)))
    (wp-config :response (hc-mode n) (hc-service n)
               (and (hc-phase n) "opaque") (hc-phase n)
               *ci-client* *ci-context* (if direct sid "cak") (and (not direct) "P-384")
               "ssk" "ES384" nil (hc-nonce n) sid (hc-task n))))

(defund hc-send (n prior)
  (declare (xargs :guard t :guard-hints (("Goal" :in-theory (enable hc-time)))))
  (and (hc-ready n prior)
       (let ((wire (hc-wire n prior)))
         (and (stringp wire)
              (list (list (cons :pending n) (cons :deadline (+ 30 (hc-time n)))
                          (cons :cfg (hc-config n prior)) (cons :prior prior))
                    wire)))))

;; The ideal client confirmation provider recognizes only this fixture's
;; KE2 for its pending KE1. Only a later final reply can install a key.
(defund hc-provisional (n d)
  (declare (xargs :guard t))
  (let ((sid (wp-get "session_id" d)))
    (and (wp-p-text sid)
         (equal (ci-bytes (wp-binary (wp-get "p_data" d)))
                (if (equal n 1) '(2) '(6)))
         (list (cons :stage n) (cons :sid sid) (cons :task (hc-task n))))))

(defund hc-admit (n cfg d now)
  (declare (xargs :guard t :guard-hints (("Goal" :in-theory (enable hc-time)))))
  (let ((expires (wp-get "session_expiration_time" d))
        (sid (wp-sid cfg)))
    (and (equal (wp-get "p_data" d) :null)
         (equal (wp-get "session_id" d) sid)
         (equal (wp-get "task" d) (wp-task cfg))
         (integerp expires) (natp now) (< now expires)
         (<= expires (+ 120 (hc-time n)))
         (let ((key (ci-d-opaque-exec
                      :s384 (if (equal n 2) *hc-secret1* *hc-secret2*)
                      (ci-bytes (wp-binary (wp-echo cfg)))
                      (ci-bytes *ci-context*) (ci-bytes *ci-client*) (ci-bytes sid))))
           (and (equal (len key) 32)
                (list (cons :stage n) (cons :sid sid) (cons :key key)
                      (cons :task (wp-task cfg)) (cons :expires expires)))))))

(defund hc-success (n prior cfg d now)
  (declare (xargs :guard t))
  (case n
    ((1 5) (hc-provisional n d))
    ((2 6) (hc-admit n cfg d now))
    (3 (and (equal (wp-get "value" d) *hc-result*)
            (list (cons :stage n) (cons :delivered (wp-get "value" d)))))
    (7 (let* ((offer (wp-get "p_data" d)) (cont (wp-get "continuation" offer)))
         (and (equal (ci-bytes (wp-binary (wp-get "response" offer))) *hc-offer*)
              (wp-p-text cont)
              (h-put :stage 7 (h-put :continuation cont prior)))))
    (8 (and (equal (wp-get "p_data" d) :null)
            (list (cons :stage n) (cons :confirmed *hc-record*))))
    (otherwise nil)))

;; No server state enters this check. Use the local pending route, time,
;; CAK or session CEK, and SSK. ci-process verifies nonce, suite, digest,
;; protected kid, schema, and final task and id. Success replaces the
;; sole pending entry. nil indicates no acceptance, not consumption.
(defund hc-receive (pending reply now)
  (declare (xargs :guard t))
  (let* ((n (h-get :pending pending)) (deadline (h-get :deadline pending))
         (prior (h-get :prior pending)) (cfg (h-get :cfg pending)))
    (and (hc-ready n prior) (equal (hc-config n prior) cfg)
         (natp now) (natp deadline) (< now deadline) (stringp reply)
         (let* ((material (if (eq (wp-mode cfg) :2fa) (h-get :key prior) #x1d))
                (out (ci-process pending n cfg :ssk *ci-ssk* material reply nil))
                (view (wp-at 3 (wp-at 1 out))))
           (and (eq (wp-at 0 out) :parsed)
                (eq (wp-at 0 view) :success)
                (hc-success n prior cfg (wp-at 10 view) now))))))

(defthm hc-unmatched-or-expired
  (implies (or (not (h-get :pending pending)) (not (natp now))
               (not (natp (h-get :deadline pending)))
               (<= (h-get :deadline pending) now))
           (not (hc-receive pending reply now)))
  :hints (("Goal" :in-theory (enable hc-receive hc-ready)))
  :rule-classes nil)

;; Successful single-flight transitions remove the pending entry,
;; including those carrying the last protected reply under a retired key.
(local
 (defthm hc-simple-results
   (and (not (h-get :pending (hc-provisional n d)))
        (not (h-get :pending (hc-admit n cfg d now)))
        (not (h-get :pending (list (cons :stage n) (cons :delivered value))))
        (not (h-get :pending (list (cons :stage n) (cons :confirmed value)))))
   :hints (("Goal" :in-theory (enable hc-provisional hc-admit h-get h-map)))))

(defthm hc-accept-consumes
  (not (h-get :pending (hc-receive pending reply now)))
  :hints (("Goal" :in-theory (enable hc-receive hc-success hc-ready)))
  :rule-classes nil)

(local
 (defthm hc-parsed-tag
   (implies (eq (wp-at 0 out) :parsed) (eq (car out) :parsed))
   :hints (("Goal" :in-theory (enable wp-at)))))

(local
 (defthm hc-typed-reply
   (implies (and (wp-message-p cfg m) (equal (wp-gamma m) (list reply inner))
                 (eq (wp-dir cfg) :response))
            (and (wp-alpha cfg reply inner)
                 (equal (wp-get "nonce" (wp-payload inner)) (wp-echo cfg))))
   :hints (("Goal" :in-theory (enable wp-message-p wp-gamma wp-alpha wp-error)
            :use ((:instance wp-alpha-payload (outer reply)))))))

(local
 (defthm hc-parsed-reply
   (let* ((out (ci-process pending n cfg :ssk *ci-ssk* material reply nil))
          (key (ci-resolve cfg material reply)) (inner (ci-decrypt-exec key reply)))
     (implies (and (eq (wp-dir cfg) :response) (eq (wp-at 0 out) :parsed))
              (and key inner (ci-verify-inner cfg :ssk *ci-ssk* inner)
                   (wp-alpha cfg reply inner)
                   (equal (wp-get "nonce" (wp-payload inner)) (wp-echo cfg))
                   (equal (wp-get "jwe_hash" (wp-payload inner)) (ci-bind-exec reply)))))
   :hints (("Goal"
            :use ((:instance ci-process-checked
                             (prior pending) (ticket n) (role :ssk)
                             (pk *ci-ssk*) (wire reply) (verifier nil))
                  (:instance hc-parsed-tag
                             (out (ci-process pending n cfg :ssk *ci-ssk* material reply nil)))
                  (:instance hc-typed-reply
                             (m (cadr (ci-process pending n cfg :ssk *ci-ssk* material reply nil)))
                             (inner (ci-decrypt-exec (ci-resolve cfg material reply) reply))))))
   :rule-classes nil))

(local
 (defthm hc-response-route
   (and (equal (wp-dir (hc-config n prior)) :response)
        (equal (wp-echo (hc-config n prior)) (hc-nonce n)))
   :hints (("Goal" :in-theory (enable wp-at hc-config)))))

;; Proven local receive checks, conditional on the supplied pending
;; record. This does not claim global uniqueness or remote origin.
(defthm hc-accepted-reply
  (let* ((n (h-get :pending pending)) (prior (h-get :prior pending))
         (cfg (hc-config n prior))
         (material (if (eq (wp-mode cfg) :2fa) (h-get :key prior) #x1d))
         (key (ci-resolve cfg material reply))
         (inner (ci-decrypt-exec key reply)))
    (implies (hc-receive pending reply now)
             (and (equal (h-get :cfg pending) cfg)
                  (natp now) (< now (h-get :deadline pending))
                  key inner (ci-verify-inner cfg :ssk *ci-ssk* inner)
                  (wp-alpha cfg reply inner)
                  (equal (wp-get "nonce" (wp-payload inner)) (hc-nonce n))
                  (equal (wp-get "jwe_hash" (wp-payload inner)) (ci-bind-exec reply)))))
  :hints (("Goal" :in-theory (enable hc-receive)
           :use ((:instance hc-parsed-reply
                            (n (h-get :pending pending))
                            (cfg (h-get :cfg pending))
                            (material (if (eq (wp-mode (h-get :cfg pending)) :2fa)
                                          (h-get :key (h-get :prior pending)) #x1d))))))
  :rule-classes nil)

;; The activated session is the one confirmed by the protected reply.
;; The input secret is the corresponding local OPAQUE fixture output.
(defthm hc-admission-agrees
  (let* ((client (hc-admit n cfg d now)) (sid (wp-sid cfg))
         (expires (wp-get "session_expiration_time" d)))
    (implies client
             (and (equal (h-get :sid client) sid)
                  (equal (wp-get "session_id" d) sid)
                  (equal (h-get :task client) (wp-task cfg))
                  (equal (wp-get "task" d) (wp-task cfg))
                  (equal (h-get :expires client) expires)
                  (< now expires) (<= expires (+ 120 (hc-time n)))
                  (equal (len (h-get :key client)) 32)
                  (equal (h-get :key client)
                         (ci-d-opaque-exec
                          :s384 (if (equal n 2) *hc-secret1* *hc-secret2*)
                          (ci-bytes (wp-binary (wp-echo cfg)))
                          (ci-bytes *ci-context*) (ci-bytes *ci-client*) (ci-bytes sid))))))
  :hints (("Goal" :in-theory (enable hc-admit h-get h-map)))
  :rule-classes nil)
