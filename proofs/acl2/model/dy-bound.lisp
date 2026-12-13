; W4.7. The search bound is internal, computed from syntax. Parts
; include unreadable operands. They are never used as observations.
(in-package "ACL2")
(include-book "dy-analysis")
(defun dy-pool (xs)
  (if (atom xs) nil (append (dy-parts (car xs)) (dy-pool (cdr xs)))))
(defthm dy-in-append
  (iff (member-equal x (append a b))
       (or (member-equal x a) (member-equal x b))))
(defthm dy-in-parts (member-equal x (dy-parts x))
  :hints (("Goal" :expand (dy-parts x))))
(defthm dy-in-pool
  (implies (member-equal x xs) (member-equal x (dy-pool xs))))
(defthm dy-operands
  (implies (and (member-equal x (dy-parts y)) (ds-op x))
           (and (member-equal (cadr x) (dy-parts y))
                (member-equal (caddr x) (dy-parts y))))
  :hints (("Goal" :induct (dy-parts y) :in-theory (disable ds-op)))
  :rule-classes nil)
(defthm dy-pool-operands
  (implies (and (member-equal x (dy-pool raw)) (ds-op x))
           (and (member-equal (cadr x) (dy-pool raw))
                (member-equal (caddr x) (dy-pool raw))))
  :hints (("Goal" :induct (dy-pool raw) :in-theory (disable ds-op))
          ("Subgoal *1/2" :use ((:instance dy-operands (y (car raw))))))
  :rule-classes nil)
(defthm dy-fire-bounded
  (implies (and (member-equal x (dy-pool raw)) (dy-fire x f))
           (member-equal (dy-result (dy-fire x f)) (dy-pool raw)))
  :hints (("Goal" :use dy-pool-operands
           :in-theory (e/d (ds-op dy-result dy-fire) (dy-synth ds-key dy-pool))))
  :rule-classes nil)
(defthm dy-subset-elem
  (implies (and (subsetp-equal a b) (member-equal x a))
           (member-equal x b)))
(defthm dy-pool-start
  (implies (subsetp-equal xs raw) (subsetp-equal xs (dy-pool raw)))
  :hints (("Goal" :induct (len xs))))
(defthm dy-subset-pool (subsetp-equal raw (dy-pool raw))
  :hints (("Goal" :use ((:instance dy-pool-start (xs raw))))))
(in-theory (disable dy-fire dy-pick dy-result dy-pool dy-synth))
(defthm dy-pick-bounded
  (implies (and (subsetp-equal f (dy-pool raw)) (dy-pick f f))
           (let ((new (dy-result (dy-pick f f))))
             (and (member-equal new (dy-pool raw)) (not (member-equal new f)))))
  :hints (("Goal" :use ((:instance dy-picked (xs f))
                        (:instance dy-subset-elem (a f) (b (dy-pool raw))
                         (x (cadr (dy-pick f f))))
                        (:instance dy-fire-bounded (x (cadr (dy-pick f f))))
                        (:instance dy-fresh (x (cadr (dy-pick f f)))))
           :in-theory (disable dy-picked dy-fresh dy-subset-elem)))
  :rule-classes nil)
(defun dy-remaining (pool f)
  (if (atom pool) 0
    (+ (if (member-equal (car pool) f) 0 1) (dy-remaining (cdr pool) f))))
(defthm dy-remaining-weak
  (<= (dy-remaining pool (cons x f)) (dy-remaining pool f))
  :hints (("Goal" :induct (dy-remaining pool f)))
  :rule-classes :linear)
(defthm dy-remaining-strict
  (implies (and (member-equal x pool) (not (member-equal x f)))
           (< (dy-remaining pool (cons x f)) (dy-remaining pool f)))
  :hints (("Goal" :induct (dy-remaining pool f)))
  :rule-classes :linear)
(defun dy-close (f raw)
  (declare (xargs :measure (dy-remaining (dy-pool raw) f)
                  :hints (("Goal" :use (dy-pick-bounded
                            (:instance dy-remaining-strict (pool (dy-pool raw))
                             (x (dy-result (dy-pick f f)))))
                           :in-theory (disable dy-remaining-strict)))))
  (let ((a (dy-pick f f)))
    (if (and a (subsetp-equal f (dy-pool raw)))
        (dy-close (cons (dy-result a) f) raw)
      f)))
(defthm dy-close-ready
  (implies (subsetp-equal f (dy-pool raw))
           (not (dy-pick (dy-close f raw) (dy-close f raw))))
  :hints (("Goal" :induct (dy-close f raw))
          (and stable-under-simplificationp '(:use dy-pick-bounded))))
(defthm dy-close-sound
  (implies (dy-backed f raw) (dy-backed (dy-close f raw) raw))
  :hints (("Goal" :induct (dy-close f raw) :in-theory (disable dy-backed))))
(defthm dy-close-retains
  (implies (member-equal x f) (member-equal x (dy-close f raw)))
  :hints (("Goal" :induct (dy-close f raw))))
