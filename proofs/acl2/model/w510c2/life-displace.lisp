;; Optional displacement at the serialized login-finalize decision.
;; The existing decision performs factor settlement and admission checks.
(in-package "ACL2")
(include-book "life-end")

(defund c2-life-displacement-p (st req now old allow-replace)
  (declare (xargs :guard t))
  (let* ((client (h-get :client req))
         (run (h-pending st req))
         (new (h-get :sid run))
         (slot (h-current-id req))
         (companion (h-slot-id client (if (h-opaque req) "fido2" "opaque")))
         (previous (h-row :sessions old st))
         (remaining (h-drop old (h-get :sessions st))))
    (and (h-state-p st) (h-login req) (h-final req)
         (eq (h-get :mode req) :1fa)
         (c2-life-end-authority
          st (h-put :svc "end" (h-put :mode :2fa (h-put :sid old req))) now)
         (equal (h-get :task previous) "sign")
         (eq (h-get :phase previous) :first)
         (or (equal (h-get :task run) "2fa_update") (eq allow-replace t))
         new (not (equal old new))
         (h-row :used-ids old st) (h-row :used-ids new st)
         (h-no-authority slot remaining)
         (h-no-authority companion remaining))))

(defund c2-life-displacement-plan (st req now obs old allow-replace)
  (declare (xargs :guard t))
  (if (and (h-state-p st) (h-login req) (h-final req)
           (eq (h-get :mode req) :1fa)
           (equal (h-get :slot (h-row :sessions old st)) (h-current-id req)))
      (let* ((permitted (c2-life-displacement-p st req now old allow-replace))
             (snapshot (if permitted (h-delete :sessions old st) st))
             (plan (h-decide snapshot req now obs nil)))
        (if (eq (h-get :op plan) :finish)
            (if (and (not permitted) (h-get :session (h-get :args plan)))
                (h-stop (h-get :ledger (h-get :args plan)) (h-get :terminal (h-get :args plan)))
              plan)
          (h-refuse)))
    (h-refuse)))

(defund c2-life-displaced-p (st req now obs old allow-replace)
  (declare (xargs :guard t))
  (let ((plan (c2-life-displacement-plan st req now obs old allow-replace)))
    (and (c2-life-displacement-p st req now old allow-replace)
         (eq (h-get :op plan) :finish)
         (h-get :session (h-get :args plan)))))

(defund c2-life-displace (st req now obs old allow-replace)
  (declare (xargs :guard t))
  (let* ((plan (c2-life-displacement-plan st req now obs old allow-replace))
         (post (h-commit st req plan)))
    (if (c2-life-displaced-p st req now obs old allow-replace)
        (h-delete :sessions old post)
      post)))

(defthm c2-life-displace-state
  (implies (h-state-p st)
           (h-state-p (c2-life-displace st req now obs old allow-replace)))
  :hints (("Goal" :in-theory (enable c2-life-displace))))

(defthm c2-life-displacement-no-install
  (implies (c2-life-displaced-p st req now obs old allow-replace)
           (equal (h-get :slots (c2-life-displace st req now obs old allow-replace))
                  (h-get :slots st)))
  :hints (("Goal" :use ((:instance h-noninstallation
                                    (plan (c2-life-displacement-plan
                                           st req now obs old allow-replace))))
           :in-theory (enable c2-life-displace c2-life-displaced-p h-delete)))
  :rule-classes nil)

(defthm c2-life-displacement-effects
  (let* ((plan (c2-life-displacement-plan st req now obs old allow-replace))
         (new (h-get :sid (h-pending st req)))
         (post (c2-life-displace st req now obs old allow-replace)))
    (implies (and (h-state-p st)
                  (c2-life-displaced-p st req now obs old allow-replace))
             (and (not (equal old new))
                  (not (h-row :sessions old post))
                  (not (h-t-session-key post old))
                  (equal (h-row :sessions new post) (h-get :session (h-get :args plan)))
                  (equal (h-get :used-ids post) (h-get :used-ids st))
                  (equal (h-get :policy post) (h-get :policy (h-commit st req plan)))
                  (equal (h-get :challenges post) (h-get :challenges (h-commit st req plan)))
                  (implies (and old (not (h7-pending-sid old (h-get :runs st))))
                           (h7-spent-sid old post)))))
  :hints (("Goal" :in-theory
           (e/d (c2-life-displace c2-life-displaced-p c2-life-displacement-p
                                 h-commit h-finish h-login h-row h-delete h-state-p h7-spent-sid)
                (h-pending h-current-id g7-work j-s))))
  :rule-classes nil)

(defthm c2-life-displacement-matches
  (let* ((after (j-next q x now db))
         (new (h-get :sid (h-pending st req)))
         (post (c2-life-displace st req now obs old allow-replace)))
    (implies (and (h-state-p st)
                  (c2-life-displaced-p st req now obs old allow-replace)
                  (j-old q db) (c2-life-model-open-ready q x now db)
                  (equal (h-get :client req) (cadar q))
                  (equal (h-get :mech req) (if (g7-opaque q) "opaque" "fido2"))
                  (equal (eq allow-replace t) (if (nth 6 x) t nil))
                  (equal (equal (h-get :task (h-pending st req)) "2fa_update")
                         (eq (cadr (cadddr (car x))) :2fa_update)))
             (and (not (h-t-session-key post old))
                  (h-row :sessions new post)
                  (not (equal new old))
                  (not (equal (j-sid (j-old q db)) (j-sid (j-old q after))))
                  (j-past q (j-sid (j-old q db)) after)
                  (j-erasure (j-at q db) (j-at q after))
                  (equal (h-get :slots post) (h-get :slots st)))))
  :hints (("Goal" :use (c2-life-displacement-effects c2-life-displacement-no-install
                         c2-life-model-open-choice
                         (:instance j-no-transfer (modes *j-map*)))
           :in-theory (e/d (c2-life-displaced-p j-next)
                          (j-tag j-commit j-old j-erasure j-sid j-at j-past
                           h-pending h-commit))))
  :rule-classes nil)

(defthm c2-life-displacement-plan-ops
  (member-eq (h-get :op (c2-life-displacement-plan st req now obs old allow-replace))
             '(:deny :finish))
  :hints (("Goal" :in-theory (enable c2-life-displacement-plan)))
  :rule-classes nil)

(local
 (defthm c2-life-stop-plan
   (and (eq (h-get :op (h-refuse)) :deny)
        (eq (h-get :op (h-stop ledger terminal)) :finish)
        (not (h-get :session (h-get :args (h-stop ledger terminal)))))
   :hints (("Goal" :in-theory (enable h-stop h-get h-map)))))

(local
 (defthm c2-life-refused-finish
   (let ((plan (c2-life-displacement-plan st req now obs old allow-replace)))
     (implies (and (not (c2-life-displaced-p st req now obs old allow-replace))
                   (eq (h-get :op plan) :finish))
              (and (h-login req) (not (h-get :session (h-get :args plan))))))
   :hints (("Goal" :in-theory
            (e/d (c2-life-displaced-p c2-life-displacement-plan)
                 (h-pending h-refuse h-stop h-login h-final h-current-id))))))

(defthm c2-life-displacement-refusal-preserves-old
  (let ((post (c2-life-displace st req now obs old allow-replace)))
    (implies (not (c2-life-displaced-p st req now obs old allow-replace))
             (equal (h-row :sessions old post) (h-row :sessions old st))))
  :hints (("Goal" :use (c2-life-displacement-plan-ops c2-life-refused-finish)
           :in-theory (e/d (c2-life-displace h-commit h-finish h-row h-delete h-login)
                           (h-pending h-current-id c2-life-refused-finish))))
  :rule-classes nil)
