;; W7.4c. Compute the accounting word from every concrete receipt
;; and every local control in order. No pre-linked trace is an input.
(in-package "ACL2")
(include-book "oa-step")
(include-book "physical")

(defun wo-path (initial client xs)
  (if (atom xs)
      (and (null xs) (h-account-params (h-get :params initial))
           (equal (wc-book client initial) (h-zero)))
    (and (wc-domain client (car xs) (wc-last initial client (cdr xs)))
         (wo-path initial client (cdr xs)))))

(defun wo-project (initial client xs s)
  (if (atom xs) nil
    (let ((k (wc-kind client (car xs) (wc-last initial client (cdr xs)))))
      (wo-advance k s (wo-project initial client (cdr xs) s)))))

(defun wo-count (initial client xs)
  (if (atom xs) 0
    (+ (if (eq (wc-kind client (car xs) (wc-last initial client (cdr xs))) :reserve)
           1 0)
       (wo-count initial client (cdr xs)))))

(local
 (defthm wo-unlock-closed
   (implies (eq (wc-kind client x st) :unlock)
            (not (h-account-open (wc-book client st))))
   :hints (("Goal"
            :use (:instance wc-unlock (now (cadr x)) (permit (caddr x)))
            :in-theory (e/d (wc-rx-kind) (wc-book h-local-scope wc-subject))))
   :rule-classes nil))

(local (in-theory (disable wc-domain wc-book wc-kind wc-post
                           wo-advance wo-open r5-linked r5-state oa-history
                           oa-i oa-h oa-charges r5-numbered r5-valid r5-all
                           r5-conform po-i po-h po-c)))

(defthm wo-row
  (let ((p (h-get :params st)) (k (wc-kind client x st)) (post (wc-post client x st)))
    (implies (and (wc-domain client x st)
                  (wo-link s tr p (wc-book client st)))
             (and (equal (h-get :params post) p)
                  (wo-link s (wo-advance k s tr) p (wc-book client post)))))
  :hints (("Goal" :use (wc-physical-step wo-unlock-closed
                        (:instance wo-account-step (k (wc-kind client x st))
                                   (p (h-get :params st)) (ledger (wc-book client st))))
           :expand (wo-advance nil s tr)))
  :rule-classes nil)

(defthm wo-path-link
  (let ((p (h-get :params initial))
        (post (wc-last initial client xs))
        (tr (wo-project initial client xs s)))
    (implies (wo-path initial client xs)
             (and (equal (h-get :params post) p)
                  (wo-link s tr p (wc-book client post)))))
  :hints (("Goal" :induct (wo-project initial client xs s))
          ("Subgoal *1/2" :use ((:instance wo-row
                                            (st (wc-last initial client (cdr xs)))
                                            (x (car xs))
                                            (tr (wo-project initial client (cdr xs) s)))))
          ("Subgoal *1/1" :use ((:instance wo-initial (p (h-get :params initial))))))
  :rule-classes nil)

;; Each charged receipt produces exactly one release identity in
;; oa-history. Closing an interval does not erase it. No other receipt
;; contributes an identity, regardless of the policy instance.
(defthm wo-output
  (equal (oa-history s (wo-advance k s tr))
         (if (eq k :reserve)
             (cons (oa-result (oa-ticket s (r5-ke2 tr :continue))) (oa-history s tr))
           (oa-history s tr)))
  :hints (("Goal" :in-theory (e/d (wo-advance oa-history oa-release)
                                   (oa-ticket oa-result oa-h r5-ke2))
           :expand ((r5-ke2 tr :continue))))
  :rule-classes nil)

(defthm wo-count-exact
  (equal (len (oa-history s (wo-project initial client xs s)))
         (wo-count initial client xs))
  :hints (("Goal" :induct (wo-project initial client xs s))
          ("Subgoal *1/1" :expand (oa-history s nil))
          ("Subgoal *1/2" :use ((:instance wo-output
                                        (k (wc-kind client (car xs)
                                                    (wc-last initial client (cdr xs))))
                                        (tr (wo-project initial client (cdr xs) s)))))))

;; r5-g5o is the W7.4 functional instance of oa-g5o. Its r5-all
;; includes every strict prefix, in particular the prefix just before
;; a verified settlement resets the live counts.
(defthm wo-g5o
  (let* ((p (h-get :params initial))
         (ledger (wc-book client (wc-last initial client xs)))
         (tr (wo-project initial client xs s)))
    (implies (wo-path initial client xs)
             (and (r5-linked s tr p ledger)
                  (r5-all s tr p)
                  (no-duplicatesp-equal (oa-history s tr))
                  (equal (len (oa-history s tr)) (wo-count initial client xs))
                  (equal (oa-i tr) (po-i ledger))
                  (equal (oa-h tr) (po-h ledger))
                  (equal (len (oa-charges s tr)) (po-c ledger)))))
  :hints (("Goal" :use (wo-path-link
                        (:instance r5-g5o (p (h-get :params initial))
                                   (tr (wo-project initial client xs s)))
                        (:instance r5-counts (p (h-get :params initial))
                                   (tr (wo-project initial client xs s))))
           :in-theory (enable wo-link r5-linked r5-valid)))
  :rule-classes nil)
