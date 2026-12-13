;; PI-7 (GOALS 294--298) and server-side final response (GOALS 222--226).
;; The logical commit removes authority before T uses the receipt's pre-state.
;; A7a and 30A supply transaction linearization; A6b supplies actual erasure.
(in-package "ACL2")
(include-book "../lifecycle/retire")
(include-book "../../handlers/atomic")

(local (in-theory (disable h-pending h-update h-final h-opaque h-login
                           h-current-id h-active-slot h-ledger h-stop)))

(defthm h7-failed-installation-no-admission
  (let ((plan (h-installation st req now obs)))
    (implies (eq (h-get :op plan) :finish)
             (and (not (h-get :session (h-get :args plan)))
                  (equal (h-get :body plan) *h-refusal*))))
  :hints (("Goal" :in-theory (enable h-installation h-stop))
          ("Subgoal *1/1" :in-theory (enable h-get h-map)))
  :rule-classes nil)

(local
 (defthm h7-start-no-finish
   (not (equal (h-get :op (h-start st req now obs)) :finish))
   :hints (("Goal" :in-theory (enable h-start)))))

(local
 (defthm h7-sign-no-finish
   (not (equal (h-get :op (h-sign st req now obs)) :finish))
   :hints (("Goal" :in-theory (enable h-sign)))))

(local
 (defthm h7-update-routed-disposition
   (let ((plan (h-decide st req now obs expected)))
     (implies (and (h-update req) (eq (h-get :op plan) :finish))
              (and (h-final req)
                   (equal plan (h-installation st req now obs))
                   (not (h-get :session (h-get :args plan)))
                   (equal (h-get :body plan) *h-refusal*))))
   :hints (("Goal" :cases ((h-final req))
            :in-theory (enable h-decide h-exchange h-update h-login)
            :use h7-failed-installation-no-admission))))

;; Purging a matching key cannot reveal a shadow row: transport checks
;; map uniqueness. Also handle a key that was already absent.
(local
 (defthm h7-assoc-purge-absent
   (implies (and (alistp rows) (not (assoc-equal key rows)))
            (not (assoc-equal key (h-purge slot rows))))
   :hints (("Goal" :induct (h-purge slot rows) :in-theory (enable h-purge)))))

(local
 (defthm h7-assoc-if-key-absent
   (implies (and (alistp rows) (not (member-equal key (strip-cars rows))))
            (not (assoc-equal key rows)))))

(defthm h7-get-purge-unique
   (let ((old (h-get key rows)))
     (implies (h-t-map-p rows)
              (equal (h-get key (h-purge slot rows))
                     (if (equal (h-get :slot old) slot) nil old))))
   :hints (("Goal" :induct (h-purge slot rows)
            :in-theory (enable h-purge h-t-map-p h-get h-map))))

(defthm h7-swap-removes-session
  (implies (and (h-t-map-p (h-get :sessions st))
                (equal (h-get :slot (h-row :sessions sid st)) (h-current-id req)))
           (not (h-row :sessions sid (h-swap st req args))))
  :hints (("Goal" :in-theory (enable h-swap h-evict h-row h-delete))))

(local
 (defthm h7-stage-session-table-unchanged-for-successful-install
   (let ((plan (h-decide (h-stage st req now) req now obs expected)))
     (implies (and (h-state-p st) (h-update req) (equal (h-get :op plan) :install))
              (equal (h-get :sessions (h-stage st req now))
                     (h-get :sessions st))))
   :hints (("Goal" :use ((:instance h-sole-installer (st (h-stage st req now)))
                          (:instance h-installation-predecessor (st (h-stage st req now))))
            :in-theory (enable h-stage h-expire h-pending h-finish h-delete h-current h-state-p h-row)))))

(local
 (defthm h7-update-install-session-slot
   (implies (and (h-update req)
                 (equal (h-get :op (h-decide st req now obs expected)) :install))
            (equal (h-get :slot (h-row :sessions (h-get :sid req) st))
                   (h-current-id req)))
   :hints (("Goal" :use (h-sole-installer h-installation-predecessor)
            :in-theory (enable h-update-authority)))))

(defthm h7-reply-uses-input-key
  (implies (and (eq (h-get :mode req) :2fa)
                (not (h-row :sessions (h-get :sid req) post)))
           (and (equal (h-t-response-key pre req obs)
                       (h-t-session-key pre (h-get :sid req)))
                (not (h-t-response-key post req obs))
                (not (h-send post req now obs body))))
  :hints (("Goal" :in-theory (enable h-t-response-key h-t-session-key h-t-live h-send h-get h-map)
           :do-not-induct t))
  :rule-classes nil)

(local
 (defthm h7-state-session-map
   (implies (h-state-p st) (alistp (h-get :sessions st)))
   :hints (("Goal" :in-theory (enable h-state-p)))))

(defthm h7-sign-decision-loses-session
  (implies (and (h-state-p st) (equal (h-get :op plan) :sign))
           (not (h-row :sessions (h-get :sid req) (h-commit st req plan))))
  :hints (("Goal" :in-theory (enable h-commit h-row h-delete))))

(defthm h7-update-failure-loses-session
  (let ((plan (h-decide st req now obs expected)))
    (implies (and (h-state-p st) (h-update req) (equal (h-get :op plan) :finish))
             (and (not (h-row :sessions (h-get :sid req) (h-commit st req plan)))
                  (equal (h-get :body plan) *h-refusal*))))
  :hints (("Goal" :use (h7-update-routed-disposition
                         (:instance h-settled (args (h-get :args (h-decide st req now obs expected)))))
           :in-theory (e/d (h-commit) (h7-update-routed-disposition))))
  :rule-classes nil)

(defthm h7-update-install-loses-session
  (let* ((before (h-stage st req now))
         (plan (h-decide before req now obs expected)))
    (implies (and (h-state-p st) (h-t-map-p (h-get :sessions st))
                  (h-update req) (equal (h-get :op plan) :install))
             (not (h-row :sessions (h-get :sid req) (h-commit before req plan)))))
  :hints (("Goal" :use (h7-stage-session-table-unchanged-for-successful-install
                         (:instance h7-update-install-session-slot (st (h-stage st req now)))
                         (:instance h7-swap-removes-session
                                    (st (h-stage st req now))
                                    (sid (h-get :sid req))
                                    (args (h-get :args (h-decide (h-stage st req now) req now obs expected)))))
           :in-theory (e/d (h-commit) (h7-stage-session-table-unchanged-for-successful-install
                                       h7-update-install-session-slot h7-swap-removes-session))))
  :rule-classes nil)

(local
 (defthm h7-decoded-direct-session-map
   (let ((req (h-read st wire now obs)))
     (implies (and (consp req) (equal (h-get :mode req) :2fa))
              (h-t-map-p (h-get :sessions st))))
   :hints (("Goal" :use (h-read-projections h-read-candidate)))))

(local
 (defthm h7-terminating-commit
   (let* ((before (h-stage st req now))
          (plan (h-decide before req now obs expected))
          (op (h-get :op plan)))
     (implies (and (h-state-p st) (h-t-map-p (h-get :sessions st))
                   (or (eq op :sign)
                       (and (h-update req) (member-eq op '(:finish :install)))))
              (not (h-row :sessions (h-get :sid req) (h-commit before req plan)))))
   :hints (("Goal" :use (h7-update-install-loses-session
                         (:instance h7-update-failure-loses-session (st (h-stage st req now))))))))

;; Sign, matched failed update, and successful update all commit their
;; state effects even if T can only return a diagnostic. When T sends
;; bytes it uses the one input snapshot available during this call.
(defthm h7-handle-final-reply
  (let* ((req (h-read st wire now obs))
         (before (h-stage st req now))
         (plan (h-decide before req now obs expected))
         (op (h-get :op plan))
         (out (h-handle-as st wire now obs expected))
         (sid (h-get :sid req)))
    (implies (and (r-enter st req now)
                  (eq (h-get :mode req) :2fa)
                  (or (eq op :sign)
                      (and (h-update req) (member-eq op '(:finish :install)))))
             (and (equal (car out) (h-commit before req plan))
                  (not (h-row :sessions sid (car out)))
                  (equal (cadr out) (h-reply st req now obs plan))
                  (equal (h-t-response-key st req obs) (h-t-session-key st sid))
                  (not (h-t-response-key (car out) req obs))
                  (not (h-send (car out) req now obs (h-get :body plan)))
                  (implies (stringp (cadr out))
                           (equal (cadr out) (h-send st req now obs (h-get :body plan)))))))
  :hints (("Goal" :use (h-post-s1
                         (:instance h7-terminating-commit (req (h-read st wire now obs)))
                         (:instance h7-reply-uses-input-key (pre st) (post (car (h-handle-as st wire now obs expected)))
                                    (req (h-read st wire now obs))
                                    (body (h-get :body (h-decide (h-stage st (h-read st wire now obs) now)
                                                                 (h-read st wire now obs) now obs expected))))
                         (:instance h-reply-boundary (req (h-read st wire now obs))
                                    (plan (h-decide (h-stage st (h-read st wire now obs) now)
                                                    (h-read st wire now obs) now obs expected))))
           :in-theory (e/d (r-enter) (h7-terminating-commit))))
  :rule-classes nil)
