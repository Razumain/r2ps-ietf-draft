;; Same real receipt in the routing proof and the historical account.
(in-package "ACL2")
(include-book "join-execution")
(include-book "eval-history")
(include-book "eval-key-binding")
(include-book "eval-continuation")
(local (in-theory (disable ph-command h-current-id h-login h-opaque h-read
                           h-state-p h-provider h-replay-error h-pending r-real)))
(defthm ph-actual-routing
  (let* ((req (h-get :req row)) (st (h-get :pre row)) (now (h-get :now row))
         (obs (h-get :obs row)) (x (ph-command client (list :rx row))))
    (implies (r-real row)
             (and (iff (ph-offer slot x st)
                       (and (equal slot (h-current-id req))
                            (eq (p4he-kind row) :installed)))
                  (implies (ph-offer slot x st)
                           (and (rc-payment row)
                                (equal (car (ph-offer slot x st))
                                       (h-get :ke2 (h-first-result req now obs))))))))
  :hints (("Goal" :use (r-real-projections p4he-installed-paid)
           :in-theory (e/d (ph-command ph-offer ph-entered ph-give p4he-kind r-enter)
                           (ph-paid-iff rc-payment h-first-result))))
  :rule-classes nil)
;; Both interpretations of the common accepted continuation. This does
;; not assert that a one-source-only wire implementation already exists.
(defthm ph-profile-at-write
  (let* ((st (ph-run initial actions)) (req (h-read st wire now obs))
         (before (h-stage st req now)) (run (h-pending before req))
         (receipt (h-provider req now obs :record))
         (post (car (h-handle-as st wire now obs expected)))
         (selected (p4he-continuation profile before req)))
    (implies (and (not (h-get :runs initial))
                  (member-eq profile '(:stateless-a :server-b))
                  (h-opaque req) (not (equal (h-get :slots post) (h-get :slots st))))
             (and (equal selected (h-get :continuation receipt))
                  (equal (h-get :id receipt) (h-get :id run))
                  (equal (h-row :slots (h-current-id req) post)
                         (h-slot (h-get :new-gen run) (h-validated before req receipt)))
                  (p4h-id-lookup-origin initial actions (h-run-key req) (h-pending st req))
                  (h-no-authority (h-current-id req) (h-get :runs post)))))
  :hints (("Goal" :use (p4h-id-install-has-earlier-start
                         (:instance p4h-id-opaque-write-matches-run
                                    (st (ph-run initial actions))))
           :in-theory (e/d (p4he-continuation)
                           (h-run-key p4h-id-map-p p4h-id-history ph-run
                            p4h-id-lookup-origin h-slot h-pdata))))
  :rule-classes nil)
