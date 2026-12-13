; W4.7. Structural decision on the least readable extension.
(in-package "ACL2")
(include-book "dy-bound")
(in-theory (disable dy-synth ds-op ds-key dy-dhp dy-pick dy-fire
                    dy-close dy-proof dy-derives dy-derives-suff))
(defthm dy-destructible-tag
  (implies (member-eq (car x) '(:pair :sig :aenc :aead))
           (and (ds-op x) (not (dy-dhp x))))
  :hints (("Goal" :in-theory (enable ds-op dy-dhp))))
(defthm dy-enabled-results
  (implies (and (not (dy-pick f f)) (dy-synth y f))
           (and (implies (eq (car y) :pair) (dy-synth (cadr y) f))
                (implies (member-eq (car y) '(:pair :sig))
                         (dy-synth (caddr y) f))
                (implies (and (member-eq (car y) '(:aenc :aead))
                              (dy-synth (ds-key y) f))
                         (dy-synth (caddr y) f))))
  :hints (("Goal" :use ((:instance dy-finished (xs f) (x y))
                        (:instance dy-destructible-tag (x y)))
           :expand (dy-synth y f)
           :in-theory (e/d (dy-fire) (dy-finished))))
  :rule-classes nil)
(defthm dy-synth-compose
  (implies (and (ds-op x) (dy-synth (cadr x) f) (dy-synth (caddr x) f))
           (dy-synth x f))
  :hints (("Goal" :expand (dy-synth x f))))
(defthm dy-dh-no-ds
  (implies (dy-dhp x) (not (ds-op x)))
  :hints (("Goal" :in-theory (enable ds-op dy-dhp))))
(defthm dy-synth-dh
  (implies (and (dy-dhp x)
                (or (and (dy-synth (cadadr x) f) (dy-synth (caddr x) f))
                    (and (dy-synth (cadr x) f) (dy-synth (cadr (caddr x)) f))))
           (dy-synth x f))
  :hints (("Goal" :expand (dy-synth x f))))
(defthm dy-public
  (implies (eq (car x) :public) (dy-synth x f))
  :hints (("Goal" :expand (dy-synth x f))))
(defthm dy-ready-complete
  (implies (and (not (dy-pick f f)) (subsetp-equal raw f)
                (dy-proof x pf raw))
           (dy-synth x f))
  :hints (("Goal" :induct (dy-proof x pf raw)
           :in-theory (enable dy-proof))
          (and stable-under-simplificationp
               '(:use ((:instance dy-enabled-results (y (cadr pf)))
                       (:instance dy-subset-elem (a raw) (b f))))))
  :rule-classes nil)
(defthm dy-raw-subset
  (implies (subsetp-equal xs raw)
           (subsetp-equal xs (dy-close raw raw)))
  :hints (("Goal" :induct (len xs))))
(defun derivable-p (x frame) (dy-synth x (dy-close frame frame)))
(defthm dy-sound
  (implies (derivable-p x frame) (dy-derives x frame))
  :hints (("Goal" :use ((:instance dy-synth-sound
                                   (f (dy-close frame frame)) (raw frame)))))
  :rule-classes nil)
(defthm dy-complete
  (implies (dy-proof x pf frame) (derivable-p x frame))
  :hints (("Goal" :use ((:instance dy-ready-complete (f (dy-close frame frame))
                                   (raw frame)))))
  :rule-classes nil)
(defthm dy-iff
  (iff (derivable-p x frame) (dy-derives x frame))
  :hints (("Goal" :use (dy-sound
                        (:instance dy-complete (pf (dy-derives-witness x frame))))
           :in-theory (disable derivable-p)))
  :rule-classes nil)
(defthm dy-retains-legacy
  (implies (ds-derives x frame) (derivable-p x frame))
  :hints (("Goal" :use ((:instance dy-extends-ds (pf (ds-derives-witness x frame)))
                        (:instance dy-complete (pf (ds-derives-witness x frame))))
           :in-theory (disable ds-proof derivable-p)))
  :rule-classes nil)
(defthm dy-retains-checked
  (implies (and (ds-all-ready frame frame) (ds-check x frame))
           (derivable-p x frame))
  :hints (("Goal" :use (ds-iff dy-retains-legacy)
           :in-theory (disable ds-derives ds-check ds-all-ready derivable-p)))
  :rule-classes nil)
