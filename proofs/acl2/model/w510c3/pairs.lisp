; W5.10c C3. GOALS 704-722, 1337-1339. Pairing is a harness
; operation. A schedule is fixed before WB-RUN. Locate the challenge
; independently in the complete protected sends, then check the
; actual opening, same-request relation, continuation and end state.
(in-package "ACL2")
(include-book "../w510b/suite")
(include-book "../p4p/policy-view")

; Pair, factor, direction, result class, continuation.
; :ONE has no active session and uses the ordinary home slot.
(defconst *c3p-schedules*
  '(
    (("G3p/one/request/left" "G3p/one/request/right") :one :request :success :follow)
    (("G3p/one/response/left" "G3p/one/response/right") :one :response :success :follow)
    (("G3p/opq/request/left" "G3p/opq/request/right") :opq :request :success :follow)
    (("G3p/opq/response/left" "G3p/opq/response/right") :opq :response :success :follow)
    (("G3p/platform/request/left" "G3p/platform/request/right") :platform :request :success :follow)
    (("G3p/platform/response/left" "G3p/platform/response/right") :platform :response :success :follow)
    (("G3p/managed/request/left" "G3p/managed/request/right") :managed :request :success :follow)
    (("G3p/managed/response/left" "G3p/managed/response/right") :managed :response :success :follow)
    (("G3err/one/left" "G3err/one/right") :one :response :error :follow)
    (("G3err/opq/left" "G3err/opq/right") :opq :response :error :follow)
    (("G3err/platform/left" "G3err/platform/right") :platform :response :error :follow)
    (("G3err/managed/left" "G3err/managed/right") :managed :response :error :follow)
    (("G3policy/opq/left" "G3policy/opq/right") :opq :request :success :displace)
    (("G3revoke/opq/left" "G3revoke/opq/right") :opq :request :success :revoke)))

(defun c3p-target (schedule)
  (if (eq (cadr schedule) :one) 1 3))
(defun c3p-time (i direction)
  (+ (* 4 i) (if (eq direction :response) 1 0)))

; The pre-send test fixes index, direction and byte alphabet. This
; projection uses synthetic order positions, distinct from wall time.
(defun c3p-selection (schedule)
  (let ((i (c3p-target schedule)))
    (list (1- (* 4 i)) i (caddr schedule) "A" "B")))

(defun c3p-req (r) (car (nth 8 r)))
(defun c3p-res (r) (car (nth 11 r)))
(defun c3p-data (wire) (nth 6 (caddr wire)))
(defun c3p-value (wire direction)
  (let ((body (c3p-data wire)))
    (if (eq direction :request)
        (and (eq (caar body) :service) (nth 5 (car body)))
      (cadr body))))

; Enumerate all candidate fields on actual sends. Record their full
; wire terms in the proof projection only, never as public metadata.
(defun c3p-emission (r direction)
  (let* ((wire (if (eq direction :request) (c3p-req r) (c3p-res r)))
         (v (c3p-value wire direction))
         (i (cadr r)))
    (and (stringp v)
         (list (list (c3p-time i direction) i direction v wire)))))
(defun c3p-emissions (rows)
  (if (atom rows) nil
    (append (c3p-emission (car rows) :request)
            (c3p-emission (car rows) :response)
            (c3p-emissions (cdr rows)))))

(defun c3p-bound (schedule rows rightp)
  (let* ((selection (c3p-selection schedule))
         (i (cadr selection)) (direction (caddr selection))
         (r (nth (1- i) rows))
         (hits (c3p-emissions rows)) (hit (car hits))
         (when-sent (car hit)) (bound (1+ when-sent))
         (left (cadddr selection)) (right (nth 4 selection)))
    (and (equal (len hits) 1)
         (not (equal left right)) (equal (length left) (length right))
         (equal (char-code (char left 0)) 65)
         (equal (char-code (char right 0)) 66)
         (equal (cadr hit) i) (eq (caddr hit) direction)
         (equal when-sent (c3p-time i direction))
         (< (car selection) when-sent)
         (<= bound (+ 2 (* 4 (len rows))))
         (equal (nth 4 hit) (if (eq direction :request) (c3p-req r) (c3p-res r)))
         (equal (cadddr hit) (if rightp right left)))))

; Check every transition. Even the registration-wide admin command
; with no wire must advance the history and contribute a policy label.
(defun c3p-at (r i q db)
  (let* ((x (cadddr r)) (now (nth 4 r)) (tag (nth 7 r))
         (request (nth 8 r)) (reply (nth 11 r))
         (rx (nth 9 r)) (auth (nth 10 r)) (old (j-old q db))
         (kind (nth 4 (caddr (car reply)))))
    (and (equal i (cadr r)) (equal q (caddr r)) (equal db (nth 5 r))
         (equal tag (j-tag q x now *j-map* db)) (j-ok tag)
         (equal (nth 6 r) (j-next q x now db))
         (wb-safe-row r)
         (if (j-admin (car x))
             (and (eq tag :revoke) (not request) (not rx) (not reply)
                  (j-admin-ok q x now (jf-state q db)))
           (and request reply auth (cadddr reply)
                (equal i (cadr request))
                (equal rx (wb-receive (nth 6 request) (car request)))
                (equal auth (wb-check rx q old :request db))
                (equal (caddr auth) (list (car x) now))
                (equal (caddr auth) (c3p-data (car request)))
                (equal (cadr auth) (nth 5 request))
                (equal (cadr reply) (wb-receive (nth 6 request) (car reply)))
                (equal (cadddr reply) (wb-check (cadr reply) q old kind db))
                (equal (cadr (cadddr reply)) (cadr auth))
                (equal (car (cadddr reply)) (car auth))
                (equal (caddr (cadddr reply)) (c3p-data (car reply)))
                (equal (car (c3p-data (car reply))) tag)
                (< (caddr reply) (caddr request)))))))

(defun c3p-run (rows i q db)
  (if (atom rows) (null rows)
    (and (c3p-at (car rows) i q db)
         (c3p-run (cdr rows) (1+ i) q (nth 6 (car rows))))))

(defun c3p-end (schedule challenge tail)
  (let* ((q (caddr challenge)) (a (j-old q (nth 5 challenge)))
         (last-row (car (last tail)))
         (pre (nth 5 last-row)) (post (nth 6 last-row))
         (b (j-old q post)) (op (nth 4 schedule)))
    (if (eq op :follow)
        (and (equal (len tail) 1) (equal (nth 7 last-row) (nth 7 challenge))
             (eq (nth 4 (caddr (c3p-res last-row))) :success)
             (equal a b))
      (and (eq (car a) :ordinary) (equal a (j-old q pre))
           (j-eligible a (nth 4 last-row) (j-at q pre))
           (equal (j-erasure (j-at q pre) (j-at q post))
                  (list :server (j-sid a) :session-material))
           (j-past q (j-sid a) post)
           (equal (j-reg *jf-sentinel* pre) (j-reg *jf-sentinel* post))
           (equal (j-reg *wb-peer2* pre) (j-reg *wb-peer2* post))
           (case op
             (:displace
              (and (equal (wb-tags tail) '(:reserve :open))
                   (nth 6 (cadddr last-row))
                   (j-compatible q (cadddr last-row) (nth 4 last-row) (j-reg (car q) pre))
                   (equal (j-gen q pre) (j-gen q post))
                   (equal (nth 4 b) 2)
                   (not (equal (j-sid a) (j-sid b)))))
             (:revoke
              (and (equal (wb-tags tail) '(:revoke))
                   (j-invalid (car q) post)
                   (not b) (not (j-old *jf-f* post)))))))))

(defun c3p-world (schedule spec rows rightp)
  (let* ((factor (cadr schedule))
         (q (if (member-eq factor '(:platform :managed)) *jf-f* *jf-o*))
         (one (eq factor :one))
         (k (1- (c3p-target schedule))) (r (nth k rows))
         (x (cadddr r)) (e (car x)) (mode (if one :1fa :2fa))
         (a (j-old q (nth 5 r))))
    (and (eq (cadr spec) :joint) (null (caddr spec))
         (equal (nth 4 spec) (caar schedule))
         (c3p-run rows 1 q (wb-init nil))
         (equal (len (wb-inputs rows)) (len rows))
         (equal (wb-states rows (wb-init nil)) (j-exec (wb-inputs rows) (wb-init nil)))
         (equal (wb-tags (take k rows))
                (case factor (:one nil) (:opq '(:reserve :open)) (t '(:issue :f-open))))
         (eq (car e) :service) (equal (cadr e) q)
         (equal (nth 4 e) (nth 7 r)) (eq (cadr x) mode)
         (eq (nth 4 (caddr (c3p-res r))) (cadddr schedule))
         (if one (and (null a) (eq (nth 7 r) :public))
           (and (eq (nth 7 r) :private)
                (equal a (cadddr e))
                (j-eligible a (nth 4 r) (j-at q (nth 5 r)))
                (equal (nth 4 a) 1)))
         (c3p-bound schedule rows rightp)
         (c3p-end schedule r (nthcdr (1+ k) rows)))))

; This projection compares only the prescribed symbolic frame. Keep
; the entire independently emitted wire for the later observer proof.
; No physical JOSE sizes, provider behavior or ciphertext law follows.
(defun c3p-frame (wire)
  (and wire
       (list (car wire) (nth 4 (caddr wire))
             (length (or (c3p-value wire (nth 4 (caddr wire))) "")))))
(defun c3p-projection (rows)
  (if (atom rows) nil
    (let ((r (car rows)))
      (cons (list (cadr r) (caddr r) (nth 4 r) (nth 7 r)
                  (c3p-frame (c3p-req r)) (c3p-frame (c3p-res r)))
            (c3p-projection (cdr rows))))))

(defun c3p-compatible (schedule left right)
  (let* ((k (1- (c3p-target schedule)))
         (l (nth k left)) (r (nth k right))
         (a (pv-run (wb-inputs left) (wb-init nil)))
         (b (pv-run (wb-inputs right) (wb-init nil))))
    (and (equal (take k left) (take k right))
         (equal (nth 5 l) (nth 5 r))
         (equal (nth 6 l) (nth 6 r))
         (if (eq (caddr schedule) :request)
             (and (not (equal (c3p-req l) (c3p-req r)))
                  (equal (c3p-res l) (c3p-res r)))
           (and (equal (nth 8 l) (nth 8 r)) (equal (nth 9 l) (nth 9 r))
                (equal (nth 10 l) (nth 10 r))
                (not (equal (c3p-res l) (c3p-res r)))))
         (equal (nthcdr (1+ k) left) (nthcdr (1+ k) right))
         (equal (c3p-projection left) (c3p-projection right))
         (equal (len a) (len left)) (equal (len b) (len right))
         (g3-outputs a) (g3-outputs b) (equal a b))))

(defun c3p-check (schedule)
  (let* ((left (assoc-equal (caar schedule) *wb-cases*))
         (right (assoc-equal (cadar schedule) *wb-cases*))
         (l (wb-case left)) (r (wb-case right)))
    (and (c3p-world schedule left l nil)
         (c3p-world schedule right r t)
         (c3p-compatible schedule l r))))
(defun c3p-checks (schedules)
  (if (atom schedules) t
    (and (c3p-check (car schedules)) (c3p-checks (cdr schedules)))))

(defthm c3p-all-pairs
  (and (equal (strip-cars *c3p-schedules*) *wb-pairs*)
       (equal (len *c3p-schedules*) 14)
       (no-duplicatesp-equal (strip-cars *c3p-schedules*))
       (c3p-checks *c3p-schedules*))
  :rule-classes nil)

; No positive evidence from a changed world, direction, send index,
; repeated binding or a lost suffix.
(defthm c3p-controls
  (let* ((s (nth 3 *c3p-schedules*))
         (l (assoc-equal (caar s) *wb-cases*))
         (rows (wb-case l)))
    (and (c3p-world s l rows nil)
         (not (c3p-bound s rows t))
         (not (c3p-bound (update-nth 2 :request s) rows nil))
         (not (c3p-bound s (update-nth 2 (update-nth 1 4 (nth 2 rows)) rows) nil))
         (not (c3p-bound s (append rows rows) nil))
         (not (c3p-world s l (take 3 rows) nil))))
  :rule-classes nil)

; Numeric projection for Lean. Pair number is one based. Emit a common
; test descriptor, the actual located send, an independent reference
; using the exchange allocator, then all rows including the admin step.
(defun c3p-byte (x)
  (if (and (stringp x) (posp (length x))) (char-code (char x 0)) 0))

(defun c3p-numbers (rows)
  (if (atom rows) nil
    (let* ((r (car rows)) (req (c3p-req r)) (res (c3p-res r))
           (tag (nth 7 r)) (m (car (nth 10 r)))
           (k (nth 4 (caddr res))))
      (append
       (list (cadr r)
             (case tag (:public 1) (:private 2) (:reserve 3) (:open 4)
                   (:issue 5) (:f-open 6) (:revoke 7) (t 0))
             (case m (:1fa 1) (:2fa 2) (t 0))
             (if (eq m :2fa) (nfix (caddr (nth 4 (car req)))) 0)
             (nfix (caddr (nth 5 (caddr req))))
             (c3p-byte (c3p-value req :request))
             (c3p-byte (c3p-value res :response))
             (case k (:success 1) (:error 2) (t 0))
             (nth 4 r))
       (c3p-numbers (cdr rows))))))

(defun c3p-lean-one (s rightp)
  (let* ((key (if rightp (cadar s) (caar s)))
         (rows (wb-case (assoc-equal key *wb-cases*)))
         (sel (c3p-selection s)) (hit (car (c3p-emissions rows)))
         (r (nth (1- (cadr sel)) rows)))
    (append
     (list (1+ (position-equal (car s) *wb-pairs*)) (if rightp 1 0)
           (case (cadr s) (:one 0) (:opq 1) (:platform 2) (t 3))
           (if (eq (caddr s) :request) 0 (if (eq (cadddr s) :error) 2 1))
           (car sel) (cadr sel) (c3p-byte (cadddr sel)) (c3p-byte (nth 4 sel))
           (car hit) (cadr hit) (1+ (car hit))
           (c3p-time (cadr (nth 8 r)) (caddr sel))
           (+ 2 (* 4 (len rows))))
     (c3p-numbers rows))))

(defun c3p-lean (schedules)
  (if (atom schedules) nil
    (cons (c3p-lean-one (car schedules) nil)
          (cons (c3p-lean-one (car schedules) t)
                (c3p-lean (cdr schedules))))))

(defun c3p-join (data)
  (if (atom data) nil (append (car data) (c3p-join (cdr data)))))

(defthm c3p-numeric
  (let ((data (c3p-lean *c3p-schedules*)))
    (and (equal (len data) 28)
         (no-duplicatesp-equal data)
         (nat-listp (c3p-join data))))
  :rule-classes nil)
