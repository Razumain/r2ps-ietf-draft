; W7.4b. For a single ceremony the epoch checks reduce to two fields,
; even with arbitrarily many silent concrete steps.
(in-package "ACL2")
(include-book "u-single")
(include-book "nk-obligations")

(defun ul-spine-epochs (entries)
  (if (atom entries) t
    (and (ul-epoch-ok (caar entries) (cdar entries))
         (ul-spine-epochs (cdr entries)))))

(local (defthm ul-no-epoch (ul-epoch-ok nil row)))

(defthm ul-epoch-filter
  (equal (ul-epoch-zero client xs)
         (ul-spine-epochs (ul-spine client xs)))
  :hints (("Goal" :induct (ul-spine client xs)
           :in-theory (disable ul-epoch-ok ul-kind)))
  :rule-classes nil)

(defthm ul-single-epoch
  (let ((ys (cons (list :rx row) xs)))
    (implies (and (ul-single initial client xs first final send row)
                  (ul-epoch-ok :start first) (ul-epoch-ok :finish final))
             (ul-epoch-zero client ys)))
  :hints (("Goal" :use (ul-epoch-filter)
           :expand (ul-epoch-zero client (cons (list :rx row) xs))
           :in-theory (disable ul-epoch-zero ul-fields ul-packet ul-kind
                               ul-spine r-concrete h-pending h-ledger nk-epoch)))
  :rule-classes nil)

(defthm ul-single-nk
  (let* ((ys (cons (list :rx row) xs))
         (tr (r-alpha "opaque" client :c1 nil ys)))
    (implies (and (ul-single initial client xs first final send row)
                  (ul-epoch-ok :start first) (ul-epoch-ok :finish final))
             (and (ul-epoch-zero client ys)
                  (equal (len tr) 10)
                  (sp-nk-conform tr p)
                  (sp-nk-valid tr p))))
  :hints (("Goal"
           :use (ul-single-history ul-single-epoch
                 (:instance ul-nk-valid (clock nil) (xs (cons (list :rx row) xs)))
                 (:instance ul-simulation (clock nil) (xs (cons (list :rx row) xs))))
           :in-theory (e/d (ul-sync)
                           (ul-history ul-epoch-ok ul-single ul-time ul-fold ul-filter
                            ul-epoch-zero ul-at ul-ids ul-eps ul-ns ul-used ul-cache
                            ul-labels ul-active ul-no-iv sp-phase r-alpha sp-map
                            sp-nk-conform sp-nk-valid sp-trace-p r-trace))))
  :rule-classes nil)
