;; Phase 4 P. Select native OPAQUE stages from actual signed operations,
;; not from the acceptance result. The driver uses its own strictly
;; increasing clock and nonce namespace, and threads both endpoint states.
(in-package "ACL2")
(include-book "../w510c/cases")
(include-book "../p4p/client-cases")
(include-book "../p4p/client-link")

(defun du-native-stage (r)
  (let* ((e (car (cadddr r))) (run (cadddr e))
         (update (eq (cadr run) :2fa_update)))
    (case (car e)
      (:reserve (if update 5 1))
      (:open (if update 6 2))
      (:service (and (eq (nth 4 e) :private) 3))
      (:begin 7)
      (:finalize 8))))

(defun du-client-run (rows st s xs)
  (if (atom rows) (list xs s)
    (let* ((r (car rows)) (n (du-native-stage r)) (now (hc-time n))
           (tick (list :tick now)) (send (list :send :opaque n (+ 30 now)))
           (sent (cp-progress send (cp-progress tick s)))
           (f (cp-flight sent)) (wire (wp-at 1 (cp-pair f)))
           (args (list st wire now (hd-observe n wire)))
           (server (cp-server args)) (reply (h-get :reply server))
           (events (list* (cons :server args) (cons :local send) (cons :local tick) xs))
           (late (eq (nth 5 (car r)) :delay))
           (until (list :tick (cp-until f)))
           (pre (if late (cp-progress '(:timeout) (cp-progress until sent)) sent))
           (before (if late (list* '(:local :timeout) (cons :local until) events) events))
           (deliver (list :deliver :route reply))
           (next (cp-progress deliver pre))
           (tr (cp-log next)) (last (car tr)) (pos (cp-pos f))
           (a (nth 11 r)) (kind (nth 4 (caddar a))))
      (and (posp n) f (stringp wire) (stringp reply)
           (equal (hc-mode n) (nth 4 (nth 8 r)))
           (equal (cadr (nth 8 r)) (cadr r))
           (eq kind :success)
           (if late
               (and (not (cadddr a)) (eq (car last) :deliver)
                    (eq (caadr tr) :timeout) (equal (caddr (cadr tr)) pos)
                    (equal (caddr a) (caddr (nth 8 r))))
             (and (cadddr a) (eq (car last) :accept)
                  (equal (caddr last) pos) (equal (cadr last) (+ pos 1))
                  (equal (nth 4 last) now)))
           (ra-closed pos tr) (not (cp-flight next))
           (du-client-run (cdr rows) (h-get :post server) next
                          (cons (cons :local deliver) before))))))

(defun du-play (key)
  (du-client-run (wb-by-key key) (hd-init) nil nil))

;; Avoid replaying an expensive wire prefix once per suffix.
(defun du-fold (cfg xs)
  (if (atom xs) (cons t nil)
    (let* ((d (du-fold cfg (cdr xs))) (s (cdr d)) (a (cdar xs)))
      (if (eq :local (caar xs))
          (cons (and (cp-domain cfg a s) (car d)) (cp-progress a s)) d))))

(defthm du-fold-equivalence
  (equal (du-fold cfg xs)
         (cons (cp-scheduled :local cfg xs) (cp-project :local xs)))
  :hints (("Goal" :induct (du-fold cfg xs)
           :in-theory (disable cp-domain cp-progress))))

(defun du-linked (result cfg n)
  (let ((xs (car result)) (s (cadr result)))
    (and result (equal n (len (cp-log s)))
         (equal (du-fold cfg xs) (cons t s)))))

(defun du-test (key stage n)
  (du-linked (du-play key) (r4-config (hd-id stage)) n))

(defthm du-continuous
  (let ((xs (car (du-play key))))
    (implies (du-linked (du-play key) cfg n)
             (and (rx-valid t cfg (cp-history-of :local xs))
                  (ra-a7b (cp-history-of :local xs))
                  (cp-synced cfg (cadr (du-play key))))))
  :hints (("Goal" :use ((:instance cp-history (owner :local) (xs (car (du-play key)))))
           :in-theory (disable du-play cp-project cp-scheduled cp-history cp-synced
                               cp-log rx-valid ra-a7b)))
  :rule-classes nil)

(defthm du-local-unique
  (let* ((xs (car (du-play key))) (tr (cp-history-of :local xs))
         (e (ra-at i tr)) (before (ra-before i tr)))
    (implies (and (du-linked (du-play key) cfg n) (eq (car e) :accept)
                  (rx-eligible other (cadddr e) (nth 4 e) before))
             (and (equal other (caddr e)) (ra-closed other tr))))
  :hints (("Goal" :use ((:instance cp-qualified (owner :local) (xs (car (du-play key)))))
           :in-theory (disable du-play cp-project cp-history-of cp-scheduled cp-log
                               ra-at ra-before rx-eligible ra-closed)))
  :rule-classes nil)
