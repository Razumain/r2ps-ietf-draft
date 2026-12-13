; GOALS 743-745. Lift the actual receive decision into an arbitrary
; preceding client history. A delivery occupies the next position. Its
; acceptance refers to that position and to the earlier send position.
(in-package "ACL2")
(include-book "client-log")

(local (in-theory (disable cp-pair cp-query cp-until cp-delivery cp-entry
                           cp-pos cp-log cp-prior cp-flight ra-at-preserved
                           cp-accept cp-receipt cp-progress cp-receive cp-domain
                           cp-start cp-begin cp-close cp-finish cp-keep cp-state
                           rx-local-result rx-eligible rx-step rx-valid)))
(local
 (defthm cp-open-wire
   (implies (and (ra-profile a) (rx-match q a) iv)
            (and (equal (ra-open t (car q) (nth 2 q) (nth 3 q)
                                 (ra-wire t a iv)) a)
                 a (equal (nth 2 a) (nth 2 q))
                 (equal (cadr a) (cadr q))
                 (rx-schema q (nth 4 a))))
   :hints (("Goal" :use (:instance ra-open-roundtrip (fix t))
            :in-theory (e/d (rx-match ra-scope ra-profile)
                            (ra-header-p rx-schema ra-scope-p))))
   :rule-classes nil))

(local
 (defthm cp-wire-valid
   (let ((d (list :deliver :client route (ra-wire t a iv)))
         (e (list :accept (len tr) id a (ra-now tr))))
     (implies (and (natp id) (< id (len tr)) (not (ra-closed id tr))
                   (eq (car (ra-at id tr)) :send)
                   (equal (cadr (ra-at id tr)) q)
                   (equal (caddr (ra-at id tr)) deadline)
                   (rx-match q a) (ra-profile a) (ra-configured cfg a)
                   (equal (car q) *r4-peer*) (natp (ra-now tr))
                   (< (ra-now tr) deadline) iv)
              (rx-step t cfg e (cons d tr))))
   :hints (("Goal" :use cp-open-wire
            :expand ((ra-at id (cons (list :deliver :client route (ra-wire t a iv)) tr)))
            :in-theory (enable rx-step rx-client ra-pending ra-at ra-disposition
                               ra-closed ra-now)))
   :rule-classes nil))
(local (defthm cp-parts
  (implies (equal ev (cp-entry f))
           (and (eq (car ev) :send) (equal (cadr ev) (cp-query f))
                (equal (caddr ev) (cp-until f))))
  :hints (("Goal" :in-theory (enable cp-entry))) :rule-classes nil))
(defthm cp-accept-step
  (let ((x (cp-delivery f reply (ra-now tr))))
    (implies (and x f (cp-resolves cfg (cp-query f))
                  (natp (cp-pos f)) (< (cp-pos f) (len tr))
                  (not (ra-closed (cp-pos f) tr))
                  (equal (ra-at (cp-pos f) tr) (cp-entry f)))
             (rx-step t cfg (cp-accept f x tr)
                      (cons (cp-receipt route reply x) tr))))
  :hints (("Goal" :use ((:instance cp-parts (ev (ra-at (cp-pos f) tr)))
                         (:instance cp-native-accept (now (ra-now tr)))
                         (:instance cp-wire-valid
                            (id (cp-pos f)) (q (cp-query f))
                            (a (rx-delivered (cp-delivery f reply (ra-now tr))))
                            (deadline (cp-until f)) (iv (r4-iv reply))))
           :in-theory (enable cp-entry cp-accept cp-receipt)))
  :rule-classes nil)

(local (defthm cp-deliver-step
  (rx-step t cfg (cp-receipt route reply x) tr)
  :hints (("Goal" :in-theory (enable cp-receipt rx-step ra-disposition)))))
(local (defthm cp-valid-cons
  (equal (rx-valid t cfg (cons e tr)) (and (rx-step t cfg e tr) (rx-valid t cfg tr)))
  :hints (("Goal" :in-theory (enable rx-valid)))))
(defthm cp-reception
  (implies (and (rx-valid t cfg (cp-log s)) (cp-synced cfg s))
           (rx-valid t cfg (cp-log (cp-receive route reply s))))
  :hints (("Goal" :use ((:instance cp-accept-step (f (cp-flight s)) (tr (cp-log s))))
           :in-theory (enable cp-receive cp-keep cp-finish cp-state cp-log))))

(local
 (defthm cp-begin-valid
   (implies (and (rx-valid t cfg tr) (ra-vacant (ra-scope (cp-query f)) tr)
                 (cp-issued cfg f tr))
            (rx-valid t cfg (cp-log (cp-begin f tr))))
   :hints (("Goal" :in-theory (enable cp-entry cp-log cp-begin cp-state
                                       rx-step ra-disposition)))))
(local
 (defthm cp-tick-valid
   (implies (and (rx-valid t cfg (cp-log s)) (natp now) (<= (ra-now (cp-log s)) now))
            (rx-valid t cfg (cp-log (cp-keep (list :tick now) s))))
   :hints (("Goal" :in-theory (enable rx-step ra-disposition cp-keep cp-log cp-state)))))
(local
 (defthm cp-dispose-valid
   (let ((tr (cp-log s)) (f (cp-flight s)))
     (implies (and (rx-valid t cfg tr) (cp-synced cfg s)
                   (member-eq op '(:lost :transport :timeout))
                   f (or (not (eq op :timeout)) (<= (cp-until f) (ra-now tr))))
              (rx-valid t cfg (cp-log (cp-close op f tr)))))
   :hints (("Goal" :in-theory (enable cp-entry cp-close cp-finish cp-log cp-state
                                       rx-step ra-disposition)))))

(defthm cp-progress-valid
  (let ((s (cp-project owner xs)))
    (implies (and (rx-valid t cfg (cp-log s)) (cp-synced cfg s) (cp-domain cfg a s))
             (rx-valid t cfg (cp-log (cp-progress a s)))))
  :hints (("Goal"
           :use ((:instance cp-vacant (k (ra-scope (cp-query (cp-start a (cp-project owner xs)))))))
           :in-theory (e/d (cp-progress cp-domain)
                           (cp-project cp-synced cp-issued ra-vacant ra-scope)))))
(local (defthm cp-a7b-step
  (let ((s (cp-project owner xs)))
    (implies (and (rx-valid t cfg (cp-log s)) (cp-synced cfg s) (cp-domain cfg a s))
             (ra-a7b (cp-log (cp-progress a s)))))
  :hints (("Goal" :use ((:instance rx-valid-a7b
                                   (tr (cp-log (cp-progress a (cp-project owner xs))))
                                   (fix t)))
           :in-theory (disable ra-a7b cp-synced cp-project)))))
(local (defthm cp-empty
  (and (rx-valid t cfg nil) (ra-a7b nil) (cp-synced cfg nil))
  :hints (("Goal" :in-theory (enable cp-log cp-flight rx-valid ra-a7b)))))
(defthm cp-history
  (let ((s (cp-project owner xs)))
    (implies (cp-scheduled owner cfg xs)
             (and (rx-valid t cfg (cp-log s)) (ra-a7b (cp-log s)) (cp-synced cfg s))))
  :hints (("Goal" :induct (cp-project owner xs)
           :in-theory (disable cp-synced ra-a7b))))
