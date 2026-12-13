; G7, GOALS L808, L816 and L824: the server-state continuation path.
(in-package "ACL2")
(include-book "../../impl/handlers/atomic")

(local (in-theory (disable h-row h-get h-pending h-active-slot h-current-id
                           h-save h-provider h-validated h-install-authority)))

(local
 (defthm ga-handler-get-cons-cell
   (implies (alistp rest)
            (equal (h-get key (cons (cons tag value) rest))
                   (if (equal key tag) value (h-get key rest))))
   :hints (("Goal" :in-theory (enable h-get h-map)))))

(local
 (defthm ga-handler-run-data-projections
   (implies (and (h-opaque req) (not (h-login req)))
            (let ((run (h-run-data st req now p)))
              (and (equal (h-get :id run) (h-get :id p))
                   (equal (h-get :new-gen run) (h-get :new-gen p))
                   (equal (h-get :continuation run) (h-get :continuation p)))))
   :hints (("Goal" :in-theory (e/d (h-run-data)
                                  (h-opaque h-login h-update))))))

(local
 (defthm ga-handler-new-run-projections
   (implies (and (h-opaque req) (not (h-login req)))
            (let ((run (h-new-run st req now p nil)))
              (and (equal (h-get :id run) (h-get :id p))
                   (equal (h-get :new-gen run) (h-get :new-gen p))
                   (equal (h-get :continuation run) (h-get :continuation p)))))
   :hints (("Goal" :in-theory (enable h-new-run)))))

; Project the provider's proposed identifier and run through the actual
; start plan, then check the reserved state independently.
(defthm ga-handler-start-saves-offer-identifier
  (let* ((p (h-first-result req now obs))
         (plan (h-start st req now obs))
         (post (h-commit st req plan)))
    (implies (and (h-opaque req) (not (h-login req)) (eq (h-get :op plan) :start))
             (let* ((id (h-get :new-gen p)) (run (h-pending post req)))
               (and (h-first-ok st req p)
                    (h-generation id)
                    (not (h-row :used-gens id st))
                    (equal (h-get :continuation run) (h-get :continuation p))
                    (equal (h-get :id run) (h-get :id p))
                    (equal (h-get :new-gen run) id)
                    (equal (h-row :used-gens id post) t)
                    (equal (h-row :used-runs (h-get :id p) post) t)))))
  :hints (("Goal"
           :use ((:instance h-first-unique (p (h-first-result req now obs)))
                 (:instance h-run-reserved
                   (run (h-new-run st req now (h-first-result req now obs) nil))))
           :in-theory (enable h-start h-commit)))
  :rule-classes nil)

; Freshness is checked before accepting a new offer, including against
; an earlier offer that was saved before either record was installed.
(defthm ga-handler-rejects-reused-offer-identifier
  (let* ((offer (h-first-result req now obs))
         (plan (h-start st req now obs))
         (post (h-commit st req plan)))
    (implies (and (h-opaque req) (not (h-login req))
                  (eq (h-get :op plan) :start)
                  (not (h-login next-req))
                  (equal (h-get :new-gen next-provider) (h-get :new-gen offer)))
             (not (h-first-ok post next-req next-provider))))
  :hints (("Goal" :use (ga-handler-start-saves-offer-identifier
                       (:instance h-first-unique
                         (st (h-commit st req (h-start st req now obs)))
                         (req next-req) (p next-provider)))))
  :rule-classes nil)

; At install, the checked provider run and echoed continuation are tied
; to the pending entry. The actual store cell contains that entry's ID.
(defthm ga-handler-install-keeps-pending-offer-identifier
  (let* ((run (h-pending st req))
         (p (h-provider req now obs :record))
         (plan (h-installation st req now obs))
         (post (h-commit st req plan))
         (slot (h-row :slots (h-current-id req) post)))
    (implies (and (h-opaque req) (eq (h-get :op plan) :install))
             (and (equal (h-get :id p) (h-get :id run))
                  (equal (h-get :continuation p) (h-get :continuation run))
                  (equal (wp-get "continuation" (h-pdata req)) (h-get :continuation run))
                  (equal slot (h-slot (h-get :new-gen run) (h-validated st req p))))))
  :hints (("Goal" :use (h-installation-preconditions
                       (:instance h-atomic-write
                         (record (h-get :args (h-installation st req now obs))) (other nil)))
           :in-theory (enable h-record-match h-commit)))
  :rule-classes nil)

; The final stage resolves the saved entry from the first stage. S2/S3
; decisions and final-record validation still run at the final snapshot.
(defthm ga-handler-install-keeps-issued-run-identifier
  (let* ((offer (h-first-result first-req first-now first-obs))
         (start (h-start start-state first-req first-now first-obs))
         (saved (h-commit start-state first-req start))
         (final (h-decide final-state final-req final-now final-obs expected))
         (post (h-commit final-state final-req final))
         (receipt (h-provider final-req final-now final-obs :record)))
    (implies (and (h-opaque first-req) (not (h-login first-req))
                  (eq (h-get :op start) :start)
                  (h-opaque final-req) (eq (h-get :op final) :install)
                  (equal (h-pending final-state final-req)
                         (h-pending saved first-req)))
             (and (equal (h-get :id receipt) (h-get :id offer))
                  (equal (h-get :continuation receipt) (h-get :continuation offer))
                  (equal (h-row :slots (h-current-id final-req) post)
                         (h-slot (h-get :new-gen offer)
                                 (h-validated final-state final-req receipt))))))
  :hints (("Goal"
           :use ((:instance ga-handler-start-saves-offer-identifier
                   (st start-state) (req first-req) (now first-now) (obs first-obs))
                 (:instance h-sole-installer
                   (st final-state) (req final-req) (now final-now) (obs final-obs))
                 (:instance ga-handler-install-keeps-pending-offer-identifier
                   (st final-state) (req final-req) (now final-now) (obs final-obs)))
           :in-theory (disable h-login h-opaque h-generation)))
  :rule-classes nil)
