;; W7.4b. One forward simulation over an arbitrary newest-first history.
(in-package "ACL2")
(include-book "u-block")
(include-book "../agreement")

;; Two distinct computational obligations for an accepted request.
;; The input to each is the public prefix, without any later events.
(defun ul-packet (row clock tr)
  (let ((e (r-request :accept :c1 row clock)))
    (r-envelope e (cons (list :received (nth 6 e)) tr))))
(defun ul-origin (client clock xs)
  (if (atom xs) t
    (and (implies (eq (ul-kind client (car xs)) :sign)
                  (ul-packet (cadar xs) clock (r-alpha "opaque" client :c1 clock (cdr xs))))
         (ul-origin client clock (cdr xs)))))

(local (defthm ul-silent
  (and (not (ul-chunk nil row clock tr))
       (equal (ul-next nil row s) s)
       (r-local-checks "opaque" nil tr))))

(local (in-theory (disable ul-sync ul-next ul-chunk ul-kind ul-open ul-admit
                            ul-commit ul-emit r-envelope r-local-checks r-block
                            r-concrete r-request r-schedule)))

(defthm ul-preserve
  (let ((block (r-block "opaque" client :c1 clock x tr))
        (k (ul-kind client x)))
    (implies (and (ul-sync s tr)
                  (ul-discipline k (cadr x) s clock)
                  (implies (eq k :sign) (ul-packet (cadr x) clock tr)))
             (and (r-local-checks "opaque" block tr)
                  (ul-sync (ul-next k (cadr x) s) (append block tr)))))
  :hints (("Goal" :use ((:instance ul-open-step (row (cadr x)))
                         (:instance ul-admit-step (row (cadr x)))
                         (:instance ul-emit-step (row (cadr x)))
                         (:instance ul-commit-step (row (cadr x))))
           :in-theory (enable ul-discipline ul-packet)))
  :rule-classes nil)

(defthm ul-representation
  (implies (and (ul-order client clock xs) (ul-origin client clock xs))
           (and (ul-sync (ul-fold client xs) (r-alpha "opaque" client :c1 clock xs))
                (r-coupled "opaque" client :c1 clock xs)))
  :hints (("Goal" :induct (ul-fold client xs)
           :in-theory (disable ul-discipline ul-packet ul-block))
          ("Subgoal *1/2" :use ((:instance ul-preserve
             (x (car xs)) (s (ul-fold client (cdr xs)))
             (tr (r-alpha "opaque" client :c1 clock (cdr xs)))))))
  :rule-classes nil)

(defun ul-history (initial client clock xs)
  (and (r-concrete initial xs) (ul-order client clock xs) (ul-origin client clock xs)))

;; Neither an L1 step nor a schedule, trace validity, correspondence,
;; record, payment or synchronization invariant is an input.
(defthm ul-simulation
  (let ((tr (r-alpha "opaque" client :c1 clock xs)))
    (implies (ul-history initial client clock xs)
             (and (r-trace initial "opaque" client :c1 clock xs)
                  (sp-trace-p tr)
                  (ul-sync (ul-fold client xs) tr)
                  (no-duplicatesp-equal (sp-map tr)))))
  :hints (("Goal" :use (ul-representation
                    (:instance r-simulation (mech "opaque") (c :c1) (p :platform))
                    (:instance r-injective-history (mech "opaque") (c :c1)))
           :in-theory (e/d (r-trace fp-profile sp-client sp-honest)
                       (r-coupled r-alpha ul-fold ul-order ul-origin sp-map))))
  :rule-classes nil)
