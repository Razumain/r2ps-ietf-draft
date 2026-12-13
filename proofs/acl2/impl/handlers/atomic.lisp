;; Connect the byte transition to the sole atomic credential writer.
(in-package "ACL2")
(include-book "effects")

(defthm h-installation-preconditions
  (let* ((d (h-installation st req now obs)) (run (h-pending st req))
         (p (h-provider req now obs (if (h-opaque req) :record :creation))))
    (implies (eq (h-get :op d) :install)
             (and (h-install-authority st req now)
                  (if (h-opaque req) (h-record-match req run p)
                    (h-live-ceremony st now run p))
                  (h-validated st req p)
                  (equal (h-get :value (h-get :args d)) (h-validated st req p))
                  (equal (h-get :grant (h-get :args d))
                         (and (not (h-update req)) (h-live-grant st req now))))))
  :hints (("Goal" :in-theory (enable h-installation h-get h-map h-plan)))
  :rule-classes nil)

(defthm h-installation-predecessor
  (let* ((run (h-pending st req)) (gen (h-get :new-gen run)))
    (implies (h-install-authority st req now)
             (and (h-final req) (h-current st req run now)
                  (equal (h-get :gen run) (h-get :gen (h-active-slot st req)))
                  (h-generation gen) (not (equal gen (h-get :gen run)))
                  (eq (h-row :used-gens gen st) t)
                  (not (h-generation-in-use gen (h-get :slots st)))
                  (if (h-update req)
                      (and (h-session-ok st req now) (h-update-authority st req now))
                    (h-live-grant st req now)))))
  :hints (("Goal" :in-theory (enable h-install-authority h-current)))
  :rule-classes nil)

(local
 (defthm h-no-admission-install
   (equal (h-get :op (h-admission st req now obs run key ledger terminal pdata)) :finish)
   :hints (("Goal" :in-theory (enable h-admission)))))

(local
 (defthmd h-start-no-install
   (not (eq (h-get :op (h-start st req now obs)) :install))
   :hints (("Goal" :in-theory (enable h-start)))))

(local
 (defthmd h-ke3-no-install
   (not (eq (h-get :op (h-ke3 st req now obs)) :install))
   :hints (("Goal" :in-theory (enable h-ke3)))))

(local
 (defthmd h-assertion-no-install
   (not (eq (h-get :op (h-assertion st req now obs)) :install))
   :hints (("Goal" :in-theory (enable h-assertion)))))

(local
 (defthmd h-sign-no-install
   (not (eq (h-get :op (h-sign st req now obs)) :install))
   :hints (("Goal" :in-theory (enable h-sign)))))

(defthm h-sole-installer
  (let ((d (h-decide st req now obs expected)))
    (implies (equal (h-get :op d) :install)
             (and (not (eq expected :error))
                  (not (h-authority-error st req now expected))
                  (h-allowed st req obs)
                  (equal d (h-installation st req now obs))
                  (h-install-authority st req now)
                  (equal (h-commit st req d) (h-swap st req (h-get :args d))))))
  :hints (("Goal" :in-theory (e/d (h-decide h-exchange h-commit) (h-pending h-login h-final h-opaque))
           :use (h-installation-preconditions h-sign-no-install h-ke3-no-install
                 h-assertion-no-install h-start-no-install)))
  :rule-classes nil)

(defthm h-byte-install
  (let* ((req (h-read st wire now obs)) (before (h-stage st req now))
         (d (h-decide before req now obs expected))
         (after (car (h-handle-as st wire now obs expected))))
    (implies (not (equal (h-get :slots after) (h-get :slots st)))
             (and (h-state-p st) (natp now) (consp req)
                  (not (h-replay-error st req now))
                  (equal (h-get :op d) :install)
                  (not (h-authority-error before req now expected))
                  (h-allowed before req obs)
                  (h-install-authority before req now)
                  (equal after (h-swap before req (h-get :args d))))))
  :hints (("Goal" :in-theory (enable h-handle-as h-process)
           :use ((:instance h-stage-frame (name :slots) (req (h-read st wire now obs)))
                 (:instance h-noninstallation
                   (st (h-stage st (h-read st wire now obs) now))
                   (req (h-read st wire now obs))
                   (plan (h-decide (h-stage st (h-read st wire now obs) now)
                                   (h-read st wire now obs) now obs expected)))
                 (:instance h-sole-installer
                   (st (h-stage st (h-read st wire now obs) now))
                   (req (h-read st wire now obs))))))
  :rule-classes nil)
