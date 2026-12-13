;; G5o: compare ordered occurrence lists, without using the final
;; counter (which is reset by a successful KE3). Histories newest first.
(in-package "ACL2")
(include-book "simulation")

(defun wc-tickets (op tr)
  (if (atom tr) nil
    (let ((a (sp-action (car tr))) (tail (wc-tickets op (cdr tr))))
      (if (and (eq (cadar tr) :c1) (eq (car a) op))
          (cons (list (cadr a) (caddr a)) tail)
        tail))))

(defun wc-use (x)
  (and (eq (car x) :rx) (rc-release (cadr x))))

;; Concrete side. Compute the ticket solely from the actual prefix
;; ledger and occurrence count maintained by the physical fold.
(defun wc-receipts (initial client xs)
  (if (atom xs) nil
    (let ((tail (wc-receipts initial client (cdr xs))))
      (if (wc-use (car xs))
          (cons (list (nk-epoch (wc-book client (wc-last initial client (cdr xs))))
                      (+ 1 (ul-time (wc-fold initial client (cdr xs))))) tail)
        tail))))

(defthm wc-length
  (equal (len (wc-receipts initial client xs)) (len (rc-events xs)))
  :hints (("Goal" :induct (wc-receipts initial client xs)
           :in-theory (disable rc-release wc-book wc-last wc-fold nk-epoch ul-time))))

(defthm wc-paid
  (implies (wc-concrete initial client xs)
           (rc-paid (rc-events xs)))
  :hints (("Goal" :induct (rc-events xs) :in-theory (disable wc-last rc-release
                          rc-payment r5-evaluation r-real))
          ("Subgoal *1/2" :use ((:instance rc-accounted (row (cadar xs))))))
  :rule-classes nil)

(defthm wc-use-iff
  (implies (wc-domain client x st)
           (iff (wc-use x) (eq (wc-kind client x st) :reserve)))
  :hints (("Goal" :in-theory (e/d (wc-rx-kind rc-release wc-scope)
                    (h-login h-opaque ul-lapse r-real ul-session h-final wc-valid h-unlock))))
  :rule-classes nil)

(local (in-theory (disable wc-domain wc-kind wc-last wc-book wc-use wc-ready
       wc-fold wc-next r-n ul-id ul-a ul-b ul-end sp-phase nk-epoch
       ul-sync sp-trace-p wc-chunk)))

(local
 (defthm wc-tag-step
   (implies (member-eq op '(:evaluate-request :release))
            (equal (wc-tickets op (append (wc-chunk k row ledger clock tr) tr))
                   (if (eq k :reserve)
                       (cons (list (nk-epoch ledger) (+ 1 (len tr)))
                             (wc-tickets op tr))
                     (wc-tickets op tr))))
   :hints (("Goal" :in-theory (enable wc-chunk sp-action)))))

(defthm wc-time
  (implies (wc-order initial client clock xs)
           (equal (ul-time (wc-fold initial client xs))
                  (len (wc-alpha initial client clock xs))))
  :hints (("Goal" :use wc-service
           :in-theory (e/d (ul-sync) (wc-order wc-alpha ul-time ul-at ul-ids
                        ul-eps ul-ns ul-used ul-cache ul-labels ul-active ul-no-iv))))
  :rule-classes nil)

(defthm wc-image
  (implies (and (wc-history initial client clock xs)
                (member-eq op '(:evaluate-request :release)))
           (equal (wc-tickets op (wc-alpha initial client clock xs))
                  (wc-receipts initial client xs)))
  :hints (("Goal" :induct (wc-alpha initial client clock xs)
           :in-theory (disable wc-l3-step ul-time))
          ("Subgoal *1/2" :use ((:instance wc-domain-head (x (car xs)) (xs (cdr xs)))
                        (:instance wc-use-iff (x (car xs))
                              (st (wc-last initial client (cdr xs))))
                        (:instance wc-time (xs (cdr xs))))))
  :rule-classes nil)

(local
 (defthm wc-size-step
   (and (<= (len tr) (len (append (wc-chunk k row ledger clock tr) tr)))
        (implies (eq k :reserve)
                 (< (len tr) (len (append (wc-chunk k row ledger clock tr) tr)))))
   :hints (("Goal" :in-theory (enable wc-chunk)))
   :rule-classes nil))

(local
 (defthm wc-serial-bound
   (let ((tr (wc-alpha initial client clock xs)))
     (implies (member-equal tag (wc-tickets :release tr))
              (<= (cadr tag) (len tr))))
   :hints (("Goal" :induct (wc-alpha initial client clock xs))
           ("Subgoal *1/2" :use ((:instance wc-size-step
              (k (wc-kind client (car xs) (wc-last initial client (cdr xs))))
              (row (cadar xs)) (ledger (wc-book client (wc-last initial client (cdr xs))))
              (tr (wc-alpha initial client clock (cdr xs)))))))
   :rule-classes nil))

(defthm wc-unique
  (no-duplicatesp-equal (wc-tickets :release (wc-alpha initial client clock xs)))
  :hints (("Goal" :induct (wc-alpha initial client clock xs))
          ("Subgoal *1/2" :use ((:instance wc-serial-bound (xs (cdr xs))
                  (tag (list (nk-epoch (wc-book client (wc-last initial client (cdr xs))))
                             (+ 1 (len (wc-alpha initial client clock (cdr xs))))))))))
  :rule-classes nil)
