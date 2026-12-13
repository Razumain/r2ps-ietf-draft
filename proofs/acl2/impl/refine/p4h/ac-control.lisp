;; Expiry can occur in the same byte call as a new decision.
(in-package "ACL2")
(include-book "ac-policy")
(local (in-theory (disable h-pending h-login h-opaque h-local-scope h-prune
                           h-replay-key h-state-p)))
(local
 (defthm ph-args
  (equal (h-get :ledger (list (cons :ledger v) (cons :terminal term))) v)
  :hints (("Goal" :in-theory (enable h-get h-map)))))
(defthm ph-row-put
  (implies (not (equal f :policy))
           (equal (h-row :policy slot (h-put f v st)) (h-row :policy slot st)))
  :hints (("Goal" :in-theory (enable h-row))))
(defthm ph-expire
  (equal (ph-at slot (h-expire st req now)) (ph-at slot st))
  :hints (("Goal" :in-theory (enable ph-at h-expire h-finish h-delete h-ledger))))
(defthm ph-insert
  (equal (ph-at slot (h-insert st req now)) (ph-at slot st))
  :hints (("Goal" :in-theory (enable h-insert ph-at))))
(defthm ph-stage
  (equal (ph-at slot (h-stage st req now)) (ph-at slot st))
  :hints (("Goal" :in-theory (enable h-stage))))
(defthm ph-cancel
  (equal (ph-at slot (h-cancel st req now permit)) (ph-at slot st))
  :hints (("Goal" :in-theory (enable h-cancel))))
(defthm ph-retire
  (equal (ph-at slot (h-retire st sid now)) (ph-at slot st))
  :hints (("Goal" :in-theory (enable ph-at h-retire h-delete))))
(defthm ph-revoke
  (equal (ph-at slot (h-revoke st client now permit)) (ph-at slot st))
  :hints (("Goal" :in-theory (enable ph-at h-revoke h-evict))))
(defun ph-lift (slot st client now permit)
  (and (equal slot (h-slot-id client "opaque"))
       (not (equal (h-unlock st client now permit) st)) :unlock))
(local
 (defthm ph-unlock-applied
  (let* ((slot (h-slot-id client "opaque")) (s (h-row :policy slot st))
         (post (h-unlock st client now permit)))
    (implies (not (equal post st))
             (and (h-account :unlock s (h-get :params st))
                  (equal (ph-at slot post)
                         (ph-view (h-account :unlock s (h-get :params st)) (h-get :params st))))))
  :hints (("Goal" :in-theory (enable h-unlock ph-at)))
  :rule-classes nil))
(defthm ph-unlock
  (ph-effect (ph-lift slot st client now permit) (ph-at slot st)
             (ph-at slot (h-unlock st client now permit)))
  :hints (("Goal" :use (ph-unlock-applied
                         (:instance h-unlock-frame (other slot) (field :params))
                         (:instance ph-move (k :unlock) (s (h-row :policy slot st))
                                    (p (h-get :params st))))
           :in-theory (enable ph-at ph-effect ph-next)))
  :rule-classes nil)
(in-theory (disable ph-lift))
