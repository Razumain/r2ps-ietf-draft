; GOALS 381-385 and 710-714. Only SP/FI and RA validity and
; the schedule alphabet are needed. Derive the effect interface.
(in-package "ACL2")
(include-book "publication")
(include-book "displacement")

(local (in-theory (disable p4g-checked p4g-view p4g-frame p4g-lane
                           p4g-cut pp-inputs pp-terms pp-project pp-row
                           sp-lost sp-key sp-cek sp-data mi-rkey ra-input
                           derivable-p j-commit j-tag j-admitp j-old
                           j-at j-erasure j-sid pd-authority)))
(defthm pp-g3s
  (let* ((ys (pp-project xs st db d a dedicated)) (cut (nthcdr i ys))
         (tr (p4g-lane :service cut)) (v (p4g-view d prior cut)))
    (implies (and (pp-inputs xs) (p4g-checked fix cfg ys))
             (and (p4g-admitted fix cfg ys)
                  (iff (derivable-p target v) (derivable-p target (p4g-frame d prior cut)))
                  (implies (not (sp-lost sid tr))
                           (and (not (derivable-p (sp-key sid) v))
                                (not (derivable-p (sp-cek sid) v))
                                (implies (not (eq (car data) :public))
                                         (not (derivable-p (sp-data sid data) v)))))
                  (implies (not (member-equal '(:server-control :ctx) tr))
                           (and (not (derivable-p (mi-rkey ans) v))
                                (not (derivable-p (ra-input fix ans) v)))))))
  :hints (("Goal"
           :use ((:instance p4g-g3s (xs (pp-project xs st db d a dedicated)) (s d) (d data))
                 (:instance p4g-response-g3s (xs (pp-project xs st db d a dedicated)) (s d) (a ans))
                 (:instance p4g-deduction (x target) (s d)
                            (xs (nthcdr i (pp-project xs st db d a dedicated)))))))
  :rule-classes nil)

; Join to actual string SIDs. Policy references are structural tuples.
; Look up the two references in ONE immutable directory. No separate
; inequality of their keys, handles or SIDs is assumed.
(defun pd-resolves (sid directory session client tr)
  (and session (stringp sid) (sp-record sid tr) (equal (sp-owner sid tr) client)
       (equal (cdr (assoc-equal sid directory)) (j-sid session))))
(local
 (defthm pd-disclosed
   (implies (and (sp-lost sid tr) (sp-record sid past))
            (member-equal (sp-key sid) (sp-views past tr)))
   :hints (("Goal" :induct (len past)
            :in-theory (enable sp-view sp-record sp-views)))))
(local
 (defthm pd-different
   (implies (not (equal old new))
            (and (not (equal (sp-key old) (sp-key new)))
                 (not (equal (sp-cek old) (sp-cek new)))))
   :hints (("Goal" :in-theory (enable sp-key sp-cek mi-cek)))))
(defthm pd-separation
  (let* ((tr (p4g-lane :service ys)) (tag (j-tag q x now modes db))
         (after (j-commit q x now modes db)) (v (p4g-view s prior ys)))
    (implies (and (j-admitp tag) (p4g-admitted fix cfg ys)
                  (pd-resolves old directory (j-old q db) client tr)
                  (pd-resolves new directory (j-old q after) client tr)
                  (sp-lost old tr) (not (sp-lost new tr)))
             (and (pd-authority q x now db tag)
                  (j-erasure (j-at q db) (j-at q after))
                  (not (equal (sp-key old) (sp-key new)))
                  (not (equal (sp-cek old) (sp-cek new)))
                  (member-equal (sp-key old) v)
                  (not (derivable-p (sp-key new) v))
                  (not (derivable-p (sp-cek new) v)))))
  :hints (("Goal" :cases ((equal old new)) :use (pd-scope j-no-transfer pd-different
                         (:instance p4g-exact (x (sp-key old)) (xs ys))
                         (:instance pd-disclosed (sid old) (tr (p4g-lane :service ys))
                                    (past (p4g-lane :service ys)))
                         (:instance p4g-g3s (sid new) (xs ys) (i 0) (d nil)))
           :in-theory (e/d (p4g-frame g3-frame g3-observer sp-frame)
                           (pd-disclosed pd-different sp-owner sp-record sp-views p4g-admitted))))
  :rule-classes nil)
