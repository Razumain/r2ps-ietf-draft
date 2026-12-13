;; PI-6. A decision is data. The only state writer after S1 is h-commit.
;; Keep the old snapshot available to T within the same evaluation only.
(in-package "ACL2")
(include-book "state")
(include-book "accounting")

(defund h-init (ctx sek-id sek ssk-id ssk client csk-id csk cak-id cak record gen params)
  (declare (xargs :guard t))
  (let* ((key (h-slot-id client "opaque"))
         (reg (h-registration csk-id csk cak-id cak))
         (slot (and record (h-generation gen) (h-slot gen record))))
    (list (cons :ctx ctx) (cons :version 1) (cons :window 60) (cons :skew 5)
          (cons :ttl 45) (cons :params params)
          (cons :sek-id sek-id) (cons :sek sek) (cons :ssk-id ssk-id) (cons :ssk ssk)
          (cons :regs (list (cons client reg)))
          (cons :slots (and slot (list (cons key slot))))
          (cons :used-gens (and slot (list (cons gen t))))
          (cons :policy (list (cons key (h-zero)))))))

(defun h-purge (slot rows)
  (declare (xargs :guard t))
  (if (atom rows) nil
    (if (and (consp (car rows)) (not (equal (h-get :slot (cdar rows)) slot)))
        (cons (car rows) (h-purge slot (cdr rows)))
      (h-purge slot (cdr rows)))))

(defthm h-purge-type (alistp (h-purge slot rows)))

(defun h-no-authority (slot rows)
  (declare (xargs :guard t))
  (if (atom rows) t
    (and (consp (car rows)) (not (equal (h-get :slot (cdar rows)) slot))
         (h-no-authority slot (cdr rows)))))

(defthm h-purge-removes-authority
  (h-no-authority slot (h-purge slot rows)))

(in-theory (disable h-purge h-no-authority))

(defund h-evict (slot st)
  (declare (xargs :guard t))
  (h-put :sessions (h-purge slot (h-get :sessions st))
    (h-put :runs (h-purge slot (h-get :runs st))
      (h-put :challenges (h-purge slot (h-get :challenges st)) st))))

(defthm h-state-evict
  (implies (h-state-p st) (h-state-p (h-evict slot st)))
  :hints (("Goal" :in-theory (enable h-evict))))

(defun h-current-id (req)
  (declare (xargs :guard t))
  (h-slot-id (h-get :client req) (h-get :mech req)))

(defun h-run-key (req)
  (declare (xargs :guard t))
  (h-run-id (h-get :client req) (h-get :mech req) (h-get :svc req)))

(defun h-pending (st req)
  (declare (xargs :guard t))
  (h-row :runs (h-run-key req) st))

(defund h-save (st req run)
  (declare (xargs :guard t))
  (let* ((id (h-get :id run)) (slot (h-current-id req))
         (sid (h-get :sid run)) (gen (h-get :new-gen run))
         (ledger (h-get :ledger run))
         (s1 (h-store :used-runs id t st))
         (s2 (if sid (h-store :used-ids sid t s1) s1))
         (s3 (if gen (h-store :used-gens gen t s2) s2))
         (s4 (if ledger (h-store :policy slot ledger s3) s3))
         (s5 (if (h-get :challenge run)
                 (h-store :challenges id
                          (list (cons :slot slot) (cons :status :live)
                                (cons :expires (h-get :expires run))) s4) s4))
         (s6 (if (equal (h-get :svc req) "2fa_update")
                 (h-store :sessions (h-get :sid req)
                          (h-put :phase :final (h-row :sessions (h-get :sid req) st))
                          s5) s5)))
    (h-store :runs (h-run-key req) run s6)))

(defthm h-state-save
  (implies (h-state-p st) (h-state-p (h-save st req run)))
  :hints (("Goal" :in-theory (enable h-save))))

;; Closing a matched run may settle a charge, consume a challenge, retire
;; a terminal update or admit a session. An admission refusal has no session.
(defund h-finish (st req args)
  (declare (xargs :guard t))
  (let* ((run (h-pending st req)) (id (h-get :id run))
         (session (h-get :session args)) (ledger (h-get :ledger args))
         (terminal (h-get :terminal args))
         (s1 (h-delete :runs (h-run-key req) st))
         (s2 (if ledger (h-store :policy (h-current-id req) ledger s1) s1))
         (s3 (if terminal
                 (h-store :challenges id
                          (h-put :status terminal (h-row :challenges id st)) s2) s2))
         (s4 (if (equal (h-get :svc req) "2fa_update")
                 (h-delete :sessions (h-get :sid req) s3) s3)))
    (if session (h-store :sessions (h-get :sid run) session s4) s4)))

(defthm h-state-finish
  (implies (h-state-p st) (h-state-p (h-finish st req args)))
  :hints (("Goal" :in-theory (enable h-finish))))

;; Expected predecessor, generation allocation and authority are checked
;; again before the only credential write. No intermediate state escapes.
(defund h-swap (st req record)
  (declare (xargs :guard t))
  (let* ((slot (h-current-id req)) (run (h-pending st req))
         (gen (h-get :new-gen run)) (old (h-get :gen run))
         (grant (h-get :grant record))
         (value (h-get :value record))
         (s1 (h-evict slot st))
         (s2 (if grant (h-store :spent grant t (h-delete :grants grant s1)) s1))
         (s3 (h-store :policy slot (h-zero) s2))
         (s4 (h-store :slots slot (h-slot gen value) s3)))
    (h-put :install
           (list (h-get :client req) (h-get :mech req) old gen value) s4)))

(defthm h-state-swap
  (implies (h-state-p st) (h-state-p (h-swap st req record)))
  :hints (("Goal" :in-theory (enable h-swap))))

(defthm h-atomic-write
  (let* ((slot (h-current-id req)) (run (h-pending st req))
         (gen (h-get :new-gen run)) (value (h-get :value record))
         (post (h-swap st req record)))
    (and (equal (h-row :slots slot post) (h-slot gen value))
         (equal (h-get :install post)
                (list (h-get :client req) (h-get :mech req) (h-get :gen run) gen value))
         (equal (h-row :policy slot post) (h-zero))
         (h-no-authority slot (h-get :sessions post))
         (h-no-authority slot (h-get :runs post))
         (h-no-authority slot (h-get :challenges post))
         (implies (h-get :grant record)
                  (equal (h-row :spent (h-get :grant record) post) t))
         (implies (not (equal other slot))
                  (equal (h-row :slots other post) (h-row :slots other st)))))
  :hints (("Goal" :in-theory (enable h-swap h-evict h-row h-delete)))
  :rule-classes nil)

;; Internal decision. BODY is either response data JSON or a diagnostic.
(defun h-plan (op args body)
  (declare (xargs :guard t))
  (list (cons :op op) (cons :args args) (cons :body body)))

(defun h-deny (why)
  (declare (xargs :guard t))
  (h-plan :deny nil why))

(defconst *h-refusal* "{\"success\":false}")
(defun h-refuse ()
  (declare (xargs :guard t))
  (h-deny *h-refusal*))

(defund h-commit (st req plan)
  (declare (xargs :guard t))
  (let ((args (h-get :args plan)))
    (case (h-get :op plan)
      (:start (h-save st req args))
      (:finish (h-finish st req args))
      (:install (h-swap st req args))
      (:sign (h-put :dispatch args (h-delete :sessions (h-get :sid req) st)))
      (otherwise st))))

(defthm h-state-commit
  (implies (h-state-p st) (h-state-p (h-commit st req plan)))
  :hints (("Goal" :in-theory (enable h-commit))))

(defthm h-noninstallation
  (implies (not (equal (h-get :op plan) :install))
           (and (equal (h-get :slots (h-commit st req plan)) (h-get :slots st))
                (equal (h-get :spent (h-commit st req plan)) (h-get :spent st))))
  :hints (("Goal" :in-theory (enable h-commit h-save h-finish h-delete)))
  :rule-classes nil)
