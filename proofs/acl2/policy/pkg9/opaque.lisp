; R2PS pkg9. GOALS.md at a1137cc, G5 scope, PI-1, PI-2, PI-3, PI-4,
; PI-6 and PI-O1. PI-F1 is checked separately in pkg10.
; PLAN 7.4 and WSCA-POLICY.md, Attempt accounting 1-5, at a1137cc.
; One slot and generation. A trace ends at replacement or input exhaustion.
; State = (interval h charged unreleased policy-data). Each interval is
; recorded at its end, including the initial and still-open intervals.
(in-package "ACL2")

(defun po-init () '(0 0 0 0 (0 0 0 nil)))
(defun po-i (s) (car s))
(defun po-h (s) (cadr s))
(defun po-c (s) (caddr s))
(defun po-u (s) (cadddr s))
(defun po-data (s) (car (cddddr s)))
(defun po-reopen (e)
  (or (eq (car e) :reopen-admin) (eq (car e) :reopen-auto)))

; The shared accounting projection fixes the meaning of each admitted
; event. Policy may keep arbitrary additional state. A release spends
; a charge credit. The concrete instance also checks the reservation.
(defun po-move (e s data)
  (let ((i (po-i s)) (h (po-h s)) (c (po-c s)) (u (po-u s)))
    (cond ((eq (car e) :success) (list (+ 1 i) 0 0 0 data))
          ((po-reopen e) (list i (+ 1 h) c u data))
          ((eq (car e) :evaluate-request) (list i h (+ 1 c) (+ 1 u) data))
          ((eq (car e) :release) (list i h c (- u 1) data))
          (t (list i h c u data)))))

(defun po-shape (s)
  (and (natp (po-i s)) (natp (po-h s)) (natp (po-c s)) (natp (po-u s))
       (<= (po-u s) (po-c s))))

; p is fixed for the trace. The auxiliary invariant lets a policy justify
; admission by its own accounting data. No interval bound is assumed of it.
(encapsulate
 (((po-b * *) => *)
  ((po-admit * * *) => *)
  ((po-update * * *) => *)
  ((po-aux-ok * *) => *))
 (local (defun po-b (h p) (declare (ignore h p)) 0))
 (local (defun po-admit (e s p) (declare (ignore e s p)) nil))
 (local (defun po-update (e s p) (declare (ignore e s p)) nil))
 (local (defun po-aux-ok (s p) (declare (ignore s p)) t))
 (defthm po-b-nat (natp (po-b h p)) :rule-classes :type-prescription)
 (defthm po-admit-bool (booleanp (po-admit e s p)) :rule-classes :type-prescription)
 (defthm po-initial-aux (po-aux-ok (po-init) p))
 (defthm po-preserve-aux
   (implies (and (po-shape s) (po-aux-ok s p) (po-admit e s p))
            (po-aux-ok (po-move e s (po-update e s p)) p)))
 (defthm po-admission
   (implies (and (po-shape s) (po-aux-ok s p) (po-admit e s p))
            (and (implies (eq (car e) :release) (< 0 (po-u s)))
                 (implies (eq (car e) :evaluate-request)
                          (< (po-c s) (po-b (po-h s) p)))
                 (implies (po-reopen e)
                          (<= (po-c s) (po-b (+ 1 (po-h s)) p)))))
   :rule-classes nil))

(defun po-step (e s p)
  (if (po-admit e s p) (po-move e s (po-update e s p)) s))

(defun po-ok (s p)
  (and (po-shape s) (po-aux-ok s p) (<= (po-c s) (po-b (po-h s) p))))

(defthm po-start (po-ok (po-init) p) :hints (("Goal" :use po-initial-aux)))

(defthm po-step-ok
  (implies (po-ok s p) (po-ok (po-step e s p) p))
  :hints (("Goal" :use (po-admission po-preserve-aux))))

(defthm po-accounting
  (let ((next (po-step e s p)))
    (implies (po-ok s p)
      (and (implies (and (po-admit e s p) (eq (car e) :release))
                    (and (< 0 (po-u s)) (equal (po-u next) (- (po-u s) 1))))
           (if (and (po-admit e s p) (eq (car e) :success))
               (and (equal (po-i next) (+ 1 (po-i s)))
                    (equal (po-c next) 0) (equal (po-h next) 0))
             (and (equal (po-i next) (po-i s))
                  (equal (po-c next)
                         (+ (po-c s) (if (and (po-admit e s p)
                                              (eq (car e) :evaluate-request)) 1 0)))
                  (equal (po-h next)
                         (+ (po-h s) (if (and (po-admit e s p)
                                              (po-reopen e)) 1 0))))))))
  :hints (("Goal" :use po-admission))
  :rule-classes nil)

(defun po-peak (h p)
  (if (zp h) (po-b 0 p) (max (po-b h p) (po-peak (1- h) p))))
(defun po-rising (h p)
  (if (zp h) t (and (<= (po-b (1- h) p) (po-b h p))
                    (po-rising (1- h) p))))

(defthm po-peak-covers
  (implies (natp h) (<= (po-b h p) (po-peak h p)))
  :hints (("Goal" :expand (po-peak h p))) :rule-classes :linear)

(defthm po-peak-rising
  (implies (and (natp h) (po-rising h p))
           (equal (po-peak h p) (po-b h p))))

; A fixed experiment ceiling H can safely replace the observed h.
(defthm po-peak-extends
  (implies (and (natp h) (natp ceiling-h) (<= h ceiling-h))
           (<= (po-peak h p) (po-peak ceiling-h p)))
  :hints (("Goal" :induct (po-peak ceiling-h p)))
  :rule-classes nil)

(defmacro po-trace-def (run admit step)
  `(defun ,run (xs s p)
     (if (or (atom xs) (eq (caar xs) :install))
         (list s)
       (let ((tail (,run (cdr xs) (,step (car xs) s p) p)))
         (if (and (eq (caar xs) :success) (,admit (car xs) s p))
             (cons s tail) tail)))))

(po-trace-def po-run po-admit po-step)

; Exact endpoint bound, prefix maximum, and monotone specialization.
; The first conjunct is stronger than the maximum for nonmonotone policies.
(defun po-covered (rows p)
  (if (atom rows) t
    (let* ((s (car rows)) (h (po-h s)) (c (po-c s)))
      (and (natp h) (natp c)
           (<= c (po-b h p))
           (<= c (po-peak h p))
           (implies (po-rising h p) (<= c (po-b h p)))
           (po-covered (cdr rows) p)))))

(in-theory (disable po-peak po-rising po-step po-shape))
(defthm po-row
  (implies (po-ok s p)
           (and (natp (po-h s)) (natp (po-c s))
                (<= (po-c s) (po-b (po-h s) p))
                (<= (po-c s) (po-peak (po-h s) p))))
  :hints (("Goal" :in-theory (enable po-shape)
           :use ((:instance po-peak-covers (h (po-h s))))))
  :rule-classes nil)
(in-theory (disable po-ok))
(defthm po-run-covered
  (implies (po-ok s p) (po-covered (po-run xs s p) p))
  :hints (("Goal" :induct (po-run xs s p))
          ("Subgoal *1/2" :use po-row)
          ("Subgoal *1/1" :use po-row)))
(defthm po-every-interval
  (po-covered (po-run xs (po-init) p) p)
  :hints (("Goal" :use po-start)))

; Extract the stronger endpoint conclusion for functional instantiation.
(defmacro po-end-def (ends budget)
  `(defun ,ends (rows p)
     (if (atom rows) t
       (let ((s (car rows)))
         (and (natp (po-h s)) (natp (po-c s))
              (<= (po-c s) (,budget (po-h s) p))
              (,ends (cdr rows) p))))))

(po-end-def po-ends po-b)
(defthm po-covered-implies-ends
  (implies (po-covered rows p) (po-ends rows p)))
(defthm po-endpoints
  (po-ends (po-run xs (po-init) p) p)
  :hints (("Goal" :use po-every-interval))
  :rule-classes nil)

; Recommended instance. Parameter p = (N . K), with positive limits.
; Policy data = (short-count epoch last-run phase). The run serial is a
; monotone freshness witness supplied by the server, scoped to a generation.
; Events = (kind epoch run checked). checked = T abstracts the required
; checks at commit time, including A2, A3 for admin, and a live match for
; finalize. Expiry is an ordered event. Registration requests are refused.
(defun nk-n (p) (if (posp (car p)) (car p) 1))
(defun nk-k (p) (if (posp (cdr p)) (cdr p) 1))
(defun nk-b (h p) (min (nk-k p) (* (nk-n p) (+ 1 (nfix h)))))
(defun nk-short (s) (car (po-data s)))
(defun nk-epoch (s) (cadr (po-data s)))
(defun nk-serial (s) (caddr (po-data s)))
(defun nk-phase (s) (cadddr (po-data s)))

; The last reservation can finalize at either ceiling. A closed run at K
; is permanently blocked. At N below K an admin may cancel a pending run
; when lifting the freeze on new reservations.
(defun nk-blocked (s p)
  (and (not (nk-phase s)) (<= (nk-k p) (po-c s))))

(defun nk-admit (e s p)
  (let ((op (car e)) (run (caddr e)))
    (and (eq (cadddr e) t) (equal (cadr e) (nk-epoch s))
         (cond ((eq op :evaluate-request)
                (and (not (nk-phase s)) (natp run) (< (nk-serial s) run)
                     (< (nk-short s) (nk-n p)) (< (po-c s) (nk-k p))))
               ((eq op :reopen-admin)
                (and (<= (nk-n p) (nk-short s)) (< (po-c s) (nk-k p))))
               ((not (equal run (nk-serial s))) nil)
               ((eq op :release)
                (and (eq (nk-phase s) :reserved) (< 0 (po-u s))))
               ((or (eq op :success) (eq op :fail))
                (eq (nk-phase s) :released))
               ((or (eq op :cancel) (eq op :expire))
                (if (nk-phase s) t nil))
               (t nil)))))

(defun nk-update (e s p)
  (declare (ignore p))
  (let ((op (car e)) (ep (nk-epoch s)) (r (nk-serial s)) (a (nk-short s)))
    (cond ((eq op :evaluate-request) (list (+ 1 a) ep (caddr e) :reserved))
          ((eq op :release) (list a ep r :released))
          ((eq op :success) (list 0 ep r nil))
          ((eq op :reopen-admin) (list 0 (+ 1 ep) r nil))
          (t (list a ep r nil)))))

(defun nk-step (e s p)
  (if (nk-admit e s p) (po-move e s (nk-update e s p)) s))

; Charges outside the current epoch fit in the preceding h tranches.
; The operational test in nk-admit does not consult the desired bound.
(defun nk-aux-ok (s p)
  (and (natp (nk-short s)) (<= (nk-short s) (nk-n p))
       (<= (po-c s) (+ (nk-short s) (* (nk-n p) (po-h s))))))

(defthm nk-n-type (posp (nk-n p)) :rule-classes :type-prescription)
(defthm nk-k-type (posp (nk-k p)) :rule-classes :type-prescription)
(in-theory (disable nk-n nk-k))
(defthm nk-budget-natural (natp (nk-b h p)) :rule-classes :type-prescription)
(defthm nk-budget-nondecreasing
  (implies (natp h) (<= (nk-b h p) (nk-b (+ 1 h) p)))
  :rule-classes nil)

(defthm nk-initial (nk-aux-ok (po-init) p))
(defthm nk-preserves
  (implies (and (po-shape s) (nk-aux-ok s p) (nk-admit e s p))
           (nk-aux-ok (po-move e s (nk-update e s p)) p))
  :hints (("Goal" :in-theory (enable po-shape)))
  :rule-classes nil)

(defthm nk-permits
  (implies (and (po-shape s) (nk-aux-ok s p) (nk-admit e s p))
           (and (implies (eq (car e) :release) (< 0 (po-u s)))
                (implies (eq (car e) :evaluate-request)
                         (< (po-c s) (nk-b (po-h s) p)))
                (implies (po-reopen e)
                         (<= (po-c s) (nk-b (+ 1 (po-h s)) p)))))
  :hints (("Goal" :in-theory (enable po-shape)))
  :rule-classes nil)

(po-trace-def nk-run nk-admit nk-step)
(po-end-def nk-ends nk-b)

(defthm nk-every-interval
  (nk-ends (nk-run xs (po-init) p) p)
  :hints (("Goal"
           :in-theory (enable po-shape)
           :use ((:functional-instance po-endpoints
                  (po-run nk-run) (po-ends nk-ends) (po-step nk-step)
                  (po-admit nk-admit) (po-update nk-update)
                  (po-aux-ok nk-aux-ok) (po-b nk-b)))
           :expand ((nk-run xs s p) (nk-ends rows p) (nk-step e s p)))))

; Operational obligations beyond the numerical bound.
(defthm nk-permanent-block
  (implies (nk-blocked s p)
           (and (not (nk-admit e s p)) (equal (nk-step e s p) s))))

(defthm nk-unlock
  (implies (and (po-reopen e) (nk-admit e s p))
           (let ((next (nk-step e s p)))
             (and (equal (car e) :reopen-admin)
                  (equal (cadddr e) t)
                  (equal (nk-epoch next) (+ 1 (nk-epoch s)))
                  (equal (po-h next) (+ 1 (po-h s)))
                  (equal (po-i next) (po-i s))
                  (equal (po-c next) (po-c s))
                  (equal (nk-short next) 0)
                  (not (nk-phase next)))))
  :rule-classes nil)

(defthm nk-stale-epoch-rejected
  (implies (not (equal (cadr e) (nk-epoch s)))
           (not (nk-admit e s p))))

(defthm nk-close-once-no-refund
  (implies (and (member-eq (car e) '(:fail :expire :cancel))
                (nk-admit e s p))
           (let ((next (nk-step e s p)))
             (and (equal (po-c next) (po-c s))
                  (equal (nk-short next) (nk-short s))
                  (not (nk-phase next))
                  (not (nk-admit e next p))
                  (implies (<= (nk-k p) (po-c s)) (nk-blocked next p)))))
  :rule-classes nil)

(defthm nk-last-can-finalize
  (implies (eq (nk-phase s) :released)
           (let* ((e (list :success (nk-epoch s) (nk-serial s) t))
                  (next (nk-step e s p)))
             (and (nk-admit e s p)
                  (equal (po-i next) (+ 1 (po-i s)))
                  (equal (po-h next) 0) (equal (po-c next) 0)
                  (equal (nk-short next) 0) (not (nk-phase next))
                  (not (nk-admit e next p)))))
  :rule-classes nil)

(defthm nk-charge-idempotent
  (implies (and (eq (car e) :evaluate-request) (nk-admit e s p))
           (let ((next (nk-step e s p)))
             (and (equal (po-c next) (+ 1 (po-c s)))
                  (equal (nk-short next) (+ 1 (nk-short s)))
                  (not (nk-admit e next p)))))
  :rule-classes nil)

(defthm nk-release-once
  (implies (and (eq (car e) :release) (nk-admit e s p))
           (and (eq (nk-phase s) :reserved)
                (equal (nk-serial s) (caddr e))
                (not (nk-admit e (nk-step e s p) p))))
  :rule-classes nil)

; N=1, K=2. Include failed checks, replay, a stale completion after
; an unlock, success on the last charge and an unfinished interval.
(assert-event
 (equal (nk-run '((:evaluate-request 0 1 nil) (:release 0 1 t)
                  (:evaluate-request 0 1 t) (:evaluate-request 0 1 t)
                  (:release 0 1 t) (:reopen-auto 0 0 t)
                  (:reopen-admin 0 0 t) (:success 0 1 t)
                  (:evaluate-request 1 2 t) (:release 1 2 t)
                  (:success 1 2 t) (:success 1 2 t)
                  (:evaluate-request 1 3 t) (:release 1 3 t)
                  (:fail 1 3 t) (:fail 1 3 t)
                  (:install) (:reopen-admin 1 0 t))
                (po-init) '(1 . 2))
        '((0 1 2 0 (1 1 2 :released)) (1 0 1 0 (1 1 3 nil)))))

(assert-event
 (equal (nk-run '((:evaluate-request 0 1 t) (:release 0 1 t)
                  (:expire 0 1 t) (:reopen-admin 0 0 t)
                  (:evaluate-request 1 2 t) (:success 0 1 t))
                (po-init) '(1 . 1))
        '((0 0 1 0 (1 0 1 nil)))))

; G5 experiment corollary, with a ceiling fixed independently of the trace.
(defun po-within-h (rows cap)
  (if (atom rows) t
    (and (<= (po-h (car rows)) cap) (po-within-h (cdr rows) cap))))
(defun po-at-most (rows limit)
  (if (atom rows) t
    (and (<= (po-c (car rows)) limit) (po-at-most (cdr rows) limit))))

(defthm po-lift-one
  (implies (and (natp cap) (natp h) (<= h cap) (<= c (po-peak h p)))
           (<= c (po-peak cap p)))
  :hints (("Goal" :use ((:instance po-peak-extends (ceiling-h cap)))))
  :rule-classes nil)

(defthm po-lift-all
  (implies (and (natp cap) (po-covered rows p) (po-within-h rows cap))
           (po-at-most rows (po-peak cap p)))
  :hints (("Goal" :induct (po-within-h rows cap))
          ("Subgoal *1/2" :use ((:instance po-lift-one
                                  (h (po-h (car rows))) (c (po-c (car rows)))))))
  :rule-classes nil)
(defthm po-fixed-experiment
  (let ((rows (po-run xs (po-init) p)))
    (implies (and (natp cap) (po-within-h rows cap))
             (and (po-at-most rows (po-peak cap p))
                  (implies (po-rising cap p) (po-at-most rows (po-b cap p))))))
  :hints (("Goal" :use (po-every-interval (:instance po-lift-all
                          (rows (po-run xs (po-init) p))))))
  :rule-classes nil)
