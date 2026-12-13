; Ground the observation on the entire execution, not a local fixture.
(in-package "ACL2")
(include-book "projection")

(defconst *we-expected*
  '("G3later2/opq/request"
    "G3later2/opq/response"
    "G3later2/platform/request"
    "G3later2/platform/response"
    "G3later2/managed/request"
    "G3later2/managed/response"
    "G4update/opq"
    "G4update/platform"
    "G4update/managed"
    "G7update/opq"
    "G7update/platform"
    "G7update/managed"
    "G8b/opq"
    "G8b/platform"
    "G8b/managed"))

(defthm we-inventory
  (and (equal (len *wb-cases*) 178)
       (equal (we-keys *wb-cases*) *we-expected*))
  :rule-classes nil)

(defun we-index (event xs)
  (- (len xs) (len (member-equal event xs))))

; Independent scan of server CX operations, before any rendering.
; Count even an unsuccessful incoming direct-channel check. A reply
; contributes one server seal. WB-ANSWER's later open is client-side.
; WB-LIFE and WB-REPLY only render data, neither performs a CX operation.
(defun we-server-uses (rows)
  (if (atom rows) nil
    (let* ((r (car rows)) (rx (cdr (nth 9 r))) (wire (car (nth 11 r))))
      (append (and (eq (caar rx) :r2ps-2fa)
                   (list (list :check (cadr r) (cadr rx) rx)))
              (and (eq (caar wire) :r2ps-2fa)
                   (list (list :seal (cadr r) (cadr wire) wire)))
              (we-server-uses (cdr rows))))))

; The final seven entries must be the constructed packet (its last
; server CEK use), retirement, publication, erasure, network view,
; receipt and consumption. No inferred client erasure. In particular,
; a prior 1FA retirement in G8b cannot discharge these requirements.
(defun we-order (spec xs)
  (let* ((rows (wb-case spec)) (r (car (last rows)))
         (q (caddr r)) (old (j-old q (nth 5 r))) (run (nth 4 old))
         (i (cadr r)) (p (nth 8 r)) (a (nth 11 r)) (wire (car a))
         (original (wb-events rows 1))
         (rx (1+ (we-index (car (last (wb-named "RequestReceived" original))) original)))
         (life (wb-life r rx)) (end (car life)) (erase (cadr life))
         (seal (we-construction (nth 4 spec) r))
         (k (we-index seal xs)) (sent (nth (+ k 2) xs))
         (stripped (we-strip xs)) (rep (wb-reply r rx (+ k 2)))
         (obs (nth (+ k 4) xs)) (recv (nth (+ k 5) xs))
         (consume (nth (+ k 6) xs)))
    (and (wb-all-safe rows) (equal (we-selected rows) (list r))
         (equal (len rows) i) (not (nth 12 r))
         seal (equal (wb-named :seal xs) (list seal))
         (equal (nth k xs) (list :seal i (wb-context q) (j-sid old) (we-cek q old) wire))
         (equal (last (we-server-uses rows))
                (list (list :seal i (list :dir (nth 4 seal)) (nth 5 seal))))
         (equal (+ k 7) (len xs))
         (equal end (wb-event r "SessionEnded" (list run "ended" (nth 4 r)) nil))
         (equal erase (wb-event r "Erase" (list 1 run 1 run) nil))
         (equal (nth (+ k 1) xs) end) (equal (nth (+ k 3) xs) erase)
         (< k (we-index end xs)) (< k (we-index erase xs))
         (equal sent (car rep))
         (equal sent (wb-published r "ServerResponseSent" "server"
                                   (list rx (cadr p) nil nil) wire))
         (equal obs (cadr rep)) (equal (nth 3 obs) (list "network" (+ k 2) nil))
         (equal recv (caddr rep)) (equal (car recv) "ResponseReceived")
         (equal (car consume) "ResponseAcceptedAndConsumed")
         (equal (nth 3 consume) (list (+ k 5) i i (caddr a)))
         (if (eq (nth 7 r) :install)
             (and (equal (car (caddr life)) "GenerationChange")
                  (member-equal (caddr life) xs) (< (we-index (caddr life) xs) k))
           (eq (nth 7 r) :end))
         (equal (len stripped) (len original))
         (equal (tx-frame stripped) (tx-frame original))
         (equal (wb-named "Erase" stripped) (wb-named "Erase" original))
         (equal (wb-named "SessionEnded" stripped) (wb-named "SessionEnded" original))
         (equal (wb-named "ResponseAcceptedAndConsumed" stripped)
                (wb-named "ResponseAcceptedAndConsumed" original)))))

(defun we-final (key)
  (let* ((s (assoc-equal key *wb-cases*)) (xs (we-trace s)))
    (and (we-order s xs) (we-side s)
         (not (we-order s (wb-events (wb-case s) 1))))))

(defthm we-g3later2-opq-request
  (we-final "G3later2/opq/request") :rule-classes nil)
(defthm we-g3later2-opq-response
  (we-final "G3later2/opq/response") :rule-classes nil)
(defthm we-g3later2-platform-request
  (we-final "G3later2/platform/request") :rule-classes nil)
(defthm we-g3later2-platform-response
  (we-final "G3later2/platform/response") :rule-classes nil)
(defthm we-g3later2-managed-request
  (we-final "G3later2/managed/request") :rule-classes nil)
(defthm we-g3later2-managed-response
  (we-final "G3later2/managed/response") :rule-classes nil)
(defthm we-g4update-opq
  (we-final "G4update/opq") :rule-classes nil)
(defthm we-g4update-platform
  (we-final "G4update/platform") :rule-classes nil)
(defthm we-g4update-managed
  (we-final "G4update/managed") :rule-classes nil)
(defthm we-g7update-opq
  (we-final "G7update/opq") :rule-classes nil)
(defthm we-g7update-platform
  (we-final "G7update/platform") :rule-classes nil)
(defthm we-g7update-managed
  (we-final "G7update/managed") :rule-classes nil)
(defthm we-g8b-opq
  (we-final "G8b/opq") :rule-classes nil)
(defthm we-g8b-platform
  (we-final "G8b/platform") :rule-classes nil)
(defthm we-g8b-managed
  (we-final "G8b/managed") :rule-classes nil)

(defthm we-controls
  (let* ((s (assoc-equal "G8b/opq" *wb-cases*)) (rows (wb-case s))
         (r (car (last rows))) (xs (we-trace s)) (k (- (len xs) 7))
         (bad (update-nth 3 nil (nth 8 r))))
    (and (we-closing (nth 8 rows)) (nth 11 (nth 8 rows))
         (not (we-target (nth 8 rows)))
         (not (we-construction (nth 4 s) (update-nth 8 bad r)))
         (not (we-construction (nth 4 s) (update-nth 11 (nth 11 (nth 9 rows)) r)))
         (not (we-order s (update-nth k (nth (+ k 3) xs)
                                (update-nth (+ k 3) (nth k xs) xs))))
         (not (we-order s (update-nth (+ k 2) (nth (+ k 3) xs)
                                (update-nth (+ k 3) (nth (+ k 2) xs) xs))))))
  :rule-classes nil)
