; GOALS 783-795. Read actual role outputs at release occurrences.
; Count labels stay in the full observation. No filtering by target.
(in-package "ACL2")
(include-book "publication")
(defun pr-trace (xs)
  (if (atom xs) nil
    (append (pr-trace (cdr xs))
            (if (eq (caar xs) :role) (list (cdar xs)) nil))))
(defun pr-out (tr d a prior dedicated)
  (if (atom tr) (cp-initial d prior)
    (append (cdr (pp-terms (cons :role (car tr)) nil nil d a dedicated))
            (pr-out (cdr tr) d a prior dedicated))))
(local (in-theory (disable cp-initial sc6b-observe sc6-observe pp-db pp-st
                           p4g-lane p4g-view pp-project sc6-domain sc6-permitted
                           sc6-secret sc6-apart ds-derives cp-effective sc6b-channel)))
(defthm pr-exact
  (equal (pr-out tr d a prior dedicated)
         (if dedicated (sc6b-frame d a prior tr) (sc6-frame d a prior tr)))
  :hints (("Goal" :induct (len tr) :in-theory (enable sc6b-frame sc6-frame)))
  :rule-classes nil)
(local
 (defthm pr-append
   (iff (member-equal x (pr-out (append tr more) d a prior dedicated))
        (or (member-equal x (pr-out tr d a prior dedicated))
            (member-equal x (pr-out more d a prior dedicated))))
   :hints (("Goal" :induct (len tr) :in-theory (disable pp-terms)))))
(local
 (defthm pr-in
   (iff (member-equal x (true-list-fix terms)) (member-equal x terms))
   :hints (("Goal" :induct (len terms) :in-theory (enable true-list-fix)))))
(local
 (defthm pr-role
   (implies (eq (car c) :role)
            (equal (pp-terms c st db d a dedicated)
                   (pp-terms (cons :role (cdr c)) nil nil d a dedicated)))
   :hints (("Goal" :in-theory (disable sp-pub)))
   :rule-classes nil))
(local
 (defthm pr-outputs
   (implies (member-equal x (pr-out (pr-trace xs) d a prior dedicated))
            (or (member-equal x (cp-initial d prior))
                (member-equal x (pp-log xs st db d a dedicated))))
   :hints (("Goal" :induct (pp-log xs st db d a dedicated)
            :in-theory (disable pp-terms sp-subset-extend sp-subset-first sp-subset-self))
           ("Subgoal *1/2" :use ((:instance pr-role (c (car xs))))))))
(local
 (defthm pr-prior
   (implies (member-equal x (cp-initial d prior))
            (member-equal x (cp-frame d prior tr)))
   :hints (("Goal" :induct (len tr) :in-theory (enable cp-frame)))))
(local
 (defthm pr-initial
   (implies (member-equal x (cp-initial d prior))
            (member-equal x (p4g-view d prior ys)))
   :hints (("Goal" :use (:instance p4g-exact (s d) (xs ys))
            :in-theory (enable p4g-frame g3-frame g3-observer g3-extra cp-frame)))))
(defthm pr-observed
  (implies (member-equal x (pr-out (pr-trace xs) d a prior dedicated))
           (member-equal x (p4g-view d prior (pp-project xs st db d a dedicated))))
  :hints (("Goal" :use (pr-outputs pp-observed)
           :in-theory (disable pr-outputs pr-out pr-trace pp-log)))
  :rule-classes nil)

; G6a uses role-frame deduction. G3 uses the complete joint frame.
(defthm pr-dedicated
  (let* ((tr (pr-trace xs)) (f (pr-out tr d a prior t)))
    (implies (and (sc6-domain d a i tr auth de-keys ag-keys outsiders)
                  (sc6-apart de-keys ag-keys) (sc6-secret z))
             (and (sc6-authorized-results d a prior tr r p f (sc6b-channel a p) auth outsiders)
                  (not (ds-derives z f)))))
  :hints (("Goal" :use ((:instance pr-exact (tr (pr-trace xs)) (dedicated t))
                         (:instance sc6-dedicated-b (tr (pr-trace xs))))
           :in-theory (disable pr-out pr-trace sc6b-frame)))
  :rule-classes nil)
(defthm pr-shared
  (let* ((tr (pr-trace xs)) (f (pr-out tr d d prior nil)))
    (implies (and (sc6-domain d d i tr auth keys keys outsiders) (sc6-secret z))
             (and (sc6-authorized-results d d prior tr r p f (cp-channel d p) auth outsiders)
                  (not (ds-derives z f)))))
  :hints (("Goal" :use ((:instance pr-exact (tr (pr-trace xs)) (dedicated nil) (a d))
                         (:instance sc6-shared-a (tr (pr-trace xs))))
           :in-theory (disable pr-out pr-trace sc6-frame cp-channel)))
  :rule-classes nil)
