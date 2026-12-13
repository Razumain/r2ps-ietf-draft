; The extended checker agrees with the spike on its original
; (DH-free) terms when the original analysis premise holds.
(in-package "ACL2")
(include-book "dy-check")
(defun dy-old (x)
  (if (ds-op x)
      (and (dy-old (cadr x)) (dy-old (caddr x)))
    (not (eq (car x) :dh))))
(defun dy-old-frame (f)
  (if (atom f) t (and (dy-old (car f)) (dy-old-frame (cdr f)))))
(defthm dy-old-check
  (implies (dy-old x) (equal (dy-synth x f) (ds-check x f)))
  :hints (("Goal" :induct (dy-old x)
           :expand ((dy-synth x f) (ds-check x f))
           :in-theory (enable dy-dhp))))
(defthm dy-old-no-fire
  (implies (and (dy-old x) (ds-ready x f))
           (not (dy-fire x f)))
  :hints (("Goal" :in-theory (enable dy-fire ds-key ds-op ds-ready)
           :expand ((dy-old x) (dy-old (list :private (cadr x)))))))
(defthm dy-old-no-pick
  (implies (and (dy-old-frame xs) (ds-all-ready xs f))
           (not (dy-pick xs f)))
  :hints (("Goal" :induct (dy-old-frame xs)
           :in-theory (e/d (dy-pick ds-all-ready) (ds-ready dy-old)))))
(defthm dy-legacy-exact
  (implies (and (dy-old x) (dy-old-frame f) (ds-all-ready f f))
           (equal (derivable-p x f) (ds-check x f)))
  :hints (("Goal" :expand (dy-close f f)))
  :rule-classes nil)
