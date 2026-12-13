; Embed the W3.2 terms without adding observations. Transfer its
; ready-frame theorem and secrecy result on the original vocabulary.
(in-package "ACL2")
(include-book "../spike/observations")
(include-book "dy-rules")
(defthm dy-sp-box
  (equal (sp-box c sid d n iv)
         (dy-seal (sp-cek sid) iv (sp-h2 sid)
                  (dy-sign (sp-cap c) (sp-input c sid d n)))))
(defthm dy-sp-first
  (equal (sp-first c epk n)
         (dy-wrap (sp-pub :kid-s) (sp-h1 c epk) (sp-sig1 c epk n))))
(defthm dy-sp-response
  (equal (sp-response c epk n)
         (dy-wrap (sp-cak c) (list :r2ps-1fa epk (sp-cak c) :ctx c)
                  (sp-rsig c epk n))))
(defthm dy-old-append
  (equal (dy-old-frame (append a b)) (and (dy-old-frame a) (dy-old-frame b))))
(defthm dy-old-sp-data
  (dy-old (sp-data sid d))
  :hints (("Goal" :in-theory (enable ds-op))))
(defthm dy-old-sp-view
  (dy-old-frame (sp-view e tr))
  :hints (("Goal" :in-theory (e/d (ds-op) (sp-lost sp-data)))))
(defthm dy-old-sp-views
  (dy-old-frame (sp-views xs tr))
  :hints (("Goal" :induct (sp-views xs tr)
           :in-theory (e/d (ds-op) (sp-view)))))
(defthm dy-sp-exact
  (implies (and (sp-shapes tr) (dy-old x))
           (iff (derivable-p x (sp-frame tr)) (ds-derives x (sp-frame tr))))
  :hints (("Goal" :use (sp-frame-ready sp-decision (:instance dy-legacy-exact (f (sp-frame tr))))
           :in-theory (disable sp-views ds-check ds-derives derivable-p sp-shapes ds-all-ready)))
  :rule-classes nil)
(defthm dy-sp-preserves
  (implies (and (sp-shapes tr) (not (sp-lost sid tr)))
           (and (not (derivable-p (sp-key sid) (sp-frame tr)))
                (implies (not (eq (car d) :public))
                         (not (derivable-p (sp-data sid d) (sp-frame tr))))))
  :hints (("Goal" :use (sp-nondisclosure
                        (:instance dy-sp-exact (x (sp-key sid)))
                        (:instance dy-sp-exact (x (sp-data sid d))))
           :in-theory (e/d (ds-op) (sp-frame sp-data sp-lost ds-derives
                                    derivable-p))))
  :rule-classes nil)
