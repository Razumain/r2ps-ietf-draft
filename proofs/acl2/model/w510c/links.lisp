;; Connect successful stage prefixes, complete plans and the first
;; failed terminal decision directly to each scheduled observation.
(in-package "ACL2")
(include-book "suites")
(include-book "cases")

(defthm wc-stage-position
  (let* ((x (wc-observe-suite r reply mixed)) (p (car x)) (c (cadr x))
         (log (g9-log p c (caddr x) (cadddr x) (nth 4 x))))
    (implies (and (natp i) (< i (len log)))
             (and (< i (len (g9-required p)))
                  (equal (nth i log) (nth i (nth 4 x)))
                  (equal (nth i log) (g9-expected (nth i (g9-required p)) p c)))))
  :hints (("Goal" :use ((:instance sb-stage-index
            (p (car (wc-observe-suite r reply mixed)))
            (cfg (cadr (wc-observe-suite r reply mixed)))
            (outer (caddr (wc-observe-suite r reply mixed)))
            (inner (cadddr (wc-observe-suite r reply mixed)))
            (rows (nth 4 (wc-observe-suite r reply mixed)))))
           :in-theory (disable wc-observe-suite g9-log g9-expected g9-required)))
  :rule-classes nil)

(defthm wc-plan
  (let* ((x (wc-observe-suite r reply mixed)) (p (car x)) (c (cadr x)))
    (implies (wc-suite-ok x)
             (equal (nth 4 x)
                    (g9-prepare (append (g9-outer-roles p)
                                        (cons (list :verify (g9-signer p))
                                              (g9-factor-roles p))) p c))))
  :hints (("Goal" :use ((:instance sb-complete-plan
            (p (car (wc-observe-suite r reply mixed)))
            (cfg (cadr (wc-observe-suite r reply mixed)))
            (outer (caddr (wc-observe-suite r reply mixed)))
            (inner (cadddr (wc-observe-suite r reply mixed)))
            (rows (nth 4 (wc-observe-suite r reply mixed)))))
           :in-theory (disable wc-observe-suite wc-terminal g9-dispatch
                               g9-outer-roles g9-signer g9-factor-roles g9-prepare)))
  :rule-classes nil)

(defthm wc-first-failure
  (let* ((x (wc-observe-suite r reply mixed))
         (p (car x)) (c (cadr x)) (o (caddr x)) (j (cadddr x)) (rows (nth 4 x)))
    (implies (not (g9-dispatch p c o j rows))
             (equal (assoc-equal (car p) (sb-finish (cons (list p c o j rows) later) nil))
                    (list (car p) c :reject (g9-log p c o j rows)))))
  :hints (("Goal" :use ((:instance sb-strong-reject (done nil)
            (p (car (wc-observe-suite r reply mixed)))
            (cfg (cadr (wc-observe-suite r reply mixed)))
            (outer (caddr (wc-observe-suite r reply mixed)))
            (inner (cadddr (wc-observe-suite r reply mixed)))
            (rows (nth 4 (wc-observe-suite r reply mixed)))))
           :in-theory (disable wc-observe-suite sb-finish g9-dispatch g9-log)))
  :rule-classes nil)

(defthm wc-lookup
  (let* ((q (caddr r)) (p (nth 8 r)) (o (if reply (cadddr (nth 11 r)) (nth 10 r)))
         (c (wb-context q)) (x (wb-client q)) (m (car o)) (n (cadr o))
         (a (and (eq m :2fa) (if reply (cadddr p) (j-old q (nth 5 r)))))
         (db (wb-view q a m n kind (nth 5 r)))
         (calls (sb-receipt-cells x m kind (j-sid a) n)))
    (equal (cx-receive c x m kind (j-sid a) (cadr q) (nth 4 a) epk n data packet
                       (sb-cache (sb-lookups c x calls db)))
           (cx-receive c x m kind (j-sid a) (cadr q) (nth 4 a) epk n data packet db)))
  :hints (("Goal" :use ((:instance sb-receipt-log-sufficient
                      (c (wb-context (caddr r))) (x (wb-client (caddr r)))
                      (m (car (if reply (cadddr (nth 11 r)) (nth 10 r))))
                      (nonce (cadr (if reply (cadddr (nth 11 r)) (nth 10 r))))
                      (sid (j-sid (and (eq (car (if reply (cadddr (nth 11 r)) (nth 10 r))) :2fa)
                                       (if reply (cadddr (nth 8 r)) (j-old (caddr r) (nth 5 r))))))
                      (f (cadr (caddr r)))
                      (run (nth 4 (and (eq (car (if reply (cadddr (nth 11 r)) (nth 10 r))) :2fa)
                                       (if reply (cadddr (nth 8 r)) (j-old (caddr r) (nth 5 r))))))
                      (db (let* ((q (caddr r)) (o (if reply (cadddr (nth 11 r)) (nth 10 r)))
                                 (a (and (eq (car o) :2fa)
                                         (if reply (cadddr (nth 8 r)) (j-old q (nth 5 r))))))
                            (wb-view q a (car o) (cadr o) kind (nth 5 r))))))
           :in-theory (disable cx-receive sb-cache sb-lookups wb-view
                                       wb-client wb-context j-old j-sid)))
  :rule-classes nil)

;; Compare independently permitted displacement to what actually ended.
(defun wc-scope (r)
  (let* ((q (caddr r)) (pre (nth 5 r)) (post (nth 6 r)) (tag (nth 7 r))
         (c (caar q)) (a (j-old q pre)) (b (j-old q post))
         (victim (cons c (j-sid a))) (other (list :c1 (j-sid a)))
         (x (cadddr r)) (permission (or (nth 6 x) (eq (car b) :2fa_update)))
         (selected (sb-selected c (j-admitp tag) (list victim other)
                                (and permission (list victim other)))))
    (and (equal (j-reg *jf-sentinel* pre) (j-reg *jf-sentinel* post))
         (if (eq tag :revoke)
             (and (equal (nth 7 x) (list :revocation-authorized (car q)))
                  (j-dead (j-reg (car q) post)) (not b))
           (and a b (equal selected (list victim)) (j-close-id a b)
                (not (equal (j-sid a) (j-sid b))))))))

(defun wc-scope-keys (keys)
  (if (atom keys) t
    (let ((rows (wb-by-key (car keys))))
      (and (wc-scope (car (last rows))) (wc-scope-keys (cdr keys))))))

(defthm wc-cause
  (wc-scope-keys '(
    "G8revoke/opq"
    "G8revoke/platform"
    "G8revoke/managed"
    "G8displace/opq"
    "G8displace/platform"
    "G8displace/managed"))
  :rule-classes nil)

(defthm wc-sink-execution
  (let* ((r (caddr (wb-by-key "G1effect/opq"))) (db (wc-effect r 42 1 nil)))
    (and (equal (wb-tags (wb-by-key "G1effect/opq")) '(:reserve :open :private))
         (equal (car (nth 41 (wb-events (wb-by-key "G1effect/opq") 1))) "ServiceAccepted")
         (equal db '(((42 :private) . 1)))
         (equal (wc-effect r 42 2 db) db)))
  :rule-classes nil)
