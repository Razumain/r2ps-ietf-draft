; The late-disclosure frame is independent of the G6 snapshot schedule.
(in-package "ACL2")
(include-book "dy-spike")
(include-book "compromise/forward")
(defthm mi-late-old
  (dy-old-frame (cp-late b fs post))
  :hints (("Goal" :induct (cp-late b fs post)
           :in-theory (e/d (cp-late cp-late-view cp-ake cp-remaining
                            cp-snapshot sp-key ds-op)
                           (cp-both-erased cp-disclosure)))))
(in-theory (disable cp-matched cp-tail-ok cp-late sp-views sp-shapes sp-lost
                    derivable-p ds-check ds-derives ds-all-ready))
(defthm mi-late-exact
  (implies (and (cp-matched b tr) fs (cp-tail-ok b post) (dy-old x))
           (iff (derivable-p x (cp-extended tr b fs post))
                (ds-derives x (cp-extended tr b fs post))))
  :hints (("Goal" :use (cp-matched-intact cp-extended-ready cp-extended-decision
                         (:instance dy-legacy-exact (f (cp-extended tr b fs post))))
           :in-theory (enable sp-frame)))
  :rule-classes nil)
(defthm mi-late-preserves
  (implies (and (cp-matched b tr) fs (cp-tail-ok b post))
           (let ((f (cp-extended tr b fs post)) (sid (car b)))
             (and (not (derivable-p (sp-key sid) f))
                  (not (derivable-p (cp-message-key sid dir) f))
                  (implies (not (eq (car d) :public))
                           (not (derivable-p (sp-data sid d) f))))))
  :hints (("Goal" :use (cp-g3f cp-g3f-derived cp-g3f-v1-private-data
                         (:instance mi-late-exact (x (sp-key (car b))))
                         (:instance mi-late-exact (x (cp-message-key (car b) dir)))
                         (:instance mi-late-exact (x (sp-data (car b) d))))
           :in-theory (e/d (sp-key ds-op) (cp-extended))))
  :rule-classes nil)
