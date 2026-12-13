; PI-5 and G7: observations of actual start decisions and persistent reservations.
(in-package "ACL2")
(include-book "../../handlers/maintenance")
(include-book "../../handlers/atomic")

(local (in-theory (disable h-pending h-current-id h-run-key h-read h-login
                           h-update h-final h-opaque h-state-p)))

(local
 (defthm p4h-id-admission-op
   (equal (h-get :op (h-admission st req now obs run key ledger terminal pdata))
          :finish)
   :hints (("Goal" :in-theory (enable h-admission)))))

(local
 (defthm p4h-id-only-start-op
   (and (not (eq (h-get :op (h-installation st req now obs)) :start))
        (not (eq (h-get :op (h-sign st req now obs)) :start))
        (not (eq (h-get :op (h-ke3 st req now obs)) :start))
        (not (eq (h-get :op (h-assertion st req now obs)) :start)))
   :hints (("Goal" :in-theory (enable h-installation h-sign h-ke3 h-assertion)))))

(local
 (defthm p4h-id-start-needs-empty-run
   (implies (and (not (h-authority-error st req now expected))
                 (not (h-final req))
                 (not (equal (h-get :svc req) "private")))
            (not (h-pending st req)))
   :hints (("Goal" :in-theory (enable h-authority-error)))))

(defthm p4h-id-decide-start
  (let ((plan (h-decide st req now obs expected)))
    (implies (eq (h-get :op plan) :start)
             (and (equal plan (h-start st req now obs))
                  (not (h-authority-error st req now expected))
                  (not (h-final req))
                  (not (h-pending st req))
                  (not (eq expected :error)))))
  :hints (("Goal" :in-theory (e/d (h-decide h-exchange) (p4h-id-only-start-op))
           :use (p4h-id-only-start-op)))
  :rule-classes nil)

(local
 (defthm p4h-id-get-cons
   (implies (alistp rest)
            (equal (h-get key (cons (cons tag value) rest))
                   (if (equal key tag) value (h-get key rest))))
   :hints (("Goal" :in-theory (enable h-get h-map)))))

(defthm p4h-id-start-data
  (let* ((plan (h-start st req now obs)) (run (h-get :args plan))
         (p (h-first-result req now obs)))
    (implies (eq (h-get :op plan) :start)
             (and (consp run)
                  (h-first-ok st req p)
                  (equal (h-get :id run) (h-get :id p))
                  (equal (h-get :ctx run) (h-get :ctx st))
                  (equal (h-get :slot run) (h-current-id req))
                  (equal (h-get :svc run) (h-get :svc req))
                  (equal (h-get :sid run) (and (h-login req) (h-get :sid p)))
                  (equal (h-get :new-gen run) (and (not (h-login req)) (h-get :new-gen p)))
                  (equal (h-get :continuation run)
                         (and (not (h-login req)) (h-opaque req) (h-get :continuation p)))
                  (not (h-row :used-runs (h-get :id p) st))
                  (implies (h-login req) (not (h-row :used-ids (h-get :sid p) st)))
                  (implies (not (h-login req))
                           (not (h-row :used-gens (h-get :new-gen p) st))))))
  :hints (("Goal" :in-theory (enable h-start h-new-run h-run-data h-first-ok
                                   h-fresh-offer)))
  :rule-classes nil)

(defun p4h-id-field-p (field)
  (member-eq field '(:used-runs :used-ids :used-gens)))

(defun p4h-id-issued (field key run)
  (case field
    (:used-runs (equal key (h-get :id run)))
    (:used-ids (and (h-get :sid run) (equal key (h-get :sid run))))
    (:used-gens (and (h-get :new-gen run) (equal key (h-get :new-gen run))))
    (otherwise nil)))

(defthm p4h-id-commit-reservation
  (implies (p4h-id-field-p field)
           (equal (h-row field key (h-commit st req plan))
                  (if (and (eq (h-get :op plan) :start)
                           (p4h-id-issued field key (h-get :args plan)))
                      t
                    (h-row field key st))))
  :hints (("Goal" :in-theory (enable h-commit h-save h-finish h-swap h-evict h-delete h-row))))

(defthm p4h-id-start-fresh
  (let ((plan (h-start st req now obs)))
    (implies (and (eq (h-get :op plan) :start)
                  (p4h-id-issued field key (h-get :args plan)))
             (not (h-row field key st))))
  :hints (("Goal" :use (p4h-id-start-data)))
  :rule-classes nil)

(defthm p4h-id-stage-reservation
  (implies (p4h-id-field-p field)
           (equal (h-row field key (h-stage st req now))
                  (h-row field key st)))
  :hints (("Goal" :use ((:instance h-stage-frame (name field)))
           :in-theory (enable h-row))))

(defthm p4h-id-controls-reservation
  (implies (p4h-id-field-p field)
           (and (equal (h-row field key (h-unlock st client now permit))
                       (h-row field key st))
                (equal (h-row field key (h-cancel st req now permit))
                       (h-row field key st))
                (equal (h-row field key (h-expire st req now))
                       (h-row field key st))
                (equal (h-row field key (h-revoke st client now permit))
                       (h-row field key st))
                (equal (h-row field key (h-retire st sid now)) (h-row field key st))))
  :hints (("Goal" :in-theory (enable h-unlock h-cancel h-expire h-finish h-delete h-revoke
                                    h-evict h-retire h-row))))
