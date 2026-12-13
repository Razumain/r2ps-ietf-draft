; No loss of prior knowledge, including at a change in disclosure
; status. Earlier ciphertexts can acquire additional readable terms.
(in-package "ACL2")
(include-book "projection-prefix")

(local (in-theory (disable sp-step-p fi-step sp-record sp-prior-match
                           sp-before sp-owner sp-create-ok sp-lost
                           sp-view sp-key sp-box sp-data sp-sig sp-first
                           sp-sig1 sp-cak sp-response sp-rsig mi-fi-view
                           cp-view cp-initial)))
(local
 (defthm p4g-no-owner
   (implies (not (sp-record sid tr))
            (and (not (sp-before sid tr)) (not (sp-owner sid tr))))
   :hints (("Goal" :induct (len tr)
            :in-theory (enable sp-record sp-owner sp-before)))))
(local
 (defthm p4g-lost-retained
   (implies (and (or (fi-step e tr) (sp-step-p e tr)) (sp-lost sid tr))
            (sp-lost sid (cons e tr)))
   :hints (("Goal" :use (fi-establish-fresh sp-create-evidence)
            :in-theory (enable sp-lost sp-create-ok sp-owner sp-before)))))
(local
 (defthm p4g-view-retained
   (implies (and (or (fi-step e tr) (sp-step-p e tr))
                 (member-equal x (sp-view item tr)))
            (member-equal x (sp-view item (cons e tr))))
   :hints (("Goal" :in-theory (enable sp-view)))))
(local
 (defthm p4g-raw-retained
   (implies (and (or (fi-step e tr) (sp-step-p e tr))
                 (member-equal x (p4g-raw s prior xs tr)))
            (member-equal x (p4g-raw s prior xs (cons e tr))))
   :hints (("Goal" :induct (len xs) :in-theory (enable sp-views)))))
(local
 (defthm p4g-monotone
   (implies (and (p4g-checked fix cfg xs)
                 (member-equal x (p4g-view s prior (cdr xs))))
            (member-equal x (p4g-view s prior xs)))
   :hints (("Goal" :cases ((consp xs))
            :expand ((p4g-raw s prior nil nil) (p4g-lane :service xs)
                     (:free (z) (p4g-raw s prior xs z)))
            :in-theory (e/d (sp-trace-p fi-valid)
                            (p4g-raw p4g-row p4g-schedule ra-valid))))))
(defthm p4g-retained
  (implies (and (p4g-checked fix cfg xs)
                (member-equal x (p4g-view s prior (nthcdr i xs))))
           (member-equal x (p4g-view s prior xs)))
  :hints (("Goal" :induct (nthcdr i xs)
           :in-theory (disable p4g-view p4g-checked))
          (and stable-under-simplificationp
               '(:use p4g-monotone :in-theory
                 (disable p4g-monotone p4g-view p4g-checked))))
  :rule-classes nil)
(local (in-theory (disable p4g-reindex)))
(defthm p4g-old-tree
  (implies (and (p4g-checked fix cfg xs)
                (dy-proof x pf (p4g-view s prior (nthcdr i xs))))
           (dy-proof x pf (p4g-view s prior xs)))
  :hints (("Goal" :induct (dy-proof x pf (p4g-view s prior xs))
           :in-theory (e/d (dy-proof) (p4g-view p4g-checked)))
          (and stable-under-simplificationp '(:use p4g-retained
                :in-theory (disable p4g-view p4g-checked))))
  :rule-classes nil)
(defthm p4g-knowledge-retained
  (implies (and (p4g-checked fix cfg xs)
                (derivable-p x (p4g-view s prior (nthcdr i xs))))
           (derivable-p x (p4g-view s prior xs)))
  :hints (("Goal"
           :use ((:instance dy-sound (frame (p4g-view s prior (nthcdr i xs))))
                 (:instance dy-derives (frame (p4g-view s prior (nthcdr i xs))))
                 (:instance p4g-old-tree
                            (pf (dy-derives-witness x (p4g-view s prior (nthcdr i xs)))))
                 (:instance dy-complete (frame (p4g-view s prior xs))
                            (pf (dy-derives-witness x (p4g-view s prior (nthcdr i xs))))))
           :in-theory (disable p4g-view p4g-checked dy-proof dy-derives derivable-p)))
  :rule-classes nil)
