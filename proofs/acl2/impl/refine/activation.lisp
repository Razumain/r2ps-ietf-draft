;; Locate the opening provider invocation. In particular a completed
;; factor cannot come from an invented pending continuation, even on a
;; trace containing scheduled expiry, refusals and later credential writes.
(in-package "ACL2")
(include-book "physical")

(local
 (defthm raux-drop
   (implies (not (member-equal pair table))
            (not (member-equal pair (h-drop k table))))
   :hints (("Goal" :induct (h-drop k table) :in-theory (enable h-drop)))))

(local
 (defthm raux-purge
   (implies (not (member-equal pair table))
            (not (member-equal pair (h-purge slot table))))
   :hints (("Goal" :induct (h-purge slot table) :in-theory (enable h-purge)))))

(local
 (defthm raux-map
   (implies (not (member-equal pair table)) (not (member-equal pair (h-map table))))
   :hints (("Goal" :in-theory (enable h-map)))))

(local
 (defthm raux-put
   (implies (and (not (equal pair (cons k v))) (not (member-equal pair table)))
            (not (member-equal pair (h-put k v table))))
   :hints (("Goal" :in-theory (enable h-put)))))

(local (in-theory (disable h-pending h-run-key h-current-id h-slot-id h-get h-map)))


(defun rx-first (k run row)
  (let ((plan (h-get :plan row)))
    (and (eq (h-get :op plan) :start)
         (equal k (h-run-key (h-get :req row)))
         (equal run (h-get :args plan)))))

(local
 (defthm rx-stage
   (implies (not (member-equal pair (h-get :runs st)))
            (not (member-equal pair (h-get :runs (h-stage st req now)))))
   :hints (("Goal" :in-theory (enable h-stage h-expire h-finish h-delete)))))

(local
 (defthm rx-write
   (implies (and (not (member-equal (cons k run) (h-get :runs st)))
                 (not (and (eq (h-get :op plan) :start)
                           (equal k (h-run-key req)) (equal run (h-get :args plan)))))
            (not (member-equal (cons k run) (h-get :runs (h-commit st req plan)))))
   :hints (("Goal" :in-theory (enable h-commit h-save h-finish h-swap h-evict h-delete)))))

(defthm rx-row
  (implies (and (r-real row)
                (not (member-equal (cons k run) (h-get :runs (h-get :pre row))))
                (not (rx-first k run row)))
           (not (member-equal (cons k run) (h-get :runs (h-get :post row)))))
  :hints (("Goal" :use (r-real-projections
                  (:instance rx-write (st (h-get :before row))
                     (req (h-get :req row)) (plan (h-get :plan row)))
                  (:instance rx-stage (pair (cons k run)) (st (h-get :pre row))
                     (req (h-get :req row)) (now (h-get :now row))))
           :in-theory (e/d (r-enter wp-at h-handle h-handle-as h-process)
                            (rx-write rx-stage))))
  :rule-classes nil)

(defun rx-start (k run xs)
  (if (atom xs) nil
    (if (and (eq (caar xs) :rx) (rx-first k run (cadar xs)))
        (cadar xs)
      (rx-start k run (cdr xs)))))

(defthm rx-history
  (let ((source (rx-start k run xs)))
    (implies (and (r-concrete initial xs)
                  (member-equal (cons k run) (h-get :runs (r-last-state initial xs))))
             (and (member-equal (list :rx source) xs)
                  (r-real source) (rx-first k run source))))
  :hints (("Goal" :induct (rx-start k run xs) :in-theory (disable rx-first))
          ("Subgoal *1/3" :use ((:instance rx-row (row (cadar xs))))))
  :rule-classes nil)

(defun rx-run (row)
  (h-pending (h-get :before row) (h-get :req row)))

(defun rx-begin (row xs)
  (rx-start (h-run-key (h-get :req row)) (rx-run row) xs))

(local
 (defthm rx-has-run
   (implies (rh-completed row) (consp (rx-run row)))
   :hints (("Goal" :in-theory (e/d (rh-completed rh-factor h-current)
                                      (h-login h-final h-opaque h-active-slot h-ledger))))))

(defthm rx-opening
  (let* ((run (rx-run row)) (first (rx-begin row xs)))
    (implies (and (r-concrete initial (cons (list :rx row) xs)) (rh-completed row))
             (and (member-equal (list :rx first) xs)
                  (r-real first) (rx-first (h-run-key (h-get :req row)) run first))))
  :hints (("Goal" :use (r-real-projections rx-has-run
                  (:instance rh-lookup (field :runs)
                     (k (h-run-key (h-get :req row))) (st (h-get :before row)))
                  (:instance rx-stage (pair (cons (h-run-key (h-get :req row)) (rx-run row)))
                     (st (h-get :pre row)) (req (h-get :req row)) (now (h-get :now row)))
                  (:instance rx-history (k (h-run-key (h-get :req row))) (run (rx-run row))))
           :in-theory (e/d (h-pending) (r-last-state rx-has-run rx-stage rx-first rx-start))))
  :rule-classes nil)
