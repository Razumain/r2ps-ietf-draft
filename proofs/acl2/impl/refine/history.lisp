;; Concrete provenance without assuming a symbolic schedule. Reason
;; about membership rather than first lookup so that deletion and purge
;; cannot make a row appear without a source.
(in-package "ACL2")
(include-book "direct")

(local
 (defthm rh-drop
   (implies (not (member-equal pair table))
            (not (member-equal pair (h-drop k table))))
   :hints (("Goal" :induct (h-drop k table) :in-theory (enable h-drop)))))

(local
 (defthm rh-purge
   (implies (not (member-equal pair table))
            (not (member-equal pair (h-purge slot table))))
   :hints (("Goal" :induct (h-purge slot table) :in-theory (enable h-purge)))))

(local
 (defthm rh-map
   (implies (not (member-equal pair table)) (not (member-equal pair (h-map table))))
   :hints (("Goal" :in-theory (enable h-map)))))

(local
 (defthm rh-put
   (implies (and (not (equal pair (cons k v))) (not (member-equal pair table)))
            (not (member-equal pair (h-put k v table))))
   :hints (("Goal" :in-theory (enable h-put)))))

(local
 (defthm rh-assoc
   (implies (and (alistp table) (assoc-equal k table))
            (member-equal (cons k (cdr (assoc-equal k table))) table))
   :hints (("Goal" :induct (assoc-equal k table)))))

(defthm rh-lookup
  (implies (h-row field k st)
           (member-equal (cons k (h-row field k st)) (h-get field st)))
  :hints (("Goal" :in-theory (enable h-get h-row h-map)))
  :rule-classes nil)

(local (in-theory (disable h-pending h-run-key h-current-id h-slot-id h-get h-map)))

(local
 (defthm rh-phase
   (implies (equal (h-get :phase s) :first)
            (not (equal s (h-put :phase :final old))))
   :hints (("Goal" :use ((:instance h-get-put (name :phase) (k :phase)
                                      (val :final) (x old)))
            :in-theory (disable h-get-put)))))

(local
 (defthm rh-save
   (implies (and (not (member-equal (cons sid session) (h-get :sessions st)))
                 (equal (h-get :phase session) :first))
            (not (member-equal (cons sid session) (h-get :sessions (h-save st req run)))))
   :hints (("Goal" :in-theory (enable h-save)))))

(local
 (defthm rh-finish
   (implies (and (not (member-equal (cons sid session) (h-get :sessions st)))
                 (not (and (h-get :session args)
                           (equal sid (h-get :sid (h-pending st req)))
                           (equal session (h-get :session args)))))
            (not (member-equal (cons sid session) (h-get :sessions (h-finish st req args)))))
   :hints (("Goal" :in-theory (enable h-finish h-delete)))))

(defund rh-created (sid session st req plan)
  (and (eq (h-get :op plan) :finish)
       (h-get :session (h-get :args plan))
       (equal session (h-get :session (h-get :args plan)))
       (equal sid (h-get :sid (h-pending st req)))))

(defthm rh-write
  (implies (and (equal (h-get :phase session) :first)
                (not (member-equal (cons sid session) (h-get :sessions st)))
                (not (rh-created sid session st req plan)))
           (not (member-equal (cons sid session)
                              (h-get :sessions (h-commit st req plan)))))
  :hints (("Goal" :in-theory (enable rh-created h-commit h-swap h-evict h-delete))))

(local
 (defthm rh-expire-no-session
   (not (h-get :session (list (cons :ledger l) (cons :terminal term))))
   :hints (("Goal" :in-theory (enable h-get h-map)))))

(defthm rh-stage
  (implies (not (member-equal (cons sid session) (h-get :sessions st)))
           (not (member-equal (cons sid session) (h-get :sessions (h-stage st req now)))))
  :hints (("Goal" :in-theory (enable h-stage h-expire))))

(defun rh-admitted (sid session row)
  (rh-created sid session (h-get :before row) (h-get :req row) (h-get :plan row)))

(defthm rh-row
  (implies (and (r-real row) (equal (h-get :phase session) :first)
                (not (member-equal (cons sid session) (h-get :sessions (h-get :pre row))))
                (not (rh-admitted sid session row)))
           (not (member-equal (cons sid session) (h-get :sessions (h-get :post row)))))
  :hints (("Goal" :use (r-real-projections
                  (:instance rh-write (st (h-get :before row))
                     (req (h-get :req row)) (plan (h-get :plan row)))
                  (:instance rh-stage (st (h-get :pre row)) (req (h-get :req row))
                     (now (h-get :now row))))
           :in-theory (e/d (r-enter wp-at h-handle h-handle-as h-process)
                            (rh-write rh-stage))))
  :rule-classes nil)

(defun rh-source (sid session xs)
  (if (atom xs) nil
    (if (and (eq (caar xs) :rx) (rh-admitted sid session (cadar xs)))
        (cadar xs)
      (rh-source sid session (cdr xs)))))

(defthm rh-history
  (let ((source (rh-source sid session xs)))
    (implies (and (r-concrete initial xs)
                  (equal (h-get :phase session) :first)
                  (member-equal (cons sid session)
                                (h-get :sessions (r-last-state initial xs))))
             (and (member-equal (list :rx source) xs)
                  (r-real source) (rh-admitted sid session source))))
  :hints (("Goal" :induct (rh-source sid session xs)
           :in-theory (disable rh-admitted))
          ("Subgoal *1/3" :use ((:instance rh-row (row (cadar xs)))) ))
  :rule-classes nil)
