;; W7.4c. W7.4's G5o accounting projection across reopenings and
;; completed intervals. The single active released ticket is exactly
;; the top KE2. Silent concrete stutters leave this fact unchanged.
(in-package "ACL2")
(include-book "../ledger")

(defun wo-open (tr)
  (and (eq (caar tr) :ke2) (eq (nth 3 (car tr)) :continue)))

(defun wo-tail (k tr)
  (let ((run (cadar tr)) (epoch (caddar tr)))
    (case k
      (:failure (list :ke3 run epoch :failed))
      (:success (list :ke3 run epoch :verified))
      (:expire (list :expire run epoch))
      (:unlock (list :reopen-admin 0 (oa-h tr) :authorized)))))

;; Use the most permissive client continuation for each release.
;; This accounting observation does not assert receipt of a KE2.
;; The device and authorization references are abstract as in W7.4.
(defun wo-advance (k s tr)
  (case k
    (:reserve (r5-extend s tr :continue))
    ((:failure :success :expire :unlock) (cons (wo-tail k tr) tr))
    (otherwise tr)))

(defund wo-link (s tr p ledger)
  (and (r5-linked s tr p ledger)
       (iff (h-account-open ledger) (wo-open tr))))

(local
 (defthm wo-matched
   (implies (and (wo-open tr) (member-eq k '(:failure :success :expire)))
            (equal (oa-phase s (oa-ticket s (wo-tail k tr)) tr) :continue))
   :hints (("Goal" :expand ((oa-phase s (oa-ticket s (wo-tail k tr)) tr)
                             (oa-phase s (oa-ticket s (car tr)) tr))
            :in-theory (e/d (oa-ticket oa-reserve oa-release oa-success oa-reopen)
                            (oa-key oa-subject))))))

(local
 (defthm wo-protocol
   (implies (and (oa-protocol-p s tr) (not (eq (caar tr) :registration-finalize))
                 (member-eq k '(:failure :success :expire :unlock))
                 (or (eq k :unlock) (wo-open tr)))
            (oa-protocol-p s (cons (wo-tail k tr) tr)))
   :hints (("Goal" :use wo-matched
            :in-theory (e/d (oa-protocol-p) (oa-ticket wo-matched))))
   :rule-classes nil))

(local
 (defthm wo-ledger
   (implies (and (oa-ledger-p s tr) (r5-numbered tr)
                 (member-eq k '(:failure :success :expire :unlock)))
            (and (oa-ledger-p s (cons (wo-tail k tr) tr))
                 (r5-numbered (cons (wo-tail k tr) tr))))
   :hints (("Goal" :in-theory (enable oa-ledger-gate oa-reserve oa-release)))
   :rule-classes nil))

(local
 (defthm wo-policy
   (let ((x (r5-state tr p)) (y (r5-state (cons (wo-tail k tr) tr) p)))
     (implies (and (member-eq k '(:failure :success :expire :unlock))
                   (r5-conform tr p) (equal (po-u x) 0)
                   (implies (eq k :unlock) (<= (po-c x) (h-cap (+ 1 (po-h x)) p))))
              (and (r5-conform (cons (wo-tail k tr) tr) p)
                   (equal (po-i y) (if (eq k :success) (+ 1 (po-i x)) (po-i x)))
                   (equal (po-h y) (if (eq k :success) 0
                                     (if (eq k :unlock) (+ 1 (po-h x)) (po-h x))))
                   (equal (po-c y) (if (eq k :success) 0 (po-c x)))
                   (equal (po-u y) 0))))
   :hints (("Goal" :in-theory (enable po-i po-h po-c oa-action oa-reserve
                                       oa-release oa-reopen oa-success)))
   :rule-classes nil))

(local (in-theory (disable r5-state r5-valid r5-extend r5-numbered r5-conform
                           oa-ledger-p oa-protocol-p oa-trace-p po-i po-h po-c po-u
                           wo-open wo-tail)))

(local
 (defthm wo-settlement
   (implies (and (r5-linked s tr p ledger)
                 (member-eq k '(:failure :success :expire :unlock))
                 (or (eq k :unlock) (wo-open tr))
                 (h-account k ledger p))
            (r5-linked s (cons (wo-tail k tr) tr) p (h-account k ledger p)))
   :hints (("Goal"
            :use (wo-protocol wo-ledger wo-policy
                  (:instance h-account-success-once (s ledger))
                  (:instance h-account-unlock-fits (s ledger))
                  (:instance h-account-transition (s ledger) (event k)))
            :in-theory (enable r5-linked r5-valid oa-trace-p wo-tail h-account-effect)))
   :rule-classes nil))

(defthm wo-initial
  (implies (h-account-params p)
           (wo-link s nil p (h-zero)))
  :hints (("Goal" :use h-account-initial :in-theory (enable wo-link wo-open)))
  :rule-classes nil)

(defthm wo-account-step
  (implies (and (wo-link s tr p ledger)
                (member-eq k '(:reserve :failure :success :expire :unlock))
                (h-account k ledger p)
                (implies (eq k :unlock) (not (h-account-open ledger))))
           (wo-link s (wo-advance k s tr) p (h-account k ledger p)))
  :hints (("Goal"
           :use (wo-settlement
                 (:instance h-account-transition (event k) (s ledger))
                 (:instance r5-projection (outcome :continue)))
           :in-theory (enable wo-link wo-open wo-tail h-account-effect
                              r5-extend)))
  :rule-classes nil)
