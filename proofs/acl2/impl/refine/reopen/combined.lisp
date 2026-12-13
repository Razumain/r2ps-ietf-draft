;; Join the service and G5o projections of the same receipt/control list.
(in-package "ACL2")
(include-book "tickets")
(include-book "counters")
(include-book "oa-subject")

(local (in-theory (disable wc-kind wc-post rc-release wc-l3-step wc-ready wc-fold
                           wc-domain wc-book wc-alpha wc-nk-calls wc-receipts
                           wc-tickets r5-all r5-linked wo-project oa-history
                           sp-nk-valid rc-paid wo-subject wo-releases wo-path)))

(defthm wc-accounted-count
  (implies (wc-history initial client clock xs)
           (equal (wo-count initial client xs) (len (rc-events xs))))
  :hints (("Goal" :induct (wc-last initial client xs))
          ("Subgoal *1/2" :use
           ((:instance wc-domain-head (x (car xs)) (xs (cdr xs)))
            (:instance wc-use-iff (x (car xs)) (st (wc-last initial client (cdr xs)))))))
  :rule-classes nil)

;; The subject is the fixed physical generation and record reference.
;; Equality of the two ordered SP ticket lists is stronger than a
;; comparison of their lengths. OA has its own injective release names.
(defun wc-covered (initial client clock xs seed ordinal)
  (let* ((s (wo-subject initial client seed ordinal))
         (p (h-get :params initial))
         (ledger (wc-book client (wc-last initial client xs)))
         (tr (wc-alpha initial client clock xs))
         (oa (wo-project initial client xs s))
         (tickets (wc-receipts initial client xs)))
    (and (sp-nk-valid tr p)
         (wo-releases initial client xs seed ordinal s)
         (rc-paid (rc-events xs))
         (equal (wc-tickets :evaluate-request tr) tickets)
         (equal (wc-tickets :release tr) tickets)
         (no-duplicatesp-equal tickets)
         (equal (len tickets) (len (rc-events xs)))
         (r5-linked s oa p ledger)
         (r5-all s oa p)
         (no-duplicatesp-equal (oa-history s oa))
         (equal (len (oa-history s oa)) (len (rc-events xs))))))

(defthm wc-g5o
  (implies (and (wc-nk initial client clock xs)
                (h-account-params (h-get :params initial))
                (equal (wc-book client initial) (h-zero)))
           (wc-covered initial client clock xs seed ordinal))
  :hints (("Goal" :use (wc-simulation wc-paid wo-from-history wo-fixed-subject
                   (:instance wo-g5o (s (wo-subject initial client seed ordinal)))
                   wc-accounted-count wc-unique
                   (:instance wc-image (op :release))
                   (:instance wc-image (op :evaluate-request)))
           :in-theory (disable wc-concrete wc-order wc-last wo-count rc-events
                               po-i po-h po-c po-u nk-epoch nk-short nk-phase
                               oa-i oa-h oa-charges sp-nk-state)))
  :rule-classes nil)

(defthm wc-g5o-prefix
  (implies (and (wc-nk initial client clock xs)
                (h-account-params (h-get :params initial))
                (equal (wc-book client initial) (h-zero)))
           (wc-covered initial client clock (nthcdr i xs) seed ordinal))
  :hints (("Goal" :use (wc-prefix (:instance wc-g5o (xs (nthcdr i xs))))
           :in-theory (disable wc-nk wc-covered nthcdr)))
  :rule-classes nil)
