;; G2/G9 and L620. Read the actual byte-handler row and its own commit.
(in-package "ACL2")
(include-book "../../impl/refine/route-factor")
(include-book "roles")
(include-book "decisions")

;; The two-entry L1 service map is fixed. Other handlers remain in the
;; larger r9 path. Entering a handler alone need not lead to acceptance.
(defthm sb-handler-read
  (let* ((st (h-get :pre row)) (req (h-get :req row))
         (wire (h-get :wire row)) (now (h-get :now row)) (obs (h-get :obs row))
         (svc (r9-service req)))
    (implies (and (r9-go row) svc)
      (and (equal (h-read st wire now obs) req) (r9-verified row)
           (equal (h-get :svc req) (wp-get "type" (wp-payload (r9-inner-bytes row))))
           (equal (h-get :mode obs) (sp-required svc))
           (equal (r9-sp row) (sp-handler svc)) (r9-sp row)
           (not (h-replay-error st req now)))))
  :hints (("Goal" :use (r9-entered r9-opened r9-g2)
           :in-theory (disable sp-required sp-handler)))
  :rule-classes nil)

;; Observe the dispatch field independently of the observer's decision.
(defthm sb-dispatch-read
  (let* ((st (h-get :pre row)) (obs (h-get :obs row))
         (req (h-read st (h-get :wire row) (h-get :now row) obs))
         (inner (r9-inner-bytes row)))
    (implies (and (r-real row) (r9-changed row))
      (and (equal (wp-get "type" (wp-payload inner)) "private")
           (equal (h-get :mode obs) :2fa)
           (equal (wp-get "jwe_hash" (wp-payload inner)) (ci-bind-exec (h-get :wire row)))
           (ci-verify-inner (h-t-profile st obs) :csk (r9-csk st obs) inner)
           (equal (r9-sp row) :sign-handler)
           (h-session-ok (h-get :before row) req (h-get :now row))
           (implies (and id (r9-bind row cfg))
                    (equal (nth 6 (r9-receipt row id cfg nil))
                           (list :dispatch id (h-get :version st) :sign))))))
  :hints (("Goal" :use (r9-dispatch-go r9-g2-dispatch r9-service-receipt r9-entered r9-opened)
           :in-theory (enable r9-verified)))
  :rule-classes nil)

(local
 (defthm sb-install-cell
   (equal (h-row :slots i (h-put :install info (h-store :slots i v st))) v)
   :hints (("Goal" :in-theory (enable h-row h-store)))))

;; The same invocation supplies the successful provider input and the
;; actual new session or credential cell. Explicitly classify the commit.
(defthm sb-final-writes
  (let* ((st (h-get :pre row)) (obs (h-get :obs row)) (now (h-get :now row))
         (req (h-get :req row)) (p (h-get :provider obs)) (plan (h-get :plan row))
         (run (h-pending (h-get :before row) req)) (post (h-get :post row)))
    (implies (r9-completion row)
      (and (equal req (h-read st (h-get :wire row) now obs))
           (r9-verified row) (h-final req)
           (equal (h-get :wire p) (h-get :wire row))
           (equal (h-get :now p) now) (equal (h-get :valid p) t)
           (equal (h-get :id run) (h-get :id p))
           (implies (and (h-login req) (eq (h-get :op plan) :finish))
                    (and (r9-admitted plan)
                         (equal (h-row :sessions (h-get :sid run) post)
                                (r9-admitted plan))))
           (implies (not (h-login req))
                    (equal (h-row :slots (h-current-id req) post)
                           (h-slot (h-get :new-gen run)
                                   (h-validated (h-get :before row) req p)))))))
  :hints (("Goal" :use (r9-entered r9-opened r9-completion-provenance r9-checked-factor r-real-commit)
           :in-theory (e/d (r9-completion r9-go r9-admitted h-commit h-finish h-swap)
                           (h-login h-pending h-store h-slot h-validated h-current-id))))
  :rule-classes nil)

(defthm sb-row-role-log
  (let* ((p (r9-p row id)) (tail (r9-factor-items row id cfg evidence))
         (rec (r9-receipt row id cfg tail)))
    (implies (and (r9-completion row) id (r9-bind row cfg)
                  (r9-factor-map row cfg) (r9-profile-evidence row evidence))
             (and (equal (nth 5 rec) (g9-prepare (g9-required p) p cfg))
                  (equal (nth 5 rec) (append (r9-observed row id cfg) tail)))))
  :hints (("Goal" :use (r9-complete-receipt
                         (:instance g9-no-downgrade
                            (p (r9-p row id)) (outer (h-get :wire row))
                            (inner (r9-inner-bytes row))
                            (rows (append (r9-observed row id cfg)
                                          (r9-factor-items row id cfg evidence)))))
           :in-theory (e/d (r9-receipt g9-receipt) (g9-prepare))))
  :rule-classes nil)
