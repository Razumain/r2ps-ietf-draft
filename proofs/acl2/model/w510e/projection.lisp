; W5.10e. Internal evidence for a terminal protected answer, GOALS 221-226.
; Neither the event vocabulary nor WB-RUN changes. A marker is a private
; proof object, never a trace payload or part of the network observation.
(in-package "ACL2")
(include-book "../w510b/export")

(defun we-closing (r)
  (let ((q (caddr r)))
    (j-close-id (j-old q (nth 5 r)) (j-old q (nth 6 r)))))

; Select from state delta and actual answer, independently of any key,
; expected ordering, successful opening or position in the schedule.
(defun we-target (r)
  (and (we-closing r) (nth 11 r)
       (eq (caar (car (nth 11 r))) :r2ps-2fa)))

(defun we-selected (rows)
  (if (atom rows) nil
    (if (we-target (car rows)) (cons (car rows) (we-selected (cdr rows)))
      (we-selected (cdr rows)))))

(defun we-keys (todo)
  (if (atom todo) nil
    (let ((spec (car todo)))
      (if (we-selected (wb-case spec))
          (cons (car spec) (we-keys (cdr todo)))
        (we-keys (cdr todo))))))

; The same WB-ANSWER binding yields both a constructed ciphertext and
; the terminal server key use. Inspect the old store, not just the saved
; request. The client opening in WB-ANSWER is a different endpoint.
(defun we-cek (q old)
  (cx-cek (wb-context q) (wb-client q) (cadr q) (nth 4 old)))

(defthm we-answer-uses-saved-session
  (implies (eq (nth 4 p) :2fa)
           (let* ((a (wb-answer seed p q kind body db late))
                  (wire (car a)) (old (cadddr p)))
             (and (equal (nth 4 (car wire)) (j-sid old))
                  (equal (cadr wire) (list :dir (we-cek q old)))
                  (equal wire (wb-seal q old :2fa kind (nth 5 p) body
                                       (list seed :response (cadr p)))))))
  :hints (("Goal" :in-theory (e/d (cx-envelope cx-header cx-channel)
                                  (wb-check wb-receive wb-context wb-client j-sid))))
  :rule-classes nil)

(defun we-construction (seed r)
  (let* ((q (caddr r)) (i (cadr r)) (x (cadddr r)) (now (nth 4 r))
         (db (nth 5 r)) (post (nth 6 r)) (tag (nth 7 r)) (p (nth 8 r))
         (old (j-old q db)) (a (nth 11 r)) (wire (car a))
         (n (nth 5 p)) (body (list tag (nth 6 (car r))))
         (checked (nth 10 r)) (opened (cadddr a)))
    (and old (equal (cadr old) q) (posp (nth 4 old))
         (equal (cadddr p) old) (eq (nth 4 p) :2fa)
         (equal (cadr p) i) (equal n (list seed :nonce i))
         (equal (nth 9 r) (wb-receive (nth 6 p) (car p)))
         checked (equal checked (wb-check (nth 9 r) q old :request db))
         (equal (car checked) :2fa) (equal (cadr checked) n)
         (equal (caddr checked) (list (car x) now))
         (equal x (wb-invoke q (cadar r) checked db))
         (j-ok tag) (equal tag (j-tag q x now *j-map* db))
         (equal post (j-next q x now db))
         (not (j-old q post))
         (equal (j-erasure (j-at q db) (j-at q post))
                (list :server (j-sid old) :session-material))
         (equal a (wb-answer seed p q :success body db nil))
         (equal wire (wb-seal q old :2fa :success n body (list seed :response i)))
         (equal (nth 4 (car wire)) (j-sid old))
         (equal (cadr wire) (list :dir (we-cek q old)))
         (not (equal wire (wb-seal q (j-old q post) :2fa :success n body
                                   (list seed :response i))))
         (equal (cadr a) (wb-receive (nth 6 p) wire))
         opened (equal opened (wb-check (cadr a) q old :success db))
         (equal (car opened) :2fa) (equal (cadr opened) n)
         (equal (caddr opened) body)
         (equal (caddr a) now) (< now (caddr p))
         (list :seal i (wb-context q) (j-sid old) (we-cek q old) wire))))

; Decompose the single commit into an order consistent with its data
; dependencies. First materialize the ordinary checks and state change.
; WB-LIFE reads the state delta independently. Project retirement after
; sealing. WB-REPLY publishes the saved packet without another seal.
(defun we-step (seed r start tail)
  (let* ((send (wb-outbound r start)) (rx (+ start (len send)))
         (server (wb-server r rx)) (base (+ rx (len server)))
         (reply (wb-reply r rx base)) (life (wb-life r rx))
         (end (car life)) (erase (cadr life))
         (use (and (we-target r) (not tail) (we-construction seed r))))
    (if (not use) (append send server reply)
      (let* ((rest (remove1-equal erase (remove1-equal end server)))
             (publish (+ rx (len rest) 1))
             (out (wb-reply r rx publish)))
        ; The observation refers to the shifted send. Inserting the
        ; erase restores the original response-receipt occurrence.
        (append send rest (list use end (car out) erase (cadr out))
                (cddr reply))))))

(defun we-project (seed rows start)
  (if (atom rows) nil
    (let* ((r (car rows)) (step (we-step seed r start (cdr rows))))
      (append step (we-project seed (cdr rows) (+ start (len step)))))))

(defun we-strip (xs)
  (if (atom xs) nil
    (if (eq (caar xs) :seal) (we-strip (cdr xs))
      (cons (car xs) (we-strip (cdr xs))))))

(defun we-trace (spec)
  (we-project (nth 4 spec) (wb-case spec) 1))

(defun we-file (spec)
  (let ((events (we-strip (we-trace spec))))
    (ec12-export (car spec) events (tx-frame events))))

; One-based insertion point in the stripped trace. The seal and the
; last server use are one operation. Export only the context, commit,
; session run handle and cut, never the CEK or the protected contents.
(defun we-side (spec)
  (let* ((xs (we-trace spec)) (use (assoc-equal :seal xs))
         (cut (1+ (- (len xs) (len (member-equal use xs))))))
    (and use
         (list (str::cat (car spec) "|" (caddr use) "|"
                         (tx-scalar (cadr use)) "|" (tx-scalar (caddr (cadddr use)))
                         "|seal-last-use|" (tx-scalar cut))))))
