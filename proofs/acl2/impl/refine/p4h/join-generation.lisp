;; Relate occurrence-numbered installations to actual generation changes.
(in-package "ACL2")
(include-book "join-execution")
(defun ph-generation (slot st) (h-get :gen (h-row :slots slot st)))
(local (in-theory (disable h-pending h-provider h-login h-opaque h-current-id
                           h-state-p h-read h-replay-error)))
(local
 (defthm ph-actual-gen
   (equal (h-get :gen (h-slot gen record)) gen)
   :hints (("Goal" :in-theory (enable h-slot h-get h-map)))))
(local
 (defthm ph-swap-gen
   (equal (ph-generation slot (h-swap st req record))
          (if (equal slot (h-current-id req))
              (h-get :new-gen (h-pending st req))
            (ph-generation slot st)))
   :hints (("Goal" :in-theory (e/d (h-swap h-evict h-delete) (h-slot))))))
(local
 (defthm ph-no-write
   (implies (not (eq (h-get :op plan) :install))
            (equal (ph-generation slot (h-commit st req plan)) (ph-generation slot st)))
   :hints (("Goal" :use h-noninstallation :in-theory (enable h-row)))))
(local
 (defthm ph-stage-gen
   (equal (ph-generation slot (h-stage st req now)) (ph-generation slot st))
   :hints (("Goal" :use ((:instance h-stage-frame (name :slots)))
            :in-theory (enable h-insert h-row)))))
(local
 (defthm ph-write-gen
   (implies (eq (h-get :op plan) :install)
            (equal (ph-generation slot (h-commit st req plan))
                   (if (equal slot (h-current-id req))
                       (h-get :new-gen (h-pending st req))
                     (ph-generation slot st))))
   :hints (("Goal" :in-theory (e/d (h-commit) (ph-generation))))))
(local
 (defthm ph-commit-gen
   (let ((d (h-decide st req now obs expected)))
     (iff (eq (ph-kind slot d req now obs) :install)
          (not (equal (ph-generation slot (h-commit st req d)) (ph-generation slot st)))))
   :hints (("Goal" :use (h-sole-installer h-installation-predecessor)
            :in-theory (e/d (ph-kind ph-operation) (ph-generation))
            :cases ((equal (h-get :op (h-decide st req now obs expected)) :install)))
           (and stable-under-simplificationp '(:in-theory (enable ph-generation))))
   :rule-classes nil))
(local
 (defthm ph-byte-gen
   (iff (eq (ph-rx-kind slot st wire now obs expected) :install)
        (not (equal (ph-generation slot (car (h-handle-as st wire now obs expected)))
                    (ph-generation slot st))))
   :hints (("Goal" :use ((:instance ph-commit-gen
                              (st (h-stage st (h-read st wire now obs) now))
                              (req (h-read st wire now obs))))
            :in-theory (e/d (ph-rx-kind ph-entered h-handle-as h-process) (ph-generation))))
   :rule-classes nil))
(defthm ph-rotation-iff
  (iff (eq (ph-observe slot x st) :install)
       (not (equal (ph-generation slot (ph-post x st)) (ph-generation slot st))))
  :hints (("Goal" :use ((:instance ph-byte-gen (wire (cadr x)) (now (caddr x))
                                   (obs (cadddr x)) (expected (nth 4 x))))
           :in-theory (e/d (ph-post ph-observe ph-lift h-grant h-retire h-expire h-cancel
                                  h-unlock h-revoke h-delete h-finish h-evict h-row)
                           (h-local-scope h-ledger))))
  :rule-classes nil)
(defun ph-rotations (slot initial xs)
  (if (atom xs) 0
    (+ (if (equal (ph-generation slot (ph-run initial xs))
                  (ph-generation slot (ph-run initial (cdr xs)))) 0 1)
       (ph-rotations slot initial (cdr xs)))))
(defthm ph-install-number
  (equal (ph-gen (ph-stream slot initial xs)) (ph-rotations slot initial xs))
  :hints (("Goal" :induct (ph-stream slot initial xs))
          ("Subgoal *1/2" :use ((:instance ph-rotation-iff (x (car xs))
                                          (st (ph-run initial (cdr xs)))))))
  :rule-classes nil)
