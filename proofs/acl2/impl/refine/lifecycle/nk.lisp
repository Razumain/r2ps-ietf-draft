; W7.4b. NK conformance of exactly the SP trace from ul-simulation.
; The proof permits any number of successful lifecycle repetitions,
; stutters and an incomplete last cycle. p is arbitrary: the existing
; NK interface normalizes a missing or nonpositive limit to one.
(in-package "ACL2")
(include-book "nk-block")

(local (defthm ul-nk-empty
  (and (not (ul-chunk nil row clock tr))
       (equal (ul-next nil row s) s)
       (sp-nk-conform nil p))))

(local (in-theory (disable ul-next ul-chunk ul-kind ul-open ul-admit
                            ul-commit ul-emit r-block ul-epoch-ok
                            ul-nk-sync sp-nk-conform sp-nk-state)))

(defthm ul-nk-preserve
  (let* ((k (ul-kind client x))
         (next (append (r-block "opaque" client :c1 clock x tr) tr)))
    (implies (and (ul-nk-sync s tr p) (sp-nk-conform tr p)
                  (ul-discipline k (cadr x) s clock)
                  (ul-epoch-ok k (cadr x)))
             (and (ul-nk-sync (ul-next k (cadr x) s) next p)
                  (sp-nk-conform next p))))
  :hints (("Goal" :use ((:instance ul-nk-start (row (cadr x)))
                         (:instance ul-nk-finish (row (cadr x)))
                         (:instance ul-nk-send (row (cadr x)))
                         (:instance ul-nk-sign (row (cadr x))))
           :in-theory (enable ul-discipline)))
  :rule-classes nil)

; No envelope assumption is needed to establish accounting alone.
(defthm ul-nk-conform
  (let ((tr (r-alpha "opaque" client :c1 clock xs)))
    (implies (and (ul-order client clock xs) (ul-epoch-zero client xs))
             (and (ul-nk-sync (ul-fold client xs) tr p)
                  (sp-nk-conform tr p))))
  :hints (("Goal" :induct (ul-fold client xs)
           :in-theory (disable ul-discipline ul-block))
          ("Subgoal *1/1" :use ul-nk-initial)
          ("Subgoal *1/2" :use ((:instance ul-nk-preserve
             (x (car xs)) (s (ul-fold client (cdr xs)))
             (tr (r-alpha "opaque" client :c1 clock (cdr xs)))))))
  :rule-classes nil)

(defthm ul-nk-valid
  (let ((tr (r-alpha "opaque" client :c1 clock xs)))
    (implies (and (ul-history initial client clock xs)
                  (ul-epoch-zero client xs))
             (and (sp-nk-conform tr p)
                  (sp-nk-valid tr p))))
  :hints (("Goal" :use (ul-nk-conform ul-simulation)
           :in-theory (e/d (ul-history sp-nk-valid)
                            (ul-order ul-origin ul-fold ul-epoch-zero sp-trace-p
                             r-concrete r-trace r-alpha ul-sync sp-map))))
  :rule-classes nil)
