;; The h-swap branch invalidates prior sessions for an actual 1FA
;; replacement as well as a 2FA update.
(in-package "ACL2")
(include-book "end-loss")

(local
 (defthm h7-replacement-expiry-args
   (not (h-get :session (list (cons :ledger ledger) (cons :terminal terminal))))
   :hints (("Goal" :in-theory (enable h-get h-map)))))

(local
 (defthm h7-stage-keeps-sessions-when-not-update
   (implies (not (h-update req))
            (equal (h-get :sessions (h-stage st req now)) (h-get :sessions st)))
   :hints (("Goal" :in-theory (enable h-stage h-expire h-finish h-delete)))))

(defthm h7-byte-replacement-removes-target
  (let* ((req (h-read st wire now obs))
         (staged (h-stage st req now))
         (post (car (h-handle-as st wire now obs expected))))
    (implies (and (not (equal (h-get :slots post) (h-get :slots st)))
                  (h-t-map-p (h-get :sessions staged))
                  (equal (h-get :slot (h-row :sessions sid staged)) (h-current-id req)))
             (and (not (h-row :sessions sid post))
                  (not (h-t-session-key post sid)))))
  :hints (("Goal" :use (h-byte-install
                         (:instance h7-swap-removes-session
                                    (st (h-stage st (h-read st wire now obs) now))
                                    (req (h-read st wire now obs))
                                    (args (h-get :args
                                                 (h-decide (h-stage st (h-read st wire now obs) now)
                                                           (h-read st wire now obs) now obs expected)))))
           :in-theory (disable h7-swap-removes-session h-current-id)))
  :rule-classes nil)

(defthm h7-byte-1fa-replacement-removes-target
  (let* ((req (h-read st wire now obs))
         (post (car (h-handle-as st wire now obs expected))))
    (implies (and (not (equal (h-get :slots post) (h-get :slots st)))
                  (not (h-update req))
                  (h-t-map-p (h-get :sessions st))
                  (equal (h-get :slot (h-row :sessions sid st)) (h-current-id req)))
             (and (not (h-row :sessions sid post))
                  (not (h-t-session-key post sid)))))
  :hints (("Goal" :use h7-byte-replacement-removes-target
           :in-theory (e/d (h-row) (h-current-id h-update))))
  :rule-classes nil)
