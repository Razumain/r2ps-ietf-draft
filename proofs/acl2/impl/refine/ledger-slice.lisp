; W7.4. A non-circular source of the pre-link. Select the actual KE2
; commits for one generation in one uninterrupted accounting interval,
; newest first. Other transactions may change private data (for example
; expiration of a run), provided the three public counters are preserved.
; A successful KE3, change of generation or reopening ends this slice.
; This does not claim that a supplied selection exhausts all traffic.
(in-package "ACL2")
(include-book "ledger-transfer")

(defund r5-public (a b)
  (and (equal (po-c a) (po-c b))
       (equal (po-h a) (po-h b))
       (equal (po-i a) (po-i b))))

(defund r5-last (rows)
  (if (atom rows) (h-zero)
    (h-ledger (h-get :post (car rows)) (h-get :req (car rows)))))

; Outcomes are external. Neither an L1 predicate nor any bound is
; required of the selected receipts.
(defun r5-slice (rows outcomes s seed ordinal p)
  (if (atom rows) (and (null rows) (null outcomes) (h-account-params p))
    (let* ((row (car rows)) (st (h-get :before row)) (req (h-get :req row)))
      (and (r5-evaluation row) (equal (r5-subject row seed ordinal) s)
           (equal (h-get :params st) p)
           (r5-public (h-ledger st req) (r5-last (cdr rows)))
           (member-eq (car outcomes) '(:continue :stop))
           (r5-slice (cdr rows) (cdr outcomes) s seed ordinal p)))))

(defun r5-project (rows outcomes s)
  (if (atom rows) nil
    (r5-extend s (r5-project (cdr rows) (cdr outcomes) s) (car outcomes))))

(local (in-theory (disable r5-extend r5-valid r5-numbered r5-state po-c po-h po-i
                           h-ledger (:executable-counterpart r5-last) r5-all r5-row oa-history)))

(local
 (defthm r5-preserved
   (implies (and (r5-linked s tr p b) (r5-public a b))
            (r5-linked s tr p a))
   :hints (("Goal" :in-theory (enable r5-linked r5-public)))))

(local
 (defthm r5-one
   (implies (and (r5-linked s tr p b) (r5-evaluation row)
                 (equal (h-get :params (h-get :before row)) p)
                 (r5-public (h-ledger (h-get :before row) (h-get :req row)) b)
                 (member-eq outcome '(:continue :stop)))
            (r5-linked s (r5-extend s tr outcome) p
                       (h-ledger (h-get :post row) (h-get :req row))))
   :hints (("Goal" :use (r5-post-link
                         (:instance r5-preserved
                           (a (h-ledger (h-get :before row) (h-get :req row)))))
            :in-theory (e/d (r5-cut) (r5-preserved))))))

(defthm r5-slice-link
  (implies (r5-slice rows outcomes s seed ordinal p)
           (r5-linked s (r5-project rows outcomes s) p (r5-last rows)))
  :hints (("Goal" :induct (r5-project rows outcomes s)
           :in-theory (disable r5-one r5-preserved))
          ("Subgoal *1/2"
           :use ((:instance r5-one (row (car rows)) (outcome (car outcomes))
                            (tr (r5-project (cdr rows) (cdr outcomes) s))
                            (b (r5-last (cdr rows)))))
           :expand (r5-last rows))
          ("Subgoal *1/1" :use ((:instance r5-initial)) :in-theory (enable r5-last)))
  :rule-classes nil)

(defthm r5-slice-length
  (equal (len (oa-history s (r5-project rows outcomes s))) (len rows))
  :hints (("Goal" :induct (r5-project rows outcomes s)
           :in-theory (e/d (r5-extend oa-history oa-release) (oa-result oa-ticket)))))

(defthm r5-slice-count
  (equal (len (oa-charges s (r5-project rows outcomes s))) (len rows))
  :hints (("Goal" :induct (r5-project rows outcomes s)
           :in-theory (e/d (r5-extend oa-charges oa-success oa-reserve) (oa-ticket)))))

(local
 (defthm r5-head-row
   (implies (r5-all s tr p) (r5-row s tr p))
   :hints (("Goal" :expand (r5-all s tr p)))
   :rule-classes nil))

(defthm r5-slice-bound
  (let* ((tr (r5-project rows outcomes s)) (ledger (r5-last rows)))
    (implies (r5-slice rows outcomes s seed ordinal p)
             (and (r5-all s tr p)
                  (no-duplicatesp-equal (oa-history s tr))
                  (equal (len (oa-history s tr)) (len rows))
                  (equal (len (oa-charges s tr)) (po-c ledger))
                  (equal (oa-h tr) (po-h ledger))
                  (equal (oa-i tr) (po-i ledger))
                  (<= (len rows) (h-cap (po-h ledger) p)))))
  :hints (("Goal" :use (r5-slice-link
                         (:instance r5-head-row (tr (r5-project rows outcomes s)))
                         (:instance r5-g5o (tr (r5-project rows outcomes s)))
                         (:instance r5-counts (tr (r5-project rows outcomes s))))
           :in-theory (enable r5-linked r5-valid r5-row)))
  :rule-classes nil)
