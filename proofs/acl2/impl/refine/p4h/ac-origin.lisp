;; Classify the ledger data from the actual decision, before looking at post-state.
(in-package "ACL2")
(include-book "ac-control")

(defun ph-write (plan)
  (and (member-eq (h-get :op plan) '(:start :finish))
       (h-get :ledger (h-get :args plan))))
(defun ph-operation (plan req now obs)
  (cond ((eq (h-get :op plan) :install) :install)
        ((not (ph-write plan)) nil)
        ((eq (h-get :op plan) :start) :reserve)
        ((eq (h-get :valid (h-provider req now obs :ke3)) t) :success)
        (t :failure)))
(defund ph-source (plan st req now obs)
  (implies (ph-write plan)
           (and (h-login req) (h-opaque req)
                (equal (ph-write plan)
                       (h-account (ph-operation plan req now obs)
                                  (h-ledger st req) (h-get :params st))))))
(local (in-theory (disable h-pending h-provider h-login h-opaque h-final h-ledger
                           h-explicit-bool ci-d-opaque-exec ci-bytes wp-binary
                           h-authority-error h-new-run h-first-body h-first-ok
                           h-first-result h-allowed h-admission h-stop h-fido-key
                           h-current-id h-read h-replay-error)))
(local
 (defthm ph-args
  (and (equal (h-get :ledger (h-new-run st req now p v)) v)
       (equal (h-get :ledger (h-get :args (h-stop v term))) v)
       (equal (h-get :op (h-stop v term)) :finish)
       (equal (h-get :op (h-admission st req now obs run key v term data)) :finish)
       (equal (h-get :ledger (h-get :args (h-admission st req now obs run key v term data))) v))
  :hints (("Goal" :in-theory (enable h-new-run h-put h-admission h-stop h-plan h-get h-map)))))
(local
 (defthm ph-start
   (ph-source (h-start st req now obs) st req now obs)
   :hints (("Goal" :in-theory (enable ph-source h-start)))))
(local
 (defthm ph-close
   (implies (and (h-login req) (h-opaque req))
            (ph-source (h-ke3 st req now obs) st req now obs))
   :hints (("Goal" :in-theory (enable ph-source h-ke3)))))
(local
 (defthm ph-independent
   (and (ph-source (h-installation st req now obs) st req now obs)
        (ph-source (h-sign st req now obs) st req now obs)
        (ph-source (h-assertion st req now obs) st req now obs)
        (ph-source (h-deny why) st req now obs))
   :hints (("Goal" :in-theory (enable ph-source h-installation h-sign h-assertion)))))
(defthm ph-actual-source
  (ph-source (h-decide st req now obs expected) st req now obs)
  :hints (("Goal" :in-theory (e/d (h-decide h-exchange) (h-deny h-refuse))
           :use ((:instance ph-independent (why *h-refusal*)))
           :expand (h-refuse)))
  :rule-classes nil)
(in-theory (disable ph-operation ph-write))
