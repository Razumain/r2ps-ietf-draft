; W7.4b. Instantiate the policy-dependent obligations on the same
; lifecycle and at an arbitrary chronological prefix of that projection.
(in-package "ACL2")
(include-book "nk")

(local (in-theory (disable ul-history ul-epoch-zero r-alpha sp-nk-valid
                           sp-map sp-commit-evidence sp-ordinary ds-derives
                           sp-frame sp-key sp-nk-state sp-action
                           nk-b po-u po-c po-h)))

(defthm ul-nk-prefix
  (implies (sp-nk-valid tr p)
           (sp-nk-valid (nthcdr i tr) p))
  :hints (("Goal" :induct (nthcdr i tr)
           :in-theory (enable nthcdr sp-nk-valid sp-trace-p sp-nk-conform)))
  :rule-classes nil)

(defthm ul-nk-obligations
  (let* ((tr (r-alpha "opaque" client :c1 clock xs))
         (prefix (nthcdr i tr)))
    (implies (and (ul-history initial client clock xs)
                  (ul-epoch-zero client xs))
             (and (sp-nk-valid prefix p)
                  (no-duplicatesp-equal (sp-map tr))
                  (implies (consp prefix)
                           (sp-commit-evidence (car prefix) (cdr prefix)))
                  (implies (sp-ordinary sid prefix)
                           (not (ds-derives (sp-key sid) (sp-frame prefix)))))))
  :hints (("Goal" :use (ul-nk-valid
                         (:instance ul-nk-prefix
                           (tr (r-alpha "opaque" client :c1 clock xs)))
                         (:instance sp-nk-obligations
                           (tr (r-alpha "opaque" client :c1 clock xs))))))
  :rule-classes nil)

(local
 (defthm ul-nk-admitted
   (implies (and (sp-nk-valid tr p) (consp tr))
            (sp-nk-permits (car tr) (cdr tr) p))
   :hints (("Goal" :in-theory (e/d (sp-nk-valid sp-nk-conform)
                                     (sp-nk-permits sp-trace-p))))
   :rule-classes nil))


; A projected release carries no :matched tag. Prove the payment
; statement for every release rather than assuming a match observation.
(local
 (defthm ul-policy-bound
   (let ((ledger (sp-state c tr p)))
     (<= (po-c ledger) (po-b (po-h ledger) p)))
   :hints (("Goal" :use sp-state-invariant
            :in-theory (e/d (po-ok) (sp-state-invariant sp-state))))
   :rule-classes nil))

(local
 (defthm ul-nk-bound
   (let ((ledger (sp-nk-state c tr p)))
     (<= (po-c ledger) (nk-b (po-h ledger) p)))
   :hints (("Goal"
            :use ((:functional-instance ul-policy-bound
                   (po-b nk-b) (po-admit nk-admit) (po-update nk-update)
                   (po-aux-ok nk-aux-ok) (po-step nk-step)
                   (sp-state sp-nk-state)))
            :in-theory (enable po-shape po-i po-h po-c po-u nk-b)
            :expand ((sp-nk-state c tr p) (nk-step e s p))))
   :rule-classes nil))

(local
 (defthm ul-nk-release
   (let* ((e (car prefix)) (c (cadr e))
          (before (sp-nk-state c (cdr prefix) p))
          (after (sp-nk-state c prefix p)))
     (implies (and (consp prefix) (sp-nk-permits e (cdr prefix) p)
                   (eq (car (sp-action e)) :release))
              (and (< 0 (po-u before))
                   (equal (po-u after) (- (po-u before) 1))
                   (equal (po-c after) (po-c before)))))
   :hints (("Goal" :expand (sp-nk-state (cadar prefix) prefix p)
            :in-theory (enable sp-nk-permits nk-admit nk-step po-move po-u po-c)))
   :rule-classes nil))

(defthm ul-nk-paid
  (let* ((tr (r-alpha "opaque" client :c1 clock xs))
         (prefix (nthcdr i tr)) (e (car prefix)) (c (cadr e))
         (before (sp-nk-state c (cdr prefix) p))
         (after (sp-nk-state c prefix p)))
    (implies (and (ul-history initial client clock xs)
                  (ul-epoch-zero client xs)
                  (consp prefix) (eq (car (sp-action e)) :release))
             (and (< 0 (po-u before))
                  (equal (po-u after) (- (po-u before) 1))
                  (equal (po-c after) (po-c before))
                  (<= (po-c before) (nk-b (po-h before) p)))))
  :hints (("Goal"
           :use (ul-nk-valid
                 (:instance ul-nk-prefix
                   (tr (r-alpha "opaque" client :c1 clock xs)))
                 (:instance ul-nk-admitted
                   (tr (nthcdr i (r-alpha "opaque" client :c1 clock xs))))
                 (:instance ul-nk-release
                   (prefix (nthcdr i (r-alpha "opaque" client :c1 clock xs))))
                 (:instance ul-nk-bound
                   (c (cadar (nthcdr i (r-alpha "opaque" client :c1 clock xs))))
                   (tr (cdr (nthcdr i (r-alpha "opaque" client :c1 clock xs))))))
           :in-theory (disable sp-nk-permits)))
  :rule-classes nil)
