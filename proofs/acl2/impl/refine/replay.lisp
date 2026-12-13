;; Direct injectivity at the real replay window. No symbolic time scaling
;; or sender honesty assumption is needed to rule out duplicate receipts.
(in-package "ACL2")
(include-book "factor")

(defun rr-key (row)
  (h-replay-key (h-get :pre row) (h-get :req row)))
(defun rr-end (row)
  (+ (ifix (h-get :iat (h-get :req row)))
     (nfix (h-get :window (h-get :pre row)))))
(defun rr-enter (row)
  (r-enter (h-get :pre row) (h-get :req row) (h-get :now row)))

(local
 (defthm rr-prune-assoc
   (implies (and (natp end) (<= (nfix now) end) (alistp table)
                 (equal (cdr (assoc-equal k table)) end))
            (equal (cdr (assoc-equal k (h-prune now table))) end))
   :hints (("Goal" :induct (h-prune now table) :in-theory (enable h-prune)))))

(local
 (defthm rr-prune
   (implies (and (natp end) (<= (nfix now) end) (equal (h-get k table) end))
            (equal (h-get k (h-prune now table)) end))
   :hints (("Goal" :in-theory (enable h-get h-map)))))

(local
 (defthm rr-retain
   (implies (and (r-enter st req now) (natp end) (<= (nfix now) end)
                 (equal (h-get k (h-get :replay st)) end))
            (equal (h-get k (h-get :replay (h-insert st req now))) end))
   :hints (("Goal" :in-theory (enable r-enter h-replay-error h-row h-insert)))))

(defthm rr-transition
  (implies (r-real row)
           (equal (h-get :replay (h-get :post row))
                  (let ((st (h-get :pre row)) (req (h-get :req row)))
                    (if (rr-enter row)
                        (h-get :replay (h-insert st req (h-get :now row)))
                      (h-get :replay st)))))
  :hints (("Goal" :use (r-real-projections
                  (:instance h-post-replay-visibility
                    (st (h-get :pre row)) (wire (h-get :wire row))
                    (now (h-get :now row)) (obs (h-get :obs row)) (expected nil)))
           :in-theory (enable h-handle h-handle-as h-process wp-at r-enter)))
  :rule-classes nil)

(defthm rr-preserved
  (implies (and (r-real row) (natp end) (<= (nfix (h-get :now row)) end)
                (equal (h-get k (h-get :replay (h-get :pre row))) end))
           (equal (h-get k (h-get :replay (h-get :post row))) end))
  :hints (("Goal" :use (rr-transition
                  (:instance rr-retain (st (h-get :pre row)) (req (h-get :req row))
                    (now (h-get :now row))))
           :in-theory (disable rr-retain)))
  :rule-classes nil)

(defthm rr-written
  (implies (and (r-real row) (rr-enter row))
           (equal (h-get (rr-key row) (h-get :replay (h-get :post row))) (rr-end row)))
  :hints (("Goal" :use rr-transition :in-theory (enable h-insert)))
  :rule-classes nil)

(defun rr-clocks (bound xs)
  (if (atom xs) t
    (and (or (not (eq (caar xs) :rx)) (<= (nfix (h-get :now (cadar xs))) bound))
         (rr-clocks bound (cdr xs)))))

(defun rr-prior (k end xs)
  (if (atom xs) nil
    (or (and (eq (caar xs) :rx)
             (rr-enter (cadar xs)) (equal (rr-key (cadar xs)) k)
             (equal (rr-end (cadar xs)) end))
        (rr-prior k end (cdr xs)))))

(local (in-theory (disable rr-key rr-end rr-enter)))
(defthm rr-retained-prefix
  (implies (and (r-concrete initial xs) (rr-clocks bound xs) (natp end) (<= bound end)
                (rr-prior k end xs))
           (equal (h-get k (h-get :replay (r-last-state initial xs))) end))
  :hints (("Goal" :induct (rr-prior k end xs))
          ("Subgoal *1/3" :use ((:instance rr-preserved (row (cadar xs)))))
          ("Subgoal *1/2" :use ((:instance rr-written (row (cadar xs))))))
  :rule-classes nil)

(defthm rr-window
  (implies (rr-enter row)
           (and (natp (rr-end row)) (natp (h-get :now row))
                (<= (h-get :now row) (rr-end row))
                (not (equal (h-get (rr-key row) (h-get :replay (h-get :pre row)))
                            (rr-end row)))))
  :hints (("Goal" :in-theory (enable rr-key rr-end rr-enter r-enter h-replay-error h-row)))
  :rule-classes nil)

(defthm rr-byte-injective
  (implies (and (r-concrete initial (cons (list :rx row) xs))
                (rr-clocks (h-get :now row) xs) (rr-enter row))
           (not (rr-prior (rr-key row) (rr-end row) xs)))
  :hints (("Goal" :use (rr-window
                  (:instance rr-retained-prefix (bound (h-get :now row))
                    (k (rr-key row)) (end (rr-end row))))
           :in-theory (disable rr-clocks rr-prior r-last-state)))
  :rule-classes nil)
