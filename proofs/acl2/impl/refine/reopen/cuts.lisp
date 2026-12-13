;; Locate the intermediate physical states even if rows stutter.
(in-package "ACL2")
(include-book "bridge")

(defun wc-index (initial client xs n)
  (if (or (atom xs) (zp n)) 0
    (+ 1 (wc-index initial client (cdr xs)
                   (if (wc-kind client (car xs) (wc-last initial client (cdr xs)))
                       (- n 1) n)))))

(defun wc-op-count (ops)
  (if (atom ops) 0
    (+ (if (eq (car ops) :reserve) 1 0) (wc-op-count (cdr ops)))))

(local (in-theory (disable wc-kind wc-last wc-post wc-filter wc-book wc-fold
                  wc-nk wc-one wc-extend wc-alpha wc-order wc-history
                  wc-covered sp-nk-valid sp-nk-state wc-tally)))

(defthm wc-locate
  (let ((i (wc-index initial client xs n)))
    (equal (wc-ops initial client (nthcdr i xs))
           (nthcdr n (wc-ops initial client xs))))
  :hints (("Goal" :induct (wc-index initial client xs n) :in-theory (enable nthcdr)))
  :rule-classes nil)

(local (defthm wc-op-number
  (equal (wo-count initial client xs) (wc-op-count (wc-ops initial client xs)))
  :hints (("Goal" :induct (wc-ops initial client xs)))))

(defthm wc-three
  (let* ((tr (wc-alpha initial client nil xs))
         (s (wo-subject initial client seed ordinal))
         (oa (wo-project initial client xs s)))
    (implies (wc-one initial client xs a b c d admin e f)
             (and (equal tr (wc-extend initial client nil xs))
                  (equal (len (rc-events xs)) 3)
                  (equal (len (wc-tickets :release tr)) 3)
                  (equal (len (wc-tickets :evaluate-request tr)) 3)
                  (equal (len (oa-history s oa)) 3))))
  :hints (("Goal" :use (wc-one-history wc-main-simulation
                        (:instance wc-extends-projection (clock nil))
                        (:instance wc-accounted-count (clock nil)))
           :in-theory (e/d (wc-covered wc-nk)
                (wo-subject wo-project oa-history wo-releases r5-linked r5-all
                 wc-nk-calls rc-events rc-paid wc-ops wc-receipts wc-tickets))))
  :rule-classes nil)

;; n counts the most recent selected operations to discard. The
;; projected state and the physical state have identical public counts.
(defthm wc-reopening-cuts
  (let* ((ys (nthcdr (wc-index initial client xs n) xs))
         (tr (wc-extend initial client nil ys))
         (p (h-get :params initial))
         (counts (wc-tally (wc-book client (wc-last initial client ys)))))
    (implies (wc-one initial client xs a b c d admin e f)
             (and (sp-nk-valid tr p)
                  (equal (wc-tally (sp-nk-state :c1 tr p)) counts)
                  (implies (equal n 5) (equal counts '(0 0 1)))
                  (implies (equal n 3) (equal counts '(0 0 2)))
                  (implies (equal n 2) (equal counts '(0 1 2)))
                  (implies (equal n 1) (equal counts '(0 1 3)))
                  (implies (equal n 0) (equal counts '(1 0 0))))))
  :hints (("Goal" :use (wc-one-history wc-locate
               (:instance wc-prefix (clock nil) (i (wc-index initial client xs n)))
               (:instance wc-extends-projection (clock nil)
                    (xs (nthcdr (wc-index initial client xs n) xs)))
               (:instance wc-reopened (clock nil) (i (wc-index initial client xs n))))
           :in-theory (e/d (wc-nk) (wc-nk-calls wc-index wc-ops nthcdr))))
  :rule-classes nil)
