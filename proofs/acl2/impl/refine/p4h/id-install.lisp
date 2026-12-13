; G7 and PI-5: independent store effect and actual earlier issuance.
(in-package "ACL2")
(include-book "id-origin")
(include-book "../../../model/sym-a/ga-handler-run")

(local (in-theory (disable h-pending h-current-id h-run-key h-read h-login
                           h-update h-final h-opaque h-state-p)))

(defthm p4h-id-stage-context
  (equal (h-get :ctx (h-stage st req now)) (h-get :ctx st))
  :hints (("Goal" :in-theory (enable h-stage h-expire h-finish h-delete))))

(defthm p4h-id-byte-write-resolves-run
  (let* ((req (h-read st wire now obs)) (pre (h-stage st req now))
         (run (h-pending pre req))
         (post (car (h-handle-as st wire now obs expected))))
    (implies (and (p4h-id-map-p (h-get :runs st))
                  (not (equal (h-get :slots post) (h-get :slots st))))
             (and (consp run) (equal run (h-pending st req))
                  (equal (h-get :slot run) (h-current-id req))
                  (equal (h-get :ctx run) (h-get :ctx st))
                  (h-future now (h-get :expires run)))))
  :hints (("Goal"
           :use (h-byte-install
                 (:instance h-installation-predecessor
                            (st (h-stage st (h-read st wire now obs) now))
                            (req (h-read st wire now obs))))
           :in-theory (enable h-current)))
  :rule-classes nil)

(defthm p4h-id-opaque-write-matches-run
  (let* ((req (h-read st wire now obs)) (pre (h-stage st req now))
         (run (h-pending pre req)) (receipt (h-provider req now obs :record))
         (post (car (h-handle-as st wire now obs expected))))
    (implies (and (h-opaque req)
                  (not (equal (h-get :slots post) (h-get :slots st))))
             (and (equal (h-get :id receipt) (h-get :id run))
                  (equal (h-get :continuation receipt) (h-get :continuation run))
                  (equal (wp-get "continuation" (h-pdata req)) (h-get :continuation run))
                  (equal (h-row :slots (h-current-id req) post)
                         (h-slot (h-get :new-gen run) (h-validated pre req receipt)))
                  (h-no-authority (h-current-id req) (h-get :runs post)))))
  :hints (("Goal"
           :use (h-byte-install
                 (:instance h-sole-installer
                            (st (h-stage st (h-read st wire now obs) now))
                            (req (h-read st wire now obs)))
                 (:instance ga-handler-install-keeps-pending-offer-identifier
                            (st (h-stage st (h-read st wire now obs) now))
                            (req (h-read st wire now obs)))
                 (:instance h-atomic-write
                            (st (h-stage st (h-read st wire now obs) now))
                            (req (h-read st wire now obs))
                            (record (h-get :args
                                      (h-decide (h-stage st (h-read st wire now obs) now)
                                                (h-read st wire now obs) now obs expected)))))))
  :rule-classes nil)

(defthm p4h-id-empty-runs-map
  (implies (not (h-get :runs st)) (p4h-id-map-p (h-get :runs st))))

(local (in-theory (disable p4h-id-map-p)))

(local
 (defthm p4h-id-empty-runs
   (implies (not (h-get :runs st)) (not (h-row :runs key st)))
   :hints (("Goal" :in-theory (enable h-row)))))

(defthm p4h-id-install-has-earlier-start
  (let* ((st (p4h-id-history initial actions))
         (req (h-read st wire now obs)) (run (h-pending st req))
         (post (car (h-handle-as st wire now obs expected))))
    (implies (and (p4h-id-map-p (h-get :runs initial))
                  (not (h-get :runs initial))
                  (not (equal (h-get :slots post) (h-get :slots st))))
             (p4h-id-lookup-origin initial actions (h-run-key req) run)))
  :hints (("Goal" :use ((:instance p4h-id-byte-write-resolves-run
                                   (st (p4h-id-history initial actions)))
                        (:instance p4h-id-pending-has-earlier-start
                                   (key (h-run-key
                                         (h-read (p4h-id-history initial actions)
                                                 wire now obs)))))
           :in-theory (disable p4h-id-history p4h-id-lookup-origin
                               p4h-id-pending-has-earlier-start)))
  :rule-classes nil)
