; W7.4b. The only extra field condition is also necessary on this SP
; projection. The initial NK epoch is zero and there is no projected
; reopening in ul-order. A successful KE3 changes the interval only.
(in-package "ACL2")
(include-book "nk")

(local
 (defthm ul-nk-tail
   (implies (sp-nk-conform (append chunk tr) p)
            (sp-nk-conform tr p))
   :hints (("Goal" :induct (len chunk)
            :in-theory (disable sp-nk-permits)))))

(local
 (defthm ul-nk-required
   (implies (nk-admit e ledger p)
            (equal (cadr e) (nk-epoch ledger)))
   :hints (("Goal" :in-theory (enable nk-admit)))
   :rule-classes nil))

(local
 (defthm ul-nk-id
   (implies (ul-nk-sync s tr p)
            (equal (nk-epoch (sp-nk-state :c1 tr p)) 0))
   :hints (("Goal" :in-theory (enable ul-nk-sync)))
   :rule-classes nil))

(local (in-theory (disable h-pending h-provider h-ledger nk-epoch nk-admit
                            nk-step ul-nk-sync sp-phase sp-box r-n r-label
                            r-header r-iv r-block ul-open ul-emit ul-commit)))

(local
 (defthm ul-nk-start-epoch
   (implies (and (ul-nk-sync s tr p)
                 (sp-nk-conform (append (ul-chunk :start row clock tr) tr) p))
            (ul-epoch-ok :start row))
   :hints (("Goal" :use (ul-nk-id
                         (:instance ul-nk-required
                           (e (list :evaluate-request
                                    (nk-epoch (h-ledger (h-get :before row) (h-get :req row)))
                                    (+ 1 (len tr)) t))
                           (ledger (sp-nk-state :c1 tr p))))
            :in-theory (enable r-opaque-start sp-nk-state sp-action
                               sp-nk-permits sp-nk-conform)))
   :rule-classes nil))

(local
 (defthm ul-nk-finish-epoch
   (implies (and (ul-nk-sync s tr p) (ul-admit row s)
                 (sp-nk-conform (append (ul-chunk :finish row clock tr) tr) p))
            (ul-epoch-ok :finish row))
   :hints (("Goal" :use (ul-nk-id
                         (:instance ul-nk-required
                           (e (list :success
                                    (nk-epoch (h-get :ledger
                                              (h-pending (h-get :before row)
                                                         (h-get :req row))))
                                    (caddr (sp-phase :c1 tr)) t))
                           (ledger (sp-nk-state :c1 tr p))))
            :in-theory (enable r-task-view ul-session ul-admit r-opaque-finish
                               sp-nk-state sp-action sp-nk-permits sp-nk-conform)))
   :rule-classes nil))

(local
 (defthm ul-nk-required-row
   (let ((k (ul-kind client x)))
     (implies (and (ul-nk-sync s tr p)
                   (ul-discipline k (cadr x) s clock)
                   (sp-nk-conform (append (r-block "opaque" client :c1 clock x tr) tr) p))
              (ul-epoch-ok k (cadr x))))
   :hints (("Goal" :use ((:instance ul-nk-start-epoch (row (cadr x)))
                          (:instance ul-nk-finish-epoch (row (cadr x))))
            :in-theory (disable ul-chunk ul-admit sp-nk-conform)))
   :rule-classes nil))

(local (in-theory (disable ul-discipline ul-block ul-epoch-ok ul-kind
                           sp-nk-conform ul-next ul-nk-tail)))

(defthm ul-nk-necessary
  (implies (and (ul-order client clock xs)
                (sp-nk-conform (r-alpha "opaque" client :c1 clock xs) p))
           (ul-epoch-zero client xs))
  :hints (("Goal" :induct (ul-fold client xs))
          ("Subgoal *1/2"
           :use ((:instance ul-nk-tail
                  (chunk (r-block "opaque" client :c1 clock (car xs)
                                  (r-alpha "opaque" client :c1 clock (cdr xs))))
                  (tr (r-alpha "opaque" client :c1 clock (cdr xs))))
                 (:instance ul-nk-conform (xs (cdr xs)))
                 (:instance ul-nk-required-row
                  (x (car xs)) (s (ul-fold client (cdr xs)))
                  (tr (r-alpha "opaque" client :c1 clock (cdr xs)))))))
  :rule-classes nil)

(defthm ul-nk-iff
  (implies (ul-history initial client clock xs)
           (iff (sp-nk-valid (r-alpha "opaque" client :c1 clock xs) p)
                (ul-epoch-zero client xs)))
  :hints (("Goal" :use (ul-nk-necessary ul-nk-valid)
           :in-theory (e/d (ul-history sp-nk-valid)
                            (ul-order ul-origin ul-epoch-zero r-alpha r-concrete
                             sp-trace-p))))
  :rule-classes nil)
