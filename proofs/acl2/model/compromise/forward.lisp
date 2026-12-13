; G3f. Extend the *whole* V1 observation frame with later disclosures.
; Establish analysis completeness again for the enlarged frame.
(in-package "ACL2")
(include-book "schedule")

(defun cp-extended (tr b fs post)
  (append (cp-late b fs post) (sp-frame tr)))

(in-theory (disable sp-lost sp-key sp-cak sp-data sp-views sp-view
                    sp-shapes sp-trace-p sp-chain sp-owner sp-before
                    cp-tail-ok cp-order cp-late cp-binding ds-derives))

(defthm cp-no-wrapping-key-in-tail
  (not (member-equal (sp-cek sid) (cp-late b fs post)))
  :hints (("Goal" :induct (cp-late b fs post)
           :in-theory (e/d (cp-late sp-key)
                           (cp-both-erased cp-disclosure)))))
(in-theory (disable sp-cek))
(defthm cp-analysis-one
  (implies (and fs (cp-tail-ok b post) (sp-shapes tr) (member-equal e tr))
           (ds-all-ready (sp-view e tr) (cp-extended tr b fs post)))
  :hints (("Goal" :use ((:instance sp-ready-one
                         (f (cp-extended tr b fs post)))
                         (:instance sp-shared-view (xs tr)))
           :in-theory (disable ds-all-ready)))
  :rule-classes nil)

(defthm cp-v1-analysis
  (implies (and fs (cp-tail-ok b post) (sp-shapes tr) (subsetp-equal xs tr))
           (ds-all-ready (sp-views xs tr) (cp-extended tr b fs post)))
  :hints (("Goal" :induct (sp-views xs tr)
           :in-theory (e/d (sp-views) (cp-extended)))
          ("Subgoal *1/2" :use ((:instance cp-analysis-one (e (car xs)))))))

(defthm cp-extended-ready
  (implies (and fs (cp-tail-ok b post) (sp-shapes tr))
           (ds-all-ready (cp-extended tr b fs post) (cp-extended tr b fs post)))
  :hints (("Goal" :use ((:instance cp-v1-analysis (xs tr)))
           :in-theory (disable cp-v1-analysis))))

(defthm cp-extended-decision
  (implies (and fs (cp-tail-ok b post) (sp-shapes tr))
           (iff (ds-check x (cp-extended tr b fs post))
                (ds-derives x (cp-extended tr b fs post))))
  :hints (("Goal" :use ((:instance ds-iff (frame (cp-extended tr b fs post))))
           :in-theory (disable cp-extended ds-check ds-all-ready)))
  :rule-classes nil)

(defthm cp-v1-continuation
  (implies (and fs (cp-tail-ok b post) (sp-shapes tr)
                (not (sp-lost sid tr)))
           (not (ds-derives (sp-key sid) (cp-extended tr b fs post))))
  :hints (("Goal" :use ((:instance cp-extended-decision (x (sp-key sid)))
                         (:instance sp-key-source (xs tr))
                         cp-no-session-in-late)
           :in-theory (e/d (sp-key) (sp-key-source cp-no-session-in-late))))
  :rule-classes nil)

(defthm cp-matched-intact
  (implies (cp-matched b tr)
           (and (sp-shapes tr) (not (sp-lost (car b) tr))))
  :hints (("Goal" :in-theory (enable sp-chain sp-lost)))
  :rule-classes nil)

; fs = the chosen C5 provider guarantees the declared post-erasure
; disclosure profile. The observer retains all prior observations.
(defthm cp-g3f
  (implies (and (cp-matched b tr) fs (cp-tail-ok b post))
           (not (ds-derives (sp-key (car b)) (cp-extended tr b fs post))))
  :hints (("Goal" :use (cp-matched-intact
                         (:instance cp-v1-continuation (sid (car b))))
           :in-theory (disable cp-matched cp-extended)))
  :rule-classes nil)

(defthm cp-any-prefix
  (implies (cp-tail-ok b post) (cp-tail-ok b (nthcdr n post)))
  :hints (("Goal" :induct (nthcdr n post)
           :in-theory (e/d (cp-tail-ok) (cp-step cp-disclosure)))))

(defthm cp-g3f-prefix
  (implies (and (cp-matched b tr) fs (cp-tail-ok b post))
           (not (ds-derives (sp-key (car b))
                            (cp-extended tr b fs (nthcdr n post)))))
  :hints (("Goal" :use ((:instance cp-g3f (post (nthcdr n post))))
           :in-theory (disable cp-matched cp-extended)))
  :rule-classes nil)

; A derived message key is a distinct KDF term. Its purpose labels the
; direction and profile. It is never the OPAQUE export key.
(defun cp-message-key (sid dir)
  (list :kdf (sp-key sid) (sp-pub (list :cek :r2ps-2fa dir))))

(defthm cp-no-message-in-history
  (not (member-equal (cp-message-key sid dir) (sp-views xs tr)))
  :hints (("Goal" :induct (sp-views xs tr)
           :in-theory (enable sp-views sp-view sp-data sp-key))))

(defthm cp-no-message-in-tail
  (not (member-equal (cp-message-key sid dir) (cp-late b fs post)))
  :hints (("Goal" :induct (cp-late b fs post)
           :in-theory (e/d (cp-late sp-key)
                           (cp-both-erased cp-disclosure)))))

(defthm cp-g3f-derived
  (implies (and (cp-matched b tr) fs (cp-tail-ok b post))
           (not (ds-derives (cp-message-key (car b) dir)
                            (cp-extended tr b fs post))))
  :hints (("Goal" :use (cp-g3f cp-matched-intact
                         (:instance cp-extended-decision (x (sp-key (car b))))
                         (:instance cp-extended-decision
                                    (x (cp-message-key (car b) dir)))
                         (:instance cp-no-message-in-history
                                    (sid (car b)) (xs tr))
                         (:instance cp-no-message-in-tail (sid (car b))))
           :in-theory (disable cp-matched cp-no-message-in-history
                               cp-no-message-in-tail)))
  :rule-classes nil)

(defthm cp-no-data-in-tail
  (implies (not (eq (car d) :public))
           (not (member-equal (sp-data sid d) (cp-late b fs post))))
  :hints (("Goal" :induct (cp-late b fs post)
           :in-theory (e/d (cp-late sp-key sp-data)
                           (cp-both-erased cp-disclosure)))))

(defthm cp-g3f-v1-private-data
  (implies (and (cp-matched b tr) fs (cp-tail-ok b post)
                (not (eq (car d) :public)))
           (not (ds-derives (sp-data (car b) d) (cp-extended tr b fs post))))
  :hints (("Goal" :use (cp-matched-intact
                         (:instance cp-extended-decision (x (sp-data (car b) d)))
                         (:instance sp-data-source (sid (car b)) (xs tr))
                         (:instance cp-no-data-in-tail (sid (car b))))
           :in-theory (e/d (sp-data) (cp-matched sp-data-source cp-no-data-in-tail))))
  :rule-classes nil)
