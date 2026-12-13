(in-package "ACL2")
(include-book "order")
(include-book "physical")
(include-book "nk")
(include-book "nk-paid")

(local (in-theory (disable wc-kind wc-last wc-post wc-book wc-fold ul-sync wc-next
  r-local-checks wc-chunk wc-ready r-valid r-initial sp-trace-p wc-l3-step
  wn-sync sp-nk-conform h-budget-nk wc-nk-call)))

(defthm wc-domain-head
  (implies (wc-history initial client clock (cons x xs))
           (wc-domain client x (wc-last initial client xs)))
  :hints (("Goal" :in-theory (enable wc-ready)))
  :rule-classes nil)

(defthm wc-service
  (let ((tr (wc-alpha initial client clock xs)))
    (implies (wc-order initial client clock xs)
             (and (ul-sync (wc-fold initial client xs) tr)
                  (sp-trace-p tr))))
  :hints (("Goal" :induct (wc-alpha initial client clock xs)
           :in-theory (enable wc-fold))
          ("Subgoal *1/1" :in-theory (enable wc-fold sp-trace-p))
          ("Subgoal *1/2" :use
           ((:instance wc-enabled (s (wc-fold initial client (cdr xs)))
              (row (cadar xs)) (ledger (wc-book client (wc-last initial client (cdr xs))))
              (k (wc-kind client (car xs) (wc-last initial client (cdr xs))))
              (tr (wc-alpha initial client clock (cdr xs))))
            (:instance r-stuttering-simulation (mech "opaque")
              (tr (wc-alpha initial client clock (cdr xs)))
              (block (wc-chunk (wc-kind client (car xs) (wc-last initial client (cdr xs)))
                               (cadar xs) (wc-book client (wc-last initial client (cdr xs)))
                               clock (wc-alpha initial client clock (cdr xs))))))
           :in-theory (enable r-valid wc-fold)))
  :rule-classes nil)

(defthm wc-nk-step
  (let* ((k (wc-kind client x st)) (s (wc-book client st))
         (post (wc-post client x st))
         (next (append (wc-chunk k (cadr x) s clock tr) tr)))
    (implies (and (wc-domain client x st) (equal (h-get :params st) p)
                  (wc-nk-call k s p) (wn-sync s tr p) (sp-nk-conform tr p))
             (and (equal (h-get :params post) p)
                  (wn-sync (wc-book client post) next p)
                  (sp-nk-conform next p))))
  :hints (("Goal" :use (wc-physical-step
                (:instance wn-step (k (wc-kind client x st)) (row (cadr x))
                              (ledger (wc-book client st)))
                (:instance wn-stutter (row (cadr x)) (ledger (wc-book client st))))
           :in-theory (e/d (wc-physical wc-nk-call) (wc-domain))))
  :rule-classes nil)

(defthm wc-policy
  (let* ((st (wc-last initial client xs)) (p (h-get :params initial))
         (tr (wc-alpha initial client clock xs)))
    (implies (wc-nk initial client clock xs)
             (and (equal (h-get :params st) p)
                  (wn-sync (wc-book client st) tr p) (sp-nk-conform tr p))))
  :hints (("Goal" :induct (wc-alpha initial client clock xs)
           :in-theory (enable wc-last))
          ("Subgoal *1/1" :use ((:instance wn-base (p (h-get :params initial))))
           :in-theory (enable wc-last))
          ("Subgoal *1/2" :use
           ((:instance wc-domain-head (x (car xs)) (xs (cdr xs)))
            (:instance wc-nk-step (st (wc-last initial client (cdr xs))) (x (car xs))
                      (tr (wc-alpha initial client clock (cdr xs))) (p (h-get :params initial))))
           :in-theory (e/d (wc-last) (wc-domain))))
  :rule-classes nil)

;; No supplied symbolic schedule and no upper bound on the number of
;; reopenings. The result uses one SP trace for all selected operations.
(defthm wc-simulation
  (let* ((st (wc-last initial client xs)) (p (h-get :params initial))
         (tr (wc-alpha initial client clock xs))
         (physical (wc-book client st)) (symbolic (sp-nk-state :c1 tr p)))
    (implies (wc-nk initial client clock xs)
             (and (sp-nk-valid tr p)
                  (equal (po-i physical) (po-i symbolic))
                  (equal (po-c physical) (po-c symbolic))
                  (equal (po-h physical) (po-h symbolic))
                  (equal (po-u physical) (po-u symbolic))
                  (equal (nk-epoch physical) (nk-epoch symbolic))
                  (equal (nk-short physical) (nk-short symbolic))
                  (equal (nk-phase physical) (nk-phase symbolic)))))
  :hints (("Goal" :use (wc-service wc-policy
              (:instance wn-counts (ledger (wc-book client (wc-last initial client xs)))
                   (tr (wc-alpha initial client clock xs)) (p (h-get :params initial))))
            :in-theory (e/d (sp-nk-valid)
              (wc-order wc-alpha wc-nk-calls wc-concrete sp-nk-state po-i po-c po-h
                po-u nk-epoch nk-short nk-phase))))
  :rule-classes nil)
