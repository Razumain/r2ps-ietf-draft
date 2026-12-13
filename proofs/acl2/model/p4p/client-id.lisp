; G4a ownership and occurrence identity for the continuous projection.
(in-package "ACL2")
(include-book "client-proof")

(defun cp-history-of (owner xs) (cp-log (cp-project owner xs)))
(local (in-theory (disable cp-progress cp-flight cp-log cp-keep cp-start
                           cp-pair cp-query cp-until cp-delivery cp-entry
                           cp-pos cp-receive cp-domain cp-project cp-scheduled
                           cp-synced cp-history rx-eligible rx-local-result
                           rx-step rx-valid ra-at-preserved)))
(defthm cp-qualified
  (let* ((tr (cp-history-of owner xs))
         (e (ra-at i tr)) (before (ra-before i tr)) (id (caddr e)))
    (implies (and (cp-scheduled owner cfg xs) (eq (car e) :accept))
             (and (rx-local-result t cfg e before)
                  (implies (rx-eligible other (cadddr e) (nth 4 e) before)
                           (equal other id))
                  (eq (car (ra-at id before)) :send)
                  (ra-pending id before)
                  (eq (car (ra-at (cadr e) before)) :deliver)
                  (not (equal (sc4-id owner (cadr e)) (sc4-id owner id)))
                  (ra-closed id tr))))
  :hints (("Goal" :use (cp-history
                         (:instance rx-g4a-occurrence (fix t)
                           (xs (cp-history-of owner xs)))
                         (:instance rx-valid-occurrence
                           (tr (cp-history-of owner xs)) (fix t))
                         (:instance rx-live-entry-and-delivery
                           (e (ra-at i (cp-history-of owner xs))) (fix t)
                           (tr (ra-before i (cp-history-of owner xs)))))
           :in-theory (enable ra-pending)))
  :rule-classes nil)

(local (defthm cp-fresh-consumption
  (implies (and (rx-valid t cfg tr) (rx-step t cfg e tr)
                (equal (car e) :accept)
                (equal (car (ra-at j tr)) :accept))
           (not (equal (caddr e) (caddr (ra-at j tr)))))
  :hints (("Goal" :use ((:instance rx-g4a (fix t) (other nil)))))
  :rule-classes nil))
(defthm cp-consumed-once
  (implies (and (rx-valid t cfg tr)
                (equal (car (ra-at i tr)) :accept)
                (equal (car (ra-at j tr)) :accept)
                (equal (caddr (ra-at i tr)) (caddr (ra-at j tr))))
           (equal i j))
  :hints (("Goal" :induct (rx-valid t cfg tr)
           :in-theory (enable rx-valid ra-at))
          (and stable-under-simplificationp
               '(:use ((:instance cp-fresh-consumption (tr (cdr tr)) (e (car tr)))
                       (:instance cp-fresh-consumption (tr (cdr tr)) (e (car tr)) (j i)))
                 :in-theory (disable rx-valid ra-at))))
  :rule-classes nil)

(defthm cp-global
  (let ((x (ra-at i (cp-history-of left xs))) (y (ra-at j (cp-history-of right xs))))
    (implies (and (cp-scheduled left cfg xs) (cp-scheduled right cfg2 xs)
                  (eq (car x) :accept) (eq (car y) :accept)
                  (equal (sc4-id left (caddr x)) (sc4-id right (caddr y))))
             (equal (sc4-id left i) (sc4-id right j))))
  :hints (("Goal" :use ((:instance cp-history (owner left))
                         (:instance cp-consumed-once (tr (cp-history-of left xs))))
           :in-theory (disable sc4-id)))
  :rule-classes nil)

; Each local operation appends to the same history, even on closure
; or state loss. Equal content on a second delivery has a new index.
(defthm cp-prior-position
  (implies (ra-at i (cp-log s))
           (equal (ra-at i (cp-log (cp-progress a s))) (ra-at i (cp-log s))))
  :hints (("Goal" :in-theory (enable cp-progress cp-log cp-receive cp-keep ra-at-preserved))))
(defthm cp-interleaving
  (let ((next (cons (cons other a) xs)))
    (and (implies (not (equal owner other))
                  (equal (cp-project owner next) (cp-project owner xs)))
         (implies (ra-at i (cp-history-of owner xs))
                  (equal (ra-at i (cp-history-of owner next))
                         (ra-at i (cp-history-of owner xs))))))
  :hints (("Goal" :expand ((cp-project owner (cons (cons other a) xs)))))
  :rule-classes nil)

(local (defthm cp-wire-stored
  (let ((f (cp-start a s)))
    (implies (cp-pair f)
             (and (equal (h-get :pending (wp-at 0 (cp-pair f))) (caddr a))
                  (equal (nth 5 (cp-query f)) (wp-at 1 (cp-pair f)))
                  (equal (cp-until f) (h-get :deadline (wp-at 0 (cp-pair f)))))))
  :hints (("Goal" :in-theory (e/d (cp-start cp-query cp-until cp-out rx-extension-sent
                             cp-pair hc-send hfc-send rx-reg-send wp-at h-get h-map
                             r4-end rx-q)
                           (r2ps-compact-parse))))
  :rule-classes nil))
(defthm cp-simultaneous
  (let* ((s (cp-project owner xs)) (f (cp-start a s))
         (next (cp-project owner (cons (cons owner a) xs)))
         (id (len (cp-log s))) (tr (cp-log next)) (pair (cp-pair f)))
    (implies (and (cp-scheduled owner cfg xs)
                  (eq (car a) :send) (not (cp-flight s)) pair)
             (and (equal (cp-flight next) f)
                  (equal (cp-pos f) id)
                  (equal (h-get :pending (wp-at 0 pair)) (caddr a))
                  (equal (nth 5 (cp-query f)) (wp-at 1 pair))
                  (equal (cp-until f) (h-get :deadline (wp-at 0 pair)))
                  (equal (len tr) (+ 1 id))
                  (equal (ra-at id tr) (list :send (cp-query f) (cp-until f)))
                  (ra-pending id tr))))
  :hints (("Goal" :expand ((cp-project owner (cons (cons owner a) xs)))
           :use (cp-history
                  (:instance cp-fresh-pending (tr (cp-history-of owner xs))
                             (f (cp-start a (cp-project owner xs))))
                  (:instance cp-wire-stored (s (cp-project owner xs))))
           :in-theory (enable cp-entry cp-progress cp-start cp-flight cp-pos cp-log)))
  :rule-classes nil)


; The receive step runs the native verifier unconditionally on a live
; flight. Its raw answer determines whether to project an acceptance.
; A failed or unsolicited delivery remains a distinct occurrence.
(defthm cp-received
  (let* ((tr (cp-log s)) (f (cp-flight s)) (now (ra-now tr))
         (x (and f (cp-delivery f reply now)))
         (next (cp-receive route reply s)) (after (cp-log next))
         (d (ra-at (len tr) after)))
    (and (eq (car d) :deliver) (equal (caddr d) route)
         (if (and f (cp-native f reply now))
             (and x (equal (cp-prior next) (cp-native f reply now))
                  (not (cp-flight next))
                  (equal (len after) (+ 2 (len tr)))
                  (equal (ra-at (+ 1 (len tr)) after)
                         (list :accept (len tr) (cp-pos f) (rx-delivered x) now))
                  (ra-closed (cp-pos f) after))
           (and (not x) (equal (len after) (+ 1 (len tr)))
                (equal (cp-flight next) f) (equal (cp-prior next) (cp-prior s))
                (equal (ra-closed j after) (ra-closed j tr))))))
  :hints (("Goal"
           :use ((:instance cp-concrete (f (cp-flight s)) (now (ra-now (cp-log s)))))
           :in-theory (enable cp-receive cp-log cp-keep cp-flight ra-at ra-closed)))
  :rule-classes nil)
(defthm cp-local-disposition
  (let* ((tr (cp-log s)) (f (cp-flight s))
         (next (cp-progress (list op) s)))
    (implies (and f (member-eq op '(:lost :timeout :transport))
                  (implies (eq op :timeout) (<= (cp-until f) (ra-now tr))))
             (and (not (cp-flight next))
                  (equal (ra-at (len tr) (cp-log next))
                         (list op (ra-now tr) (cp-pos f)))
                  (ra-closed (cp-pos f) (cp-log next))
                  (not (ra-pending (cp-pos f) (cp-log next))))))
  :hints (("Goal" :in-theory (enable cp-progress cp-flight cp-log ra-pending ra-at ra-closed)))
  :rule-classes nil)
