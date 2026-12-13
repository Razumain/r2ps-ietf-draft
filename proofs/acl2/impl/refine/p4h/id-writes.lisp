; PI-5 and G7: exact :runs lookup effects of the handler writers.
(in-package "ACL2")
(include-book "../../handlers/maintenance")
(include-book "../../handlers/atomic")

(local (in-theory (disable h-pending h-current-id h-run-key h-read h-login
                           h-update h-final h-opaque h-state-p)))

(defthm p4h-id-delete-other
  (implies (not (equal field removed-field))
           (equal (h-get field (h-delete removed-field key st)) (h-get field st)))
  :hints (("Goal" :in-theory (enable h-delete))))

(defthm p4h-id-delete-other-row
  (implies (not (equal field removed-field))
           (equal (h-row field index (h-delete removed-field key st))
                  (h-row field index st)))
  :hints (("Goal" :in-theory (enable h-row))))

(defthm p4h-id-put-other-row
  (implies (not (equal field updated-field))
           (equal (h-row field index (h-put updated-field value st))
                  (h-row field index st)))
  :hints (("Goal" :in-theory (enable h-row))))

(defthm p4h-id-delete-row
  (implies (alistp (h-get field st))
           (equal (h-row field key (h-delete field removed st))
                  (if (equal key removed) nil (h-row field key st))))
  :hints (("Goal" :in-theory (enable h-delete h-row))))

(defun p4h-id-map-p (rows)
  (and (alistp rows) (no-duplicatesp-equal (strip-cars rows))))

(defthm p4h-id-drop-keys
  (implies (member-equal id (strip-cars (h-drop key rows)))
           (and (not (equal id key)) (member-equal id (strip-cars rows))))
  :hints (("Goal" :induct (h-drop key rows) :in-theory (enable h-drop))))

(defthm p4h-id-drop-map
  (implies (p4h-id-map-p rows)
           (p4h-id-map-p (h-drop key rows)))
  :hints (("Goal" :induct (h-drop key rows) :in-theory (enable h-drop))))

(defthm p4h-id-put-map
  (implies (p4h-id-map-p rows)
           (p4h-id-map-p (h-put key value rows)))
  :hints (("Goal" :in-theory (e/d (h-put h-map) (p4h-id-drop-map))
           :use (p4h-id-drop-map (:instance p4h-id-drop-keys (id key))))))

(defthm p4h-id-purge-keys
  (implies (member-equal key (strip-cars (h-purge slot rows)))
           (member-equal key (strip-cars rows)))
  :hints (("Goal" :induct (h-purge slot rows) :in-theory (enable h-purge))))

(defthm p4h-id-purge-map
  (implies (p4h-id-map-p rows)
           (p4h-id-map-p (h-purge slot rows)))
  :hints (("Goal" :induct (h-purge slot rows) :in-theory (enable h-purge))))

(defthm p4h-id-absent-lookup
  (implies (not (member-equal key (strip-cars rows)))
           (equal (h-get key rows) nil))
  :hints (("Goal" :induct (strip-cars rows) :in-theory (enable h-get h-map))))

(local
 (defthm p4h-id-get-cons
   (implies (alistp rest)
            (equal (h-get key (cons (cons tag value) rest))
                   (if (equal key tag) value (h-get key rest))))
   :hints (("Goal" :in-theory (enable h-get h-map)))))

(defthm p4h-id-purge-lookup
  (implies (p4h-id-map-p rows)
           (equal (h-get key (h-purge slot rows))
                  (if (equal (h-get :slot (h-get key rows)) slot)
                      nil
                    (h-get key rows))))
  :hints (("Goal" :induct (h-purge slot rows)
           :in-theory (enable h-purge))))

(defthm p4h-id-map-alist
  (implies (p4h-id-map-p rows) (alistp rows))
  :rule-classes (:rewrite :forward-chaining))

(local (in-theory (disable p4h-id-map-p)))

(defthm p4h-id-evict-table
  (equal (h-get :runs (h-evict slot st))
         (h-purge slot (h-get :runs st)))
  :hints (("Goal" :in-theory (enable h-evict))))

(defthm p4h-id-evict-run
  (implies (p4h-id-map-p (h-get :runs st))
           (equal (h-row :runs key (h-evict slot st))
                  (let ((run (h-row :runs key st)))
                    (if (equal (h-get :slot run) slot) nil run))))
  :hints (("Goal" :in-theory (enable h-row h-evict))))

(defthm p4h-id-pending-lookup
  (equal (h-pending st req) (h-row :runs (h-run-key req) st))
  :hints (("Goal" :in-theory (enable h-pending))))

(defthm p4h-id-save-run
  (equal (h-row :runs key (h-save st req run))
         (if (equal key (h-run-key req)) run (h-row :runs key st)))
  :hints (("Goal" :in-theory (enable h-save))))

(defthm p4h-id-finish-run
  (implies (alistp (h-get :runs st))
           (equal (h-row :runs key (h-finish st req args))
                  (if (equal key (h-run-key req)) nil (h-row :runs key st))))
  :hints (("Goal" :in-theory (enable h-finish))))

(defthm p4h-id-install-run
  (implies (p4h-id-map-p (h-get :runs st))
           (equal (h-row :runs key (h-swap st req record))
                  (let ((run (h-row :runs key st)))
                    (if (equal (h-get :slot run) (h-current-id req)) nil run))))
  :hints (("Goal" :in-theory (enable h-swap))))

(defthm p4h-id-commit-run
  (implies (p4h-id-map-p (h-get :runs st))
           (equal (h-row :runs key (h-commit st req plan))
                  (let ((run (h-row :runs key st)))
                    (case (h-get :op plan)
                      (:start (if (equal key (h-run-key req))
                                  (h-get :args plan) run))
                      (:finish (if (equal key (h-run-key req)) nil run))
                      (:install (if (equal (h-get :slot run) (h-current-id req))
                                    nil run))
                      (otherwise run)))))
  :hints (("Goal" :in-theory (enable h-commit h-delete))))

(defthm p4h-id-expire-run
  (implies (alistp (h-get :runs st))
           (equal (h-row :runs key (h-expire st req now))
                  (let* ((run (h-pending st req)) (end (h-get :expires run))
                         (charged (and (h-login req) (h-opaque req))))
                    (if (and (equal key (h-run-key req)) run
                             (natp now) (natp end) (<= end now)
                             (or (not charged)
                                 (h-account :expire (h-ledger st req) (h-get :params st))))
                        nil
                      (h-row :runs key st)))))
  :hints (("Goal" :in-theory (enable h-expire h-run-key h-current-id h-ledger
                                    h-run-id h-slot-id))))

(defthm p4h-id-cancel-run
  (equal (h-row :runs key (h-cancel st req now permit))
         (let ((run (h-pending st req)))
           (if (and run (h-local-scope st (h-get :client req) :cancel
                                        (list (h-run-key req) (h-get :id run)) now permit))
               (h-row :runs key (h-expire st req (h-get :expires run)))
             (h-row :runs key st))))
  :hints (("Goal" :in-theory (enable h-cancel))))

(defthm p4h-id-revoke-run
  (implies (p4h-id-map-p (h-get :runs st))
           (equal (h-row :runs key (h-revoke st client now permit))
                  (let ((run (h-row :runs key st)))
                    (if (and (h-local-scope st client :revoke nil now permit)
                             (member-equal (h-get :slot run)
                                           (list (h-slot-id client "opaque")
                                                 (h-slot-id client "fido2"))))
                        nil
                      run))))
  :hints (("Goal" :in-theory (enable h-revoke))))

(defthm p4h-id-controls-frame-runs
  (and (equal (h-get :runs (h-unlock st client now permit)) (h-get :runs st))
       (equal (h-get :runs (h-retire st sid now)) (h-get :runs st)))
  :hints (("Goal" :in-theory (enable h-unlock h-retire h-delete))))
