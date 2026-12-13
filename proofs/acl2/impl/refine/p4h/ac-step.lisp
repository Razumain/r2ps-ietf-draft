;; Classify before observing the committed ledger. The slot is arbitrary.
(in-package "ACL2")
(include-book "ac-origin")

(defun ph-kind (slot plan req now obs)
  (and (equal slot (h-current-id req)) (ph-operation plan req now obs)))
(local (in-theory (disable h-pending h-provider h-login h-opaque h-current-id
                           h-authority-error h-first-result h-allowed h-admission)))
(defthm ph-params
  (equal (h-get :params (h-commit st req plan)) (h-get :params st))
  :hints (("Goal" :in-theory (enable h-commit h-save h-finish h-swap h-evict h-delete))))
(defthm ph-policy
  (equal (h-row :policy slot (h-commit st req plan))
         (cond ((not (equal slot (h-current-id req))) (h-row :policy slot st))
               ((eq (h-get :op plan) :install) (h-zero))
               ((ph-write plan) (ph-write plan))
               (t (h-row :policy slot st))))
  :hints (("Goal" :in-theory (enable h-commit h-save h-finish h-swap h-evict h-delete ph-write))))
(defthm ph-quiet (ph-effect nil v v)
  :hints (("Goal" :in-theory (enable ph-effect ph-next))))
(local
 (defthm ph-ignored
  (implies (and (not (ph-write plan)) (not (equal (h-get :op plan) :install)))
           (not (ph-operation plan req now obs)))
  :hints (("Goal" :in-theory (enable ph-operation)))))
(local
 (defthm ph-new
  (implies (equal (h-get :op plan) :install)
           (equal (ph-operation plan req now obs) :install))
  :hints (("Goal" :in-theory (enable ph-operation)))))
(local
 (defthm ph-reset
  (implies (h-account-params p)
           (ph-effect :install (ph-view s p) (ph-view (h-zero) p)))
  :hints (("Goal" :use h-account-initial :in-theory (enable ph-effect ph-next ph-view)))))
(local
 (defthm ph-value
  (implies (and (ph-source plan st req now obs) (ph-write plan))
           (ph-effect (ph-operation plan req now obs) (ph-at (h-current-id req) st)
                      (ph-view (ph-write plan) (h-get :params st))))
  :hints (("Goal" :use ((:instance ph-move (k (ph-operation plan req now obs))
                                   (s (h-ledger st req)) (p (h-get :params st))))
           :in-theory (enable ph-source ph-at h-ledger)))
  :rule-classes nil))
(defthm ph-commit
  (implies (and (h-account-params (h-get :params st)) (ph-source plan st req now obs))
           (ph-effect (ph-kind slot plan req now obs)
                      (ph-at slot st) (ph-at slot (h-commit st req plan))))
  :hints (("Goal" :use ph-value
           :cases ((equal slot (h-current-id req)))
           :in-theory (e/d (ph-at) (ph-zero))))
  :rule-classes nil)
(defthm ph-stage-p
 (equal (h-get :params (h-stage st req now)) (h-get :params st))
 :hints (("Goal" :in-theory (enable h-stage h-expire h-insert h-finish h-delete))))
(defthm ph-process
  (let* ((d (h-decide (h-stage st req now) req now obs expected))
         (post (car (h-process st req now obs expected))))
    (implies (h-account-params (h-get :params st))
             (ph-effect (ph-kind slot d req now obs)
                        (ph-at slot st) (ph-at slot post))))
  :hints (("Goal" :use ((:instance ph-actual-source (st (h-stage st req now)))
                         (:instance ph-commit (st (h-stage st req now))
                          (plan (h-decide (h-stage st req now) req now obs expected))))
           :in-theory (enable h-process))
          (and stable-under-simplificationp
               '(:in-theory (enable h-stage h-expire h-insert h-finish h-delete))))
  :rule-classes nil)
(in-theory (disable ph-kind))
