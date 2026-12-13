; Link the independent L3 store read to the L1 selected cell. The
; ordinal is supplied by the history. The identifier comes from :gen.
(in-package "ACL2")
(include-book "ga-history")
(include-book "ga-handler-run")
(include-book "../../impl/refine/install-transfer")

(defun ga-row-pending (row)
  (h-pending (h-get :before row) (h-get :req row)))
(defun ga-row-plan (row g)
  (let* ((st (h-get :before row)) (req (h-get :req row))
         (run (ga-row-pending row)))
    (g7-plan (r7-branch st req) (r7-target st req) g
             (h-get :id run) (h-get :expires run))))
(defun ga-row-store (row g) (cadddr (r7-store-view row g)))
(defun ga-row-value (row) (h-get :value (h-get :args (h-get :plan row))))

(local (in-theory (disable h-pending h-get h-row h-opaque g7-change g7-observed-write
                          g7-write g7-step g7-spent g7-work g7-token g7-authority
                          ga-bound ga-scope ga-store-recordp ga-fresh ga-issue
                          r7-record ga-cell-id ga-cell-value)))
(defthm ga-row-projections
  (let* ((p (ga-row-plan row g)) (id (h-get :new-gen (ga-row-pending row)))
         (stored (ga-row-store row g)) (v (r7-view row g)))
    (implies (and (r7-cut row g) (h-opaque (h-get :req row)))
             (and (g7-opaque (g7-target p)) id (ga-row-value row)
                  (equal stored (r7-record (g7-target p) (+ 1 (g7-old p))
                                           id (ga-row-value row)))
                  (equal stored (g7-record (g7-step (car v) (cadr v) (caddr v) (cadddr v)))))))
  :hints (("Goal"
           :use (r7-byte-install r7-model-projection r7-cut-shape)
           :in-theory (e/d (r7-shape r7-target g7-write g7-opaque g7-target g7-old g7-plan)
                           (g7-slotp g7-before g7-g g7-record h-update h-slot))))
  :rule-classes nil)

(defthm ga-concrete-selection
  (let* ((p (ga-row-plan row g)) (stored (ga-row-store row g))
         (id (h-get :new-gen (ga-row-pending row))))
    (implies (and (r7-cut row g) (h-opaque (h-get :req row))
                  (ga-bound p id issued))
             (and (ga-store-recordp p stored issued)
                  (equal (ga-cell-id stored) id)
                  (equal (ga-cell-value stored) (ga-row-value row)))))
  :hints (("Goal" :use (ga-row-projections
                         (:instance ga-canonical-cell (p (ga-row-plan row g))
                           (id (h-get :new-gen (ga-row-pending row)))
                           (value (ga-row-value row))))
           :in-theory (e/d (ga-cell-id ga-cell-value r7-record)
                           (ga-row-pending ga-row-value ga-row-store ga-row-plan))))
  :rule-classes nil)

; The one-entry projection of an actual saved first round suffices for
; a single cut. GA-CONCRETE-SELECTION also works for a longer issue table.
; Neither the offer's id nor the installed id comes from :install.
(defthm ga-first-round-to-independent-store
  (let* ((offer (h-first-result req now obs))
         (start (h-start st req now obs))
         (saved (h-commit st req start))
         (p (ga-row-plan row g))
         (id (h-get :new-gen offer))
         (stored (ga-row-store row g)))
    (implies (and (h-opaque req) (not (h-login req))
                  (eq (h-get :op start) :start)
                  (r7-cut row g) (h-opaque (h-get :req row))
                  (equal (ga-row-pending row) (h-pending saved req)))
             (and (not (h-row :used-gens id st))
                  (equal (h-row :used-gens id saved) t)
                  (equal (g7-run p) (h-get :id offer))
                  (equal (ga-cell-id stored) id)
                  (equal (ga-cell-value stored) (ga-row-value row))
                  (ga-store-recordp p stored (ga-issue p id nil)))))
  :hints (("Goal"
           :use (ga-handler-start-saves-offer-identifier ga-row-projections
                 (:instance ga-concrete-selection
                   (issued (ga-issue (ga-row-plan row g)
                            (h-get :new-gen (h-first-result req now obs)) nil)))
                 (:instance ga-fresh-issue-bound (issued nil) (p (ga-row-plan row g))
                   (id (h-get :new-gen (h-first-result req now obs)))))
           :in-theory (e/d (ga-fresh g7-run g7-plan)
                           (ga-row-pending ga-row-value ga-row-store h-login))))
  :rule-classes nil)


; A represented handler installation passes the refined input check on
; the same command that the concrete L1 transition actually installs.
(defthm ga-row-checked-command
  (let* ((v (r7-view row g)) (q (car v)) (e (cadr v))
         (p (ga-row-plan row g)) (stored (ga-row-store row g)))
    (implies (and (r7-cut row g) (h-opaque (h-get :req row))
                  (ga-store-recordp p stored issued))
             (and (equal (cadddr e) p)
                  (equal (g7-content e) stored)
                  (equal (ga-input q e next issued) e)
                  (g7-authorized q (ga-input q e next issued) (caddr v) (cadddr v)))))
  :hints (("Goal"
           :use (ga-row-projections r7-byte-install
                 (:instance g7-commit-state (q (car (r7-view row g)))
                   (e (cadr (r7-view row g))) (now (caddr (r7-view row g)))
                   (s (cadddr (r7-view row g)))))
           :in-theory (e/d (r7-view r7-command ga-input g7-content)
                           (ga-row-store g7-plan r7-auth r7-before g7-check g7-record))))
  :rule-classes nil)
