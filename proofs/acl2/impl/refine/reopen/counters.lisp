;; Counter recurrence at every cut, before and after the admin call.
(in-package "ACL2")
(include-book "simulation")

(defun wc-tally (s) (list (po-i s) (po-h s) (po-c s)))
(defun wc-bump (k abc)
  (case k
    (:reserve (list (car abc) (cadr abc) (+ 1 (caddr abc))))
    (:unlock (list (car abc) (+ 1 (cadr abc)) (caddr abc)))
    (:success (list (+ 1 (car abc)) 0 0))
    (otherwise abc)))

(defun wc-ops (initial client xs)
  (if (atom xs) nil
    (let ((k (wc-kind client (car xs) (wc-last initial client (cdr xs))))
          (tail (wc-ops initial client (cdr xs))))
      (if k (cons k tail) tail))))

(defun wc-public (ops)
  (if (atom ops) '(0 0 0)
    (wc-bump (car ops) (wc-public (cdr ops)))))

(local (in-theory (disable po-i po-h po-c po-u wc-domain wc-book wc-kind wc-post
                         wc-nk-calls h-budget-nk wc-l3-step wc-ready wc-fold)))

(defthm wc-counter-effect
  (let* ((k (wc-kind client x st))
         (prior (wc-book client st)) (next (wc-book client (wc-post client x st))))
    (implies (wc-domain client x st)
             (equal (wc-tally next) (wc-bump k (wc-tally prior)))))
  :hints (("Goal" :use (wc-physical-step
               (:instance h-account-transition (s (wc-book client st))
                   (p (h-get :params st)) (event (wc-kind client x st)))
               (:instance h-account-no-refund (s (wc-book client st))
                   (p (h-get :params st)) (event (wc-kind client x st)))
               (:instance h-account-success-once (s (wc-book client st))
                   (p (h-get :params st))))
           :in-theory (enable wc-physical h-account-effect)))
  :rule-classes nil)

(defthm wc-actual-tally
  (implies (and (wc-history initial client clock xs)
                (equal (wc-tally (wc-book client initial)) '(0 0 0)))
           (equal (wc-tally (wc-book client (wc-last initial client xs)))
                  (wc-public (wc-ops initial client xs))))
  :hints (("Goal" :induct (wc-last initial client xs)
           :in-theory (disable wc-tally))
          ("Subgoal *1/2" :use ((:instance wc-domain-head (x (car xs)) (xs (cdr xs)))
              (:instance wc-counter-effect (x (car xs)) (st (wc-last initial client (cdr xs)))))))
  :rule-classes nil)

(defthm wc-prefix
  (implies (wc-nk initial client clock xs)
           (wc-nk initial client clock (nthcdr i xs)))
  :hints (("Goal" :induct (nthcdr i xs)
           :in-theory (enable wc-nk-calls nthcdr)))
  :rule-classes nil)

(defthm wc-correspondence
  (let* ((ys (nthcdr i xs))
         (tr (wc-alpha initial client clock ys)) (p (h-get :params initial))
         (s (wc-book client (wc-last initial client ys)))
         (public (wc-public (wc-ops initial client ys))))
    (implies (wc-nk initial client clock xs)
             (and (sp-nk-valid tr p)
                  (equal (wc-tally s) public)
                  (equal (wc-tally (sp-nk-state :c1 tr p)) public))))
  :hints (("Goal" :use (wc-prefix
                 (:instance wc-actual-tally (xs (nthcdr i xs)))
                 (:instance wc-simulation (xs (nthcdr i xs))))
           :in-theory (e/d (wc-tally)
              (wc-alpha wc-last wc-public wc-ops wc-order wc-concrete sp-nk-valid
                 sp-nk-state nk-epoch nk-short nk-phase))))
  :rule-classes nil)

;; The cumulative count in the reopened interval is 3. Only the
;; verified completion changes interval, resetting c and h together.
(defconst *wc-open* '(:unlock :expire :reserve :failure :reserve))
(defconst *wc-paid* (cons :reserve *wc-open*))
(defconst *wc-complete* (cons :success *wc-paid*))

(defthm wc-reopened
  (let* ((ys (nthcdr i xs))
         (tr (wc-alpha initial client clock ys))
         (s (wc-book client (wc-last initial client ys)))
         (ops (wc-ops initial client ys))
         (p (h-get :params initial)))
    (implies (wc-nk initial client clock xs)
             (and (sp-nk-valid tr p)
                  (equal (wc-tally (sp-nk-state :c1 tr p)) (wc-tally s))
                  (implies (equal ops '(:failure :reserve))
                           (equal (wc-tally s) '(0 0 1)))
                  (implies (equal ops (cdr *wc-open*))
                           (equal (wc-tally s) '(0 0 2)))
                  (implies (equal ops *wc-open*) (equal (wc-tally s) '(0 1 2)))
                  (implies (equal ops *wc-paid*) (equal (wc-tally s) '(0 1 3)))
                  (implies (equal ops *wc-complete*) (equal (wc-tally s) '(1 0 0))))))
  :hints (("Goal" :use wc-correspondence
           :in-theory (disable wc-tally wc-nk wc-alpha wc-last wc-ops sp-nk-state
                               sp-nk-valid wc-public)))
  :rule-classes nil)
