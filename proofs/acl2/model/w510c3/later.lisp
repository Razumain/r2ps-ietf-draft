; W5.10c C3. GOALS 724-733 and 1338. Check the executions, including
; the terminal reply. No new endpoint cleanup or disclosure is inferred
; from the scenario names. These are non-closure results.
(in-package "ACL2")
(include-book "../w510b/events")
(include-book "../p4p/projection-onefa")

(defun c3l-events (names events)
  (if (atom events) nil
    (if (member-equal (caar events) names)
        (cons (car events) (c3l-events names (cdr events)))
      (c3l-events names (cdr events)))))

; Check every actual exchange in both directions. The signed request
; supplies the operation. Include the step argument, time, verification,
; nonce, response class, exact ciphertext, route and next store.
(defun c3l-exchange (r seed i db)
  (let* ((q (caddr r)) (x (cadddr r)) (now (nth 4 r))
         (a (j-old q db)) (p (nth 8 r)) (rx (nth 9 r)) (req (nth 10 r))
         (reply (nth 11 r)) (ans (cadddr reply)) (tag (nth 7 r))
         (mode (cadr x)) (nonce (list seed :nonce i))
         (route (list (wb-context q) (wb-client q))))
    (and (equal (cadr r) i) (equal (nth 5 r) db)
         (equal (nth 6 r) (j-next q x now db))
         (j-ok tag) (equal tag (j-tag q x now *j-map* db))
         (equal (cadr p) i) (equal (nth 6 p) route)
         (equal (cadddr p) a)
         (equal (car p) (wb-seal q a mode :request nonce (list (car x) now)
                                 (list seed :request i)))
         (equal rx (wb-receive route (car p)))
         req (equal req (wb-check rx q a :request db))
         (equal (car req) mode) (equal (cadr req) nonce)
         (equal (caddr req) (list (car x) now))
         (equal (car reply) (wb-seal q a mode :success nonce (caddr ans)
                                     (list seed :response i)))
         (equal (cadr reply) (wb-receive route (car reply)))
         (equal (caddr reply) now) (< now (caddr p))
         ans (equal ans (wb-check (cadr reply) q a :success db))
         (equal (car ans) mode) (equal (cadr ans) nonce)
         (equal (car (caddr ans)) tag))))
(defun c3l-run (rows seed i db)
  (if (atom rows) t
    (and (c3l-exchange (car rows) seed i db)
         (c3l-run (cdr rows) seed (1+ i) (nth 6 (car rows))))))
(defun c3l-publications (rows)
  (if (atom rows) nil
    (list* (car (nth 8 (car rows))) (car (nth 11 (car rows)))
           (c3l-publications (cdr rows)))))

; Distinguish the two directions on the checked plaintext of a service
; step. The final END notice must not be used as the tested response.
(defun c3l-target (r seed dir mode)
  (let* ((x (cadddr r)) (e (car x)) (fresh (list seed :private (cadr r)))
         (req (nth 5 e)) (ans (cadr (caddr (cadddr (nth 11 r))))))
    (and (eq (car e) :service) (eq (cadr x) mode)
         (eq (nth 4 e) (if (eq mode :1fa) :public :private))
         (equal (cadr e) (caddr r))
         (equal (caddr e) (j-gen (caddr r) (nth 5 r)))
         (equal req (and (eq dir :request) fresh))
         (equal ans (and (eq dir :response) fresh)))))

; Examine the entire event list. The scenario's ERASE and LATE tokens
; are not inputs to WB-RUN. Missing exposure events do not simulate
; a successful disclosure whose view happens to reveal nothing.
(defun c3l-base (key rows events)
  (and (consp rows) (wb-all-safe rows)
       (c3l-run rows key 1 (wb-init nil))
       (equal (tx-frame events) (c3l-publications rows))
       (not (c3l-events '("LongTermExposure" "DBLeak" "ExtractDevice"
                          "LeakFactor" "RevealSession" "ServerControl"
                          "ClientControl" "SignAccess") events))))

; With no Erase row at either endpoint, the Phase 4 P material map
; is empty for both. The Package C sender-exposure interface would
; therefore retain the wrapping key. That output is hypothetical.
(defun c3l-one (key dir)
  (let* ((rows (wb-case (assoc-equal key *wb-cases*)))
         (events (wb-events rows 1)) (r (car rows))
         (w (car (if (eq dir :request) (nth 8 r) (nth 11 r))))
         (b (list (caddr r) dir w)) (epk (nth 4 (car w)))
         (k (cadr w)) (ss (list :shared k))
         (erasures (c3l-events '("Erase") events))
         (c (p4g-map :client b k ss epk 1 nil))
         (s (p4g-map :server b k ss epk 1 nil)))
    (and (c3l-base key rows events)
         (equal (wb-tags rows) '(:public))
         (c3l-target r key dir :1fa)
         (equal epk (list key dir 1)) (eq (car k) :ecdh-es)
         (not erasures) (not c) (not s)
         (not (g3-clean dir b c s 2))
         (equal (g3-onefa-output dir b k c s 2)
                (list (list (if (eq dir :request) :csk :ssk) b) k)))))

(defthm c3l-one-absent
  (and (c3l-one "G3later1/one/request" :request)
       (c3l-one "G3later1/one/response" :response))
  :rule-classes nil)

; Check the policy-side P2 equality on the actual service prestate and
; poststate. Keep the final END as a separate transition. Application
; consumption and physical copy retirement require independent evidence.
(defun c3l-policy (row)
  (let* ((q (caddr row)) (x (cadddr row)) (e (car x))
         (now (nth 4 row)) (pre (nth 5 row)) (post (nth 6 row))
         (left (j-call q (caddr e) (cadddr e) (nth 5 e)
                       (caddr x) (cadddr x) (nth 4 x)))
         (right (j-call q (caddr e) (cadddr e) :other-value
                        (caddr x) (cadddr x) (nth 4 x))))
    (and (equal (take 5 x) left)
         (not (equal left right))
         (equal (j-next q left now pre) post)
         (equal (j-next q right now pre) post)
         (equal (j-public-view q left now pre)
                (j-public-view q right now pre)))))

; The wire-level export serializes the server Erase before the last
; response emission in commit 4. This order does not determine when
; that response was constructed. Do not equate server retirement with
; client cleanup after consuming the protected end notice.
(defun c3l-end-events (events)
  (c3l-events '("SessionEnded" "Erase" "ServerResponseSent"
                "ResponseAcceptedAndConsumed") events))
(defun c3l-end (rows events)
  (let* ((service (caddr rows)) (r (cadddr rows)) (q (caddr r))
         (pre (nth 5 r)) (post (nth 6 r)) (a (j-old q pre)) (sid (j-sid a))
         (finish (nthcdr 6 (c3l-end-events events)))
         (erase (cadr finish)))
    (and sid (equal q (caddr service)) (equal q (caddr (cadr rows)))
         (equal a (j-old q (nth 6 (cadr rows))))
         (equal a (j-old q (nth 5 service)))
         (equal a (cadddr (car (cadddr service))))
         (equal (car (cadddr r)) (list :end q (j-gen q pre) a))
         (eq (cadr (cadddr r)) :2fa)
         (not (j-old q post)) (j-past q sid post)
         (equal (j-erasure (j-at q pre) (j-at q post))
                (list :server sid :session-material))
         (equal (strip-cars finish)
                '("SessionEnded" "Erase" "ServerResponseSent" "ResponseAcceptedAndConsumed"))
         (equal (c3l-events '("Erase") events) (list erase))
         (equal erase (wb-event r "Erase" (list 1 (nth 4 a) 1 (nth 4 a)) nil))
         (equal (nth 8 (caddr finish)) (list (car (nth 11 r))))
         (equal (nth 7 (caddr finish)) (cadr r))
         (equal (nth 7 (cadddr finish)) (cadr r)))))

; Even granting the unique server observation as a CP Erase on this
; binding, no client observation is present. This upper bound on the
; available erase labels is not a matched CP execution.
(defun c3l-two (key dir factor)
  (let* ((spec (assoc-equal key *wb-cases*)) (rows (wb-case spec))
         (events (wb-events rows 1)) (r (cadddr rows)) (q (caddr r))
         (a (j-old q (nth 5 r)))
         (b (list (j-sid a) (wb-client q) (wb-context q) (caddr a) factor))
         (erasures (c3l-events '("Erase") events))
         (upper (and (equal (cadar erasures) "server")
                     (list (list :erase-server b)))))
    (and (c3l-base key rows events)
         (equal (wb-tags rows)
                (if (eq factor :opaque) '(:reserve :open :private :end)
                  '(:issue :f-open :private :end)))
         (eq (cadr q) factor)
         (c3l-target (caddr rows) key dir :2fa)
         (c3l-policy (caddr rows))
         (c3l-end rows events)
         (cp-erased :server b upper)
         (not (p4g-last :erase :client b upper))
         (not (p4g-certificate :client b upper))
         (not (cp-both-erased b upper))
         (not (cp-order b (cons (list :later b) upper))))))

(defthm c3l-opaque-limits
  (and (c3l-two "G3later2/opq/request" :request :opaque)
       (c3l-two "G3later2/opq/response" :response :opaque))
  :rule-classes nil)

(defthm c3l-fido-limits
  (and (c3l-two "G3later2/platform/request" :request :fido2)
       (c3l-two "G3later2/platform/response" :response :fido2)
       (c3l-two "G3later2/managed/request" :request :fido2)
       (c3l-two "G3later2/managed/response" :response :fido2))
  :rule-classes nil)

; Inserting match, completion and final-use evidence alone cannot
; make up for a missing client erase. This holds for arbitrary CP
; prefixes, independently of how any server evidence is translated.
(defthm c3l-client-required
  (implies (and (cp-disclosure b event)
                (not (p4g-last :erase :client b post)))
           (not (cp-tail-ok b (cons event post))))
  :hints (("Goal"
           :use ((:instance p4g-before-exposure
                            (post (cons event post)) (n 0)))
           :in-theory (e/d (p4g-certificate)
                           (cp-tail-ok cp-disclosure p4g-last ra-at))))
  :rule-classes nil)

; Endpoint evidence is also necessary at both cuts in the asymmetric
; 1FA schedule. The timestamps may differ. The projected batches may
; contain arbitrary additional material.
(defthm c3l-material-required
  (let ((c (p4g-map :client b key shared epk i batches))
        (s (p4g-map :server b key shared epk j batches)))
    (implies (g3-clean dir b c s at)
             (and (p4g-marked :client b key shared i batches)
                  (p4g-marked :server b key shared j batches)
                  (implies (eq dir :request)
                           (p4g-field :client b :ephemeral epk i batches))
                  (implies (eq dir :response)
                           (p4g-field :server b :ephemeral epk j batches)))))
  :hints (("Goal" :in-theory (e/d (g3-clean)
                                   (p4g-map p4g-marked p4g-field
                                    g3-cleared g3-endpoint))))
  :rule-classes nil)

; The input plans differ only in allocation seed and key name.
; They cannot supply distinct provider histories on their own.
(defthm c3l-same-provider-plan
  (and (equal (cadddr (assoc-equal "G3later2/platform/request" *wb-cases*))
              (cadddr (assoc-equal "G3later2/managed/request" *wb-cases*)))
       (equal (cadddr (assoc-equal "G3later2/platform/response" *wb-cases*))
              (cadddr (assoc-equal "G3later2/managed/response" *wb-cases*))))
  :rule-classes nil)

; Match EC12-ROWS ids before filtering. The first entry carries the
; unfiltered length. Include the four Erase arguments. Any exposure
; must leave a position in the projection, regardless of its contents.
(defun c3l-code (name)
  (cond ((equal name "Erase") 1)
        ((equal name "LongTermExposure") 2)
        ((equal name "DBLeak") 3)
        ((member-equal name
            '("ExtractDevice" "SignAccess" "UVOp" "DepwdOp" "LeakFactor"
              "ServerControl" "RevealSession" "OobCompromise"
              "AdminCompromise" "ClientControl" "TrustLoss")) 4)))
(defun c3l-positions (events i)
  (if (atom events) nil
    (let* ((e (car events)) (k (c3l-code (car e)))
           (rest (c3l-positions (cdr events) (1+ i))))
      (if k
          (cons (list* (nth 7 e) i k (and (equal k 1) (cadddr e))) rest)
        rest))))
(defun c3l-lean (key)
  (let* ((spec (assoc-equal key *wb-cases*))
         (events (wb-events (wb-case spec) 1)))
    (cons (list (len events)) (c3l-positions events 1))))

(defthm c3l-exported
  ; The W5.10b correction removes one extraneous row at each
  ; non-service commit. Preserve the exact IDs of each renderer.
  (let* ((one '((15)))
         (old (equal (car (c3l-lean "G3later2/opq/request")) '(65)))
         (opq (if old '((65) (4 59 1 1 1 1 1)) '((62) (4 57 1 1 1 1 1))))
         (fido (if old '((63) (4 57 1 1 1 1 1)) '((60) (4 55 1 1 1 1 1)))))
    (and (equal (c3l-lean "G3later1/one/request") one)
         (equal (c3l-lean "G3later1/one/response") one)
         (equal (c3l-lean "G3later2/opq/request") opq)
         (equal (c3l-lean "G3later2/opq/response") opq)
         (equal (c3l-lean "G3later2/platform/request") fido)
         (equal (c3l-lean "G3later2/platform/response") fido)
         (equal (c3l-lean "G3later2/managed/request") fido)
         (equal (c3l-lean "G3later2/managed/response") fido)))
  :rule-classes nil)
