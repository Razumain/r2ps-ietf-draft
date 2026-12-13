; W4.9 provisional defensive slice, GOALS b7ae03c G5o.
; Small independent policy to exercise the concurrent premise. No
; deployment recommendation is implied. Two reservations per interval.
(in-package "ACL2")
(include-book "opa-witness")

(defun oa-two-budget (h p) (declare (ignore h p)) 2)
(defun oa-two-admit (a x p)
  (declare (ignore p))
  (case (car a)
    (:evaluate-request (< (po-c x) 2))
    (:release (< 0 (po-u x)))
    ((:reopen-admin :reopen-auto) nil)
    (otherwise t)))
(defun oa-two-aux (x p) (declare (ignore x p)) t)
(defun oa-two-update (a x p) (declare (ignore a x p)) nil)
(defun oa-two-step (a x p)
  (if (oa-two-admit a x p) (po-move a x (oa-two-update a x p)) x))
(oa-policy-def oa-two-state oa-two-permits oa-two-conform oa-two-valid
               oa-two-step oa-two-admit sp-allow)
(oa-prefix-def oa-two-row oa-two-all oa-two-budget)
(defthm oa-g5o-concurrent-policy
  (implies (oa-two-valid s tr p)
           (and (oa-two-all s tr p) (no-duplicatesp-equal (oa-history s tr))))
  :hints (("Goal"
           :use ((:functional-instance oa-g5o
                   (po-b oa-two-budget) (po-admit oa-two-admit)
                   (po-aux-ok oa-two-aux) (po-update oa-two-update)
                   (po-step oa-two-step) (sp-filter sp-allow)
                   (oa-state oa-two-state) (oa-permits oa-two-permits)
                   (oa-conform oa-two-conform) (oa-valid oa-two-valid)
                   (oa-row oa-two-row) (oa-all oa-two-all)))
           :in-theory (enable po-shape po-i po-h po-c)
           :expand ((oa-two-all s tr p) (oa-two-state tr p)
                    (oa-two-conform tr p) (oa-two-step e s p))))
  :rule-classes nil)
(defthm oa-two-live-witness
  (and (oa-two-valid *oa-s* *oa-overlap* nil)
       (oa-two-all *oa-s* *oa-overlap* nil)
       (equal (oa-count *oa-s* (cddr *oa-overlap*)) '(0 2 0 0))
       (equal (oa-count *oa-s* (cdr *oa-overlap*)) '(0 2 0 1))
       (equal (oa-count *oa-s* *oa-overlap*) '(0 2 0 2))
       (equal (len (oa-history *oa-s* *oa-overlap*)) 2)
       (no-duplicatesp-equal (oa-history *oa-s* *oa-overlap*)))
  :rule-classes nil)

; Explicit form of the recommended N/K instance at any prefix.
(defthm oa-nk-row-at
  (implies (oa-nk-all s tr p) (oa-nk-row s (nthcdr j tr) p))
  :hints (("Goal" :use ((:functional-instance oa-all-at
                   (po-b nk-b) (po-admit nk-admit)
                   (po-aux-ok nk-aux-ok) (po-update nk-update)
                   (po-step nk-step) (oa-row oa-nk-row) (oa-all oa-nk-all)))
           :in-theory (enable po-shape po-i po-h po-c)
           :expand ((oa-nk-all s tr p) (nk-step e s p)))))
(defthm oa-h-natural (natp (oa-h tr))
  :hints (("Goal" :in-theory (enable oa-h)))
  :rule-classes :type-prescription)
(defthm oa-g5o-nk-explicit
  (implies (and (posp n) (posp k) (oa-nk-valid s tr (cons n k)))
           (let* ((xs (nthcdr j tr)) (r (len (oa-releases s xs)))
                  (c (len (oa-charges s xs))) (h (oa-h xs)))
             (and (<= r c) (<= c (min k (* n (+ 1 h)))))))
  :hints (("Goal" :use ((:instance oa-g5o-nk (p (cons n k)))
                        (:instance oa-nk-row-at (p (cons n k))))
           :in-theory (e/d (nk-n nk-k nk-b)
                           (oa-nk-row-at oa-nk-all oa-nk-valid oa-history))))
  :rule-classes nil)
