; PI-5 and G7: origin of the concrete pending row across maintenance,
; lazy expiry, refusal, finalization and other requests.
(in-package "ACL2")
(include-book "id-writes")
(include-book "id-history")

(local (in-theory (disable h-pending h-current-id h-run-key h-read h-login
                           h-update h-final h-opaque h-state-p)))

(local (in-theory (disable p4h-id-map-p)))

(defthm p4h-id-delete-runs-map
  (implies (p4h-id-map-p (h-get :runs st))
           (p4h-id-map-p (h-get :runs (h-delete field key st))))
  :hints (("Goal" :in-theory (enable h-delete))))

(defthm p4h-id-run-maps
  (implies (p4h-id-map-p (h-get :runs st))
           (and (p4h-id-map-p (h-get :runs (h-insert st req now)))
                (p4h-id-map-p (h-get :runs (h-save st req run)))
                (p4h-id-map-p (h-get :runs (h-finish st req args)))
                (p4h-id-map-p (h-get :runs (h-swap st req record)))
                (p4h-id-map-p (h-get :runs (h-expire st req now)))
                (p4h-id-map-p (h-get :runs (h-stage st req now)))
                (p4h-id-map-p (h-get :runs (h-unlock st client now permit)))
                (p4h-id-map-p (h-get :runs (h-cancel st req now permit)))
                (p4h-id-map-p (h-get :runs (h-revoke st client now permit)))
                (p4h-id-map-p (h-get :runs (h-retire st sid now)))))
  :hints (("Goal" :in-theory (enable h-save h-finish h-swap h-expire h-stage
                                    h-unlock h-cancel h-revoke h-retire h-insert
                                    h-delete))))

(defthm p4h-id-run-map-commit
  (implies (p4h-id-map-p (h-get :runs st))
           (p4h-id-map-p (h-get :runs (h-commit st req plan))))
  :hints (("Goal" :in-theory (enable h-commit))))

(defthm p4h-id-history-run-map
  (implies (p4h-id-map-p (h-get :runs initial))
           (p4h-id-map-p (h-get :runs (p4h-id-history initial actions))))
  :hints (("Goal" :induct (p4h-id-history initial actions)
           :in-theory (e/d (h-handle-as h-process) (h-row)))))

(defthm p4h-id-insert-run
  (equal (h-row :runs key (h-insert st req now)) (h-row :runs key st))
  :hints (("Goal" :in-theory (enable h-row))))

(defthm p4h-id-stage-run
  (implies (and (p4h-id-map-p (h-get :runs st))
                (h-row :runs key (h-stage st req now)))
           (equal (h-row :runs key (h-stage st req now))
                  (h-row :runs key st)))
  :hints (("Goal" :in-theory (enable h-stage)
           :use ((:instance p4h-id-expire-run (st (h-insert st req now)))))))

(defund p4h-id-step-start (st action key)
  (let ((plan (p4h-id-rx-plan st action)))
    (and (eq (car action) :rx)
         (eq (h-get :op plan) :start)
         (equal key (h-run-key (p4h-id-read st action)))
         (h-get :args plan))))

(local
 (defthm p4h-id-control-rows
   (and (equal (h-row :runs key (h-unlock st client now permit))
               (h-row :runs key st))
        (equal (h-row :runs key (h-retire st sid now)) (h-row :runs key st)))
   :hints (("Goal" :in-theory (enable h-row)))))

(defthm p4h-id-step-run-origin
  (let ((run (h-row :runs key (p4h-id-step st action))))
    (implies (and (p4h-id-map-p (h-get :runs st)) run)
             (equal run (or (p4h-id-step-start st action key)
                            (h-row :runs key st)))))
  :hints (("Goal" :in-theory (enable p4h-id-step-start p4h-id-rx-plan p4h-id-read
                                    h-handle-as h-process))))

; The record includes the original input action and exact request-run row.
; It is assembled from successful start decisions, irrespective of later writes.
(defun p4h-id-lookup-origin (initial actions key run)
  (if (atom actions) nil
    (let ((start (p4h-id-step-start (p4h-id-history initial (cdr actions))
                                    (car actions) key)))
      (if (and start (equal start run))
          (list (car actions) start)
        (p4h-id-lookup-origin initial (cdr actions) key run)))))

(defthm p4h-id-pending-has-earlier-start
  (let ((run (h-row :runs key (p4h-id-history initial actions))))
    (implies (and (p4h-id-map-p (h-get :runs initial)) run
                  (not (h-row :runs key initial)))
             (p4h-id-lookup-origin initial actions key run)))
  :hints (("Goal" :induct (p4h-id-history initial actions)
           :in-theory (disable p4h-id-step p4h-id-step-run-origin)
           :do-not '(generalize fertilize))
          ("Subgoal *1/2" :use
           ((:instance p4h-id-step-run-origin
                       (st (p4h-id-history initial (cdr actions)))
                       (action (car actions)))))))
