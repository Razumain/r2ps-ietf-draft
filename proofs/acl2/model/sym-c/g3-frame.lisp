; G3s, GOALS 710-714. Extend a V1 prefix with actual additional outputs.
; No term is dropped. A restricted symbolic PI-8/role interface is a
; separate hypothesis, independent of the target and deduction test.
(in-package "ACL2")
(include-book "../mi-keys")
(include-book "../compromise/exposure")
(include-book "../compromise/composition")

; Public labels are sorted metadata. Device outputs carry their KDF
; labels. CP's separate device traffic has a public body. MI publications
; include protected replies and public assertion signatures.
(defun g3-output (x)
  (or (mi-entry x)
      (and (dy-old x)
           (or (member-eq (car x) '(:public :records :oprf-material
                                    :ake-private :signing-ability :csk :ssk))
               (and (eq (car x) :kdf) (eq (car (cadr x)) :device-shared))
               (and (eq (car x) :aead) (eq (car (caddr x)) :public))))))

(defun g3-outputs (xs)
  (if (atom xs) t (and (g3-output (car xs)) (g3-outputs (cdr xs)))))

(defun g3-frame (xs tr) (append xs (sp-frame tr)))

(defthm g3-outputs-append
  (equal (g3-outputs (append a b)) (and (g3-outputs a) (g3-outputs b)))
  :hints (("Goal" :induct (len a) :in-theory (disable g3-output))))

(defthm g3-output-member
  (implies (and (g3-outputs xs) (member-equal x xs)) (g3-output x))
  :hints (("Goal" :in-theory (disable g3-output))))

(defthm g3-output-tags
  (implies (and (g3-outputs xs)
                (or (member-eq (car x) '(:key :private :data :opaque :ecdh-es))
                    (and (eq (car x) :kdf)
                         (member-eq (car (cadr x)) '(:key :opaque)))))
           (not (member-equal x xs)))
  :hints (("Goal" :use g3-output-member
           :in-theory (e/d (mi-entry) (g3-output-member g3-outputs dy-old ds-check)))))

(defthm g3-no-keys
  (implies (g3-outputs xs)
           (and (not (member-equal (sp-key sid) xs))
                (not (member-equal (sp-cek sid) xs))
                (implies (not (eq (car d) :public))
                         (not (member-equal (sp-data sid d) xs)))))
  :hints (("Goal" :in-theory (enable sp-key sp-cek mi-cek sp-data))))

(in-theory (disable sp-view sp-views sp-frame sp-cek sp-key sp-lost
                    sp-data sp-cak sp-shapes g3-output g3-outputs
                    derivable-p ds-check ds-derives dy-derives dy-old
                    ds-ready ds-all-ready mi-entry mi-protected-key))

(defthm g3-hidden-wrap
  (implies (and (g3-outputs xs) (mi-protected-key k))
           (not (ds-check k (g3-frame xs tr))))
  :hints (("Goal" :expand ((ds-check k (g3-frame xs tr))
                           (ds-check (cadr k) (g3-frame xs tr)))
           :in-theory (enable sp-frame ds-op ds-check mi-protected-key))))

(defthm g3-entry-ready
  (implies (and (g3-outputs xs) (mi-entry x))
           (ds-ready x (g3-frame xs tr)))
  :hints (("Goal" :use ((:instance mi-empty-public (x (caddr x))
                          (f (g3-frame xs tr)))
                         (:instance g3-hidden-wrap (k (cadr x))))
           :in-theory (e/d (ds-ready ds-key mi-entry)
                           (g3-hidden-wrap g3-frame)))))

(defthm g3-one-ready
  (implies (and (g3-outputs xs) (g3-output x))
           (and (dy-old x) (ds-ready x (g3-frame xs tr))))
  :hints (("Goal" :use g3-entry-ready
           :in-theory (e/d (g3-output ds-ready mi-entry ds-check)
                           (g3-entry-ready g3-frame)))))

(defthm g3-extra-ready
  (implies (and (g3-outputs xs) (g3-outputs extra))
           (and (dy-old-frame extra)
                (ds-all-ready extra (g3-frame xs tr))))
  :hints (("Goal" :induct (g3-outputs extra)
           :in-theory (e/d (g3-outputs ds-all-ready dy-old-frame) (g3-frame)))))

(defthm g3-v1-one
  (implies (and (g3-outputs xs) (sp-shapes tr) (member-equal e tr))
           (ds-all-ready (sp-view e tr) (g3-frame xs tr)))
  :hints (("Goal" :use ((:instance sp-ready-one (f (g3-frame xs tr)))
                         (:instance sp-shared-view (xs tr)))
           :in-theory (enable sp-frame sp-keys-ok)))
  :rule-classes nil)

(defthm g3-v1-ready
  (implies (and (g3-outputs xs) (sp-shapes tr) (subsetp-equal events tr))
           (ds-all-ready (sp-views events tr) (g3-frame xs tr)))
  :hints (("Goal" :induct (sp-views events tr)
           :in-theory (e/d (sp-views ds-all-ready ds-ready) (g3-frame)))
          ("Subgoal *1/2" :use ((:instance g3-v1-one (e (car events)))))))

(defthm g3-complete-frame
  (implies (and (g3-outputs xs) (sp-shapes tr))
           (and (dy-old-frame (g3-frame xs tr))
                (ds-all-ready (g3-frame xs tr) (g3-frame xs tr))))
  :hints (("Goal" :use ((:instance g3-extra-ready (extra xs))
                         (:instance g3-v1-ready (events tr)))
           :in-theory (e/d (sp-frame) (g3-extra-ready g3-v1-ready))))
  :rule-classes nil)

(defthm g3-exact
  (implies (and (g3-outputs xs) (sp-shapes tr) (dy-old x))
           (equal (derivable-p x (g3-frame xs tr)) (ds-check x (g3-frame xs tr))))
  :hints (("Goal" :use (g3-complete-frame
                         (:instance dy-legacy-exact (f (g3-frame xs tr))))
           :in-theory (disable g3-frame)))
  :rule-classes nil)

(defthm g3-prefix
  (implies (and (g3-outputs xs) (sp-shapes tr) (not (sp-lost sid tr)))
           (let ((f (g3-frame xs tr)))
             (and (not (derivable-p (sp-key sid) f))
                  (not (derivable-p (sp-cek sid) f))
                  (implies (not (eq (car d) :public))
                           (not (derivable-p (sp-data sid d) f))))))
  :hints (("Goal" :use ((:instance g3-exact (x (sp-key sid)))
                         (:instance g3-exact (x (sp-cek sid)))
                         (:instance g3-exact (x (sp-data sid d)))
                         (:instance mi-cek-check (f (g3-frame xs tr)))
                         (:instance sp-key-source (xs tr))
                         (:instance sp-data-source (xs tr)))
           :in-theory (e/d (sp-frame sp-key sp-data ds-check ds-op dy-old)
                           (sp-key-source sp-data-source))))
  :rule-classes nil)
