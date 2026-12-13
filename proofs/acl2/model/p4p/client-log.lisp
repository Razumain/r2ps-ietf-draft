; P4 P. An owner is a trusted local namespace selected by the scheduler.
; Its state is (prior, outstanding send descriptor, newest-first RX log).
; Only peer/configuration labels of the S384 development clients apply.
; The route is just a field of a receipt. It never selects a local log.
(in-package "ACL2")
(include-book "client-native")

(defun cp-prior (s) (car s))
(defun cp-flight (s) (cadr s))
(defun cp-log (s) (caddr s))
(defun cp-state (prior f tr) (list prior f tr))

; An input is an existing local operation. Only the scheduler selects
; the stage, clock, transport dispositions and owner. No invocation
; accepts a prior client state, response interpretation or entry index.
(defun cp-start (a s)
  (list (cadr a) (caddr a) (cp-prior s) (cadddr a) (len (cp-log s))))
(defun cp-begin (f tr) (cp-state nil f (cons (cp-entry f) tr)))
(defun cp-keep (e s) (cp-state (cp-prior s) (cp-flight s) (cons e (cp-log s))))
(defun cp-finish (next e tr) (cp-state next nil (cons e tr)))
(defun cp-close (op f tr)
  (cp-finish nil (list op (ra-now tr) (cp-pos f)) tr))
(defun cp-accept (f x tr)
  (list :accept (len tr) (cp-pos f) (rx-delivered x) (ra-now tr)))
(defun cp-receipt (route reply x)
  (list :deliver :client route
        (if x (ra-wire t (rx-delivered x) (r4-iv reply)) reply)))
(defun cp-receive (route reply s)
  (let* ((f (cp-flight s)) (tr (cp-log s))
         (x (and f (cp-delivery f reply (ra-now tr))))
         (d (cp-receipt route reply x)))
    (if x (cp-finish (h-get :next x) (cp-accept f x tr) (cons d tr))
      (cp-keep d s))))
(defun cp-progress (a s)
  (let* ((tr (cp-log s)) (f (cp-flight s)) (op (car a)))
    (case op
      (:send (let ((new (cp-start a s)))
               (if (and (not f) (cp-pair new)) (cp-begin new tr) s)))
      (:deliver (cp-receive (cadr a) (caddr a) s))
      (:tick (if (and (natp (cadr a)) (<= (ra-now tr) (cadr a)))
                 (cp-keep (list :tick (cadr a)) s) s))
      ((:lost :transport :timeout)
       (if (and f (or (not (eq op :timeout)) (<= (cp-until f) (ra-now tr))))
           (cp-close op f tr) s))
      (otherwise s))))

; The tagged schedule is newest first, like the source model. Folding
; the suffix first gives each action its real chronological prestate.
(defun cp-project (owner xs)
  (if (atom xs) nil
    (let ((s (cp-project owner (cdr xs))))
      (if (equal owner (caar xs)) (cp-progress (cdar xs) s) s))))

; Fixed config from provisioning. Require the issued request and deadline
; to be representable even when a reply is lost. No acceptance, received
; evidence, disposition, freshness of an entry number or validity of a
; projected history is an input to the send or the client.
(defun cp-issued (cfg f tr)
  (and (rx-request-p (cp-query f)) (cp-resolves cfg (cp-query f))
       (natp (cp-until f)) (< (ra-now tr) (cp-until f))))
(defun cp-domain (cfg a s)
  (implies (and (eq (car a) :send) (not (cp-flight s)) (cp-pair (cp-start a s)))
           (cp-issued cfg (cp-start a s) (cp-log s))))
(defun cp-scheduled (owner cfg xs)
  (if (atom xs) t
    (and (implies (equal owner (caar xs))
                  (cp-domain cfg (cdar xs) (cp-project owner (cdr xs))))
         (cp-scheduled owner cfg (cdr xs)))))

; A7b is derived for this adapter. In particular closure and failed
; delivery are independent of any later choice of pending entry.
(defun cp-accounted (k s)
  (let* ((tr (cp-log s)) (f (cp-flight s)))
    (or (ra-vacant k tr) (and f (equal (ra-latest k tr) (cp-pos f))))))
(defun cp-aligned (s)
  (let* ((tr (cp-log s)) (f (cp-flight s)) (id (cp-pos f)))
    (implies f
             (and (natp id) (< id (len tr)) (not (ra-closed id tr))
                  (equal (ra-at id tr) (cp-entry f))))))

(local (in-theory (disable ra-scope cp-entry cp-pos cp-start cp-delivery
                           cp-pair cp-query cp-until ra-at-preserved)))
(local (defthm cp-future-free
  (implies (and (ra-a7b tr) (<= (len tr) j)) (not (ra-closed j tr)))
  :hints (("Goal" :induct (ra-a7b tr)
           :in-theory (enable ra-a7b ra-disposition ra-closed)))))

(defthm cp-fresh-pending
  (implies (and (ra-a7b tr) (equal (cp-pos f) (len tr)))
           (and (equal (ra-at (cp-pos f) (cp-log (cp-begin f tr))) (cp-entry f))
                (ra-pending (cp-pos f) (cp-log (cp-begin f tr)))))
  :hints (("Goal" :in-theory (enable cp-entry ra-pending ra-at ra-closed)))
  :rule-classes nil)

(defun cp-synced (cfg s)
  (and (cp-aligned s)
       (implies (cp-flight s) (cp-resolves cfg (cp-query (cp-flight s))))))


(defthm cp-accounted-step
  (implies (cp-accounted k s) (cp-accounted k (cp-progress a s)))
  :hints (("Goal" :in-theory (enable ra-vacant ra-latest ra-closed cp-entry
                                      cp-pos cp-start))))
(defthm cp-accounted-run
  (cp-accounted k (cp-project owner xs))
  :hints (("Goal" :induct (cp-project owner xs)
           :in-theory (disable cp-accounted cp-progress))
          (and stable-under-simplificationp
               '(:in-theory (enable cp-accounted ra-vacant ra-latest ra-closed)))))
(defthm cp-vacant
  (let ((s (cp-project owner xs)))
    (implies (not (cp-flight s)) (ra-vacant k (cp-log s))))
  :hints (("Goal" :use cp-accounted-run
           :in-theory (disable cp-project cp-flight cp-log cp-accounted-run ra-vacant)))
  :rule-classes nil)

(local (defthm cp-start-index
  (equal (cp-pos (cp-start a s)) (len (cp-log s)))
  :hints (("Goal" :in-theory (enable cp-pos cp-start)))))

(local (defthm cp-open-sync
  (implies (and (ra-a7b tr) f (equal (cp-pos f) (len tr))
                (cp-issued cfg f tr))
           (cp-synced cfg (cp-begin f tr)))
  :hints (("Goal" :use cp-fresh-pending
           :in-theory (enable cp-entry ra-pending ra-at ra-closed)))))
(local (defthm cp-slide
  (implies (and (cp-synced cfg s) (member-eq (car e) '(:deliver :tick)))
           (cp-synced cfg (cp-keep e s)))
  :hints (("Goal" :in-theory (enable ra-at ra-closed)))))

(local (defthm cp-start-real
  (cp-start a s)
  :hints (("Goal" :in-theory (enable cp-start)))))
(local (defthm cp-finished
  (cp-synced cfg (cp-finish next e tr))))
(defthm cp-synced-step
  (implies (and (cp-synced cfg s) (ra-a7b (cp-log s)) (cp-domain cfg a s))
           (cp-synced cfg (cp-progress a s)))
  :hints (("Goal" :in-theory (disable cp-keep cp-begin cp-synced cp-log cp-flight cp-finish cp-issued))
          (and stable-under-simplificationp
               '(:in-theory (e/d (cp-synced cp-start) (cp-begin cp-keep cp-aligned))))))
