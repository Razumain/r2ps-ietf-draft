;; GOALS 763. Limit the horizon before this fold. External stop positions and
;; authorization labels are zero-based original command positions. The lookup
;; is independent of whether the service is accepted. No probability result.
(in-package "ACL2")
(include-book "ac-buckets")
(defun ph-over (ops limit)
  (let ((past (cdr ops)))
    (and (eq (car ops) :unlock)
         (<= limit (ph-count :unlock (ph-gen past) (ph-int past) past)))))
(defun ph-stop (ops allowed stops)
  (let ((i (len (cdr ops))))
    (or (member-equal i stops)
        (eq (car ops) :install)
        (and (eq (car ops) :success) (not (member-equal i allowed))))))
;; Records (stopped . number-of-newest-commands-to-discard).
(defun ph-window (ops limit allowed stops)
  (if (atom ops) (cons nil 0)
    (let ((prev (ph-window (cdr ops) limit allowed stops)))
      (cond ((car prev) (cons (car prev) (1+ (cdr prev))))
            ((ph-over ops limit) (cons :excess 1))
            ((ph-stop ops allowed stops) (cons :inclusive 0))
            (t (cons nil 0))))))
(defun ph-take (ops limit allowed stops)
  (nthcdr (cdr (ph-window ops limit allowed stops)) ops))
(defthm ph-nat
 (natp (cdr (ph-window ops limit allowed stops))) :rule-classes :type-prescription)
(local
 (defthm ph-drop-one
  (implies (and (consp xs) (natp n))
           (equal (nthcdr (+ 1 n) xs) (nthcdr n (cdr xs))))
  :hints (("Goal" :expand (nthcdr (+ 1 n) xs)))))
(defthm ph-not-stopped
  (implies (not (car (ph-window ops limit allowed stops)))
           (equal (cdr (ph-window ops limit allowed stops)) 0)))
(defthm ph-window-rec
  (implies (consp ops)
           (equal (ph-take ops limit allowed stops)
                  (if (car (ph-window (cdr ops) limit allowed stops))
                      (ph-take (cdr ops) limit allowed stops)
                    (if (ph-over ops limit) (cdr ops) ops))))
  :hints (("Goal" :expand ((ph-window ops limit allowed stops))
           :in-theory (disable ph-stop ph-over))))
(local
 (defthm ph-current-cap
  (implies (and (natp limit) (consp ops) (not (ph-over ops limit))
                (<= (ph-count :unlock g a (cdr ops)) limit))
           (<= (ph-count :unlock g a ops) limit))
  :hints (("Goal" :expand (ph-occ :unlock g a ops) :in-theory (disable ph-gen ph-int)
           :do-not-induct t))
  :rule-classes nil))
(defthm ph-raw
 (implies (not (car (ph-window ops limit allowed stops)))
          (equal (ph-take ops limit allowed stops) ops))
 :hints (("Goal" :in-theory (disable ph-window-rec ph-window))))
(defthm ph-measured-lifts
  (implies (natp limit)
           (<= (ph-count :unlock g a (ph-take ops limit allowed stops)) limit))
  :hints (("Goal" :induct (len ops) :in-theory (disable ph-over ph-occ ph-count ph-take ph-window))
          ("Subgoal *1/1" :use ph-current-cap
           :cases ((car (ph-window (cdr ops) limit allowed stops)))
           :in-theory (disable ph-over ph-occ ph-count ph-window ph-take))
          ("Subgoal *1/2" :in-theory (enable ph-take ph-window ph-count ph-occ)))
  :rule-classes nil)
(defthm ph-drop-stream
  (equal (ph-stream slot initial (nthcdr n xs))
         (nthcdr n (ph-stream slot initial xs)))
  :hints (("Goal" :induct (nthcdr n xs) :in-theory (enable nthcdr))))
