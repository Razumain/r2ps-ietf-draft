; PI-5: an issued run cannot come back after its row disappears.
(in-package "ACL2")
(include-book "id-origin")

(defthm p4h-id-observed-start-issuance
  (let ((run (p4h-id-step-start st action key)))
    (implies run
             (p4h-id-step-issuance st action :used-runs (h-get :id run))))
  :hints (("Goal" :in-theory (enable p4h-id-step-start p4h-id-step-issuance))))

(defun p4h-id-run-present (key id st)
  (let ((run (h-row :runs key st)))
    (and run (equal (h-get :id run) id))))

(defthm p4h-id-closed-run-stays-closed-at-step
  (implies (and (p4h-id-map-p (h-get :runs st))
                (h-row :used-runs id st)
                (not (p4h-id-run-present key id st)))
           (not (p4h-id-run-present key id (p4h-id-step st action))))
  :hints (("Goal" :in-theory (disable p4h-id-map-p p4h-id-step
                                    p4h-id-step-run-origin p4h-id-step-fresh
                                    p4h-id-observed-start-issuance)
           :use (p4h-id-step-run-origin p4h-id-observed-start-issuance
                 (:instance p4h-id-step-fresh (field :used-runs) (key id)))))
  :rule-classes nil)

(defthm p4h-id-closed-run-stays-closed
  (implies (and (p4h-id-map-p (h-get :runs initial))
                (h-row :used-runs id initial)
                (not (p4h-id-run-present key id initial)))
           (not (p4h-id-run-present key id (p4h-id-history initial actions))))
  :hints (("Goal" :induct (p4h-id-history initial actions)
           :in-theory (disable p4h-id-map-p p4h-id-step p4h-id-run-present)
           :do-not '(generalize fertilize))
          ("Subgoal *1/2" :use
           ((:instance p4h-id-closed-run-stays-closed-at-step
                       (st (p4h-id-history initial (cdr actions)))
                       (action (car actions))))))
  :rule-classes nil)
