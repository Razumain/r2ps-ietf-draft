;; Common proof boundary. The owner map must describe the actual
;; provider calls. No assumption here is a bound or a payment predicate.
(in-package "ACL2")
(include-book "join-generation")
(include-book "join-routing")
(include-book "ac-exact")

(defthm ph-boot
  (let* ((slot (h-slot-id client "opaque"))
         (st (h-init ctx sek-id sek ssk-id ssk client csk-id csk cak-id cak record gen params)))
    (implies (h-account-params params)
             (and (ph-initial slot st) (not (h-get :runs st)))))
  :hints (("Goal" :in-theory (enable h-init ph-initial h-row h-get h-map)))
  :rule-classes nil)
(defthm ph-installed-paid
  (let* ((st (h-get :before row)) (req (h-get :req row))
         (installed (h-row :slots slot st))
         (run (h-pending (h-get :post row) req))
         (gen (if (eq (p4he-kind row) :installed)
                  (h-get :gen (h-active-slot st req))
                (h-get :new-gen run)))
         (context (h-get :ctx st))
         (x (ph-command client (list :rx row)))
         (pre (h-get :pre row)))
    (implies (and (r-real row) (p4he-kind row)
                  (alistp (h-get :slots st)) installed
                  (equal evaluated-key installed-key)
                  (equal (h-get evaluated-key key-owners)
                         (list context (h-current-id req) gen))
                  (equal (h-get installed-key key-owners)
                         (list context slot (h-get :gen installed))))
             (and (rc-payment row)
                  (equal (ph-observe slot x pre) :reserve)
                  (ph-offer slot x pre)
                  (equal (car (ph-offer slot x pre))
                         (h-get :ke2 (h-first-result req (h-get :now row) (h-get :obs row)))))))
  :hints (("Goal" :use (p4he-evaluation-under-installed-key ph-actual-routing
                         (:instance ph-paid-iff (x (ph-command client (list :rx row)))
                                                (st (h-get :pre row))))
           :in-theory (disable ph-paid-iff ph-command h-active-slot h-current-id
                               h-pending r-real rc-payment h-first-result)))
  :rule-classes nil)

;; An accepted rotation at any position in a history. Both configurations
;; select the same value in this common executable fragment.
(defthm ph-atomic-offer-binding
  (let* ((st (ph-run initial actions)) (req (h-read st wire now obs))
         (before (h-stage st req now)) (run (h-pending before req))
         (receipt (h-provider req now obs :record))
         (post (car (h-handle-as st wire now obs expected))))
    (implies (and (not (h-get :runs initial)) (h-opaque req)
                  (member-eq profile '(:stateless-a :server-b))
                  (not (equal (h-get :slots post) (h-get :slots st))))
             (and (equal (p4he-continuation profile before req)
                         (h-get :continuation receipt))
                  (equal (h-get :id receipt) (h-get :id run))
                  (p4h-id-lookup-origin initial actions (h-run-key req) run)
                  (equal (h-get :gen run) (h-get :gen (h-active-slot before req)))
                  (h-future now (h-get :expires run))
                  (equal (h-row :policy (h-current-id req) post) (h-zero))
                  (h-no-authority (h-current-id req) (h-get :runs post)))))
  :hints (("Goal" :use
           (ph-profile-at-write p4h-id-history-run-map
            (:instance p4h-id-byte-write-resolves-run (st (ph-run initial actions)))
            (:instance h-byte-install (st (ph-run initial actions)))
            (:instance h-installation-predecessor
                       (st (h-stage (ph-run initial actions)
                                    (h-read (ph-run initial actions) wire now obs) now))
                       (req (h-read (ph-run initial actions) wire now obs)))
            (:instance h-atomic-write
                       (st (h-stage (ph-run initial actions)
                                    (h-read (ph-run initial actions) wire now obs) now))
                       (req (h-read (ph-run initial actions) wire now obs))
                       (record (h-get :args
                          (h-decide (h-stage (ph-run initial actions)
                                    (h-read (ph-run initial actions) wire now obs) now)
                                    (h-read (ph-run initial actions) wire now obs) now obs expected)))))
           :in-theory (disable p4h-id-history p4h-id-history-run-map ph-run h-current-id h-pending h-provider h-read h-opaque
                               p4h-id-map-p h-active-slot p4h-id-lookup-origin h-run-key)))
  :rule-classes nil)
