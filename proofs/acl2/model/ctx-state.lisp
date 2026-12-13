; W4.3 provisional G8b. Each atomic commit appends a local write set.
; Newest first. Project *all* cells, including tombstones and history.
(in-package "ACL2")
(defun cx-project (c db)
  (if (atom db) nil
    (if (equal (caar db) c)
        (cons (cdar db) (cx-project c (cdr db)))
      (cx-project c (cdr db)))))
(defun cx-commit (c writes db)
  (if (atom writes) db
    (cons (cons c (car writes)) (cx-commit c (cdr writes) db))))
(defund cx-read (c cell db)
  (cdr (assoc-equal cell (cx-project c db))))
(defthm cx-commit-view
  (equal (cx-project d (cx-commit c writes db))
         (if (equal c d) (append writes (cx-project d db))
           (cx-project d db))))
(defthm cx-g8b
  (implies (not (equal c d))
           (and (equal (cx-project d (cx-commit c writes db)) (cx-project d db))
                (equal (cx-read d cell (cx-commit c writes db)) (cx-read d cell db))))
  :hints (("Goal" :in-theory (enable cx-read)))
  :rule-classes nil)
; A batch is chronological. Remove every unrelated context's commits
; while preserving the original order of the retained writes.
(defun cx-apply (batch db)
  (if (atom batch) db
    (cx-apply (cdr batch) (cx-commit (caar batch) (cdar batch) db))))
(defun cx-keep (d batch)
  (if (atom batch) nil
    (if (equal (caar batch) d)
        (cons (car batch) (cx-keep d (cdr batch)))
      (cx-keep d (cdr batch)))))
(defun cx-fold (d batch view)
  (if (atom batch) view
    (cx-fold d (cdr batch)
             (if (equal (caar batch) d) (append (cdar batch) view) view))))
(defthm cx-project-apply
  (equal (cx-project d (cx-apply batch db))
         (cx-fold d batch (cx-project d db)))
  :hints (("Goal" :induct (cx-apply batch db)
           :expand ((cx-fold d batch (cx-project d db))))))
(defthm cx-fold-keep
  (equal (cx-fold d (cx-keep d batch) view)
         (cx-fold d batch view))
  :hints (("Goal" :induct (cx-fold d batch view))))
(defthm cx-interleave
  (equal (cx-project d (cx-apply batch db))
         (cx-project d (cx-apply (cx-keep d batch) db)))
  :rule-classes nil)
