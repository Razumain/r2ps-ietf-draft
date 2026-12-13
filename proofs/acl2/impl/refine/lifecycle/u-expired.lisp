;; Delayed first delivery. Unlike the spent case this produces a
;; logical close at the observation of expiry. L3 retains an inert cell.
(in-package "ACL2")
(include-book "u-cycle")

(defun ul-late (row later)
  (r-step (h-get :pre row) (h-get :wire row) later (h-get :obs row)))
(defun ul-delayed (row later xs)
  (cons (list :close (ul-sid row)) (cons (list :rx (ul-late row later)) xs)))

(local (in-theory (disable r-step r-real h-row h-handle h-t-live r-last-state
  r-alpha r-block r-concrete r-accept-prefix ul-filter ul-order ul-origin ul-fold
  ul-history ul-kind ul-sign-kind ul-sync ul-epoch-zero sp-map sp-nk-valid
  sp-nk-conform sp-step-p sp-chain sp-record sp-trace-p sp-live r-trace
  r-request r-schedule r-coupled r-local-checks r-earlier r-corresponds)))

(local (defthm ul-late-pre
   (equal (h-get :pre (r-step st wire now obs)) st)
   :hints (("Goal" :in-theory (e/d (r-step h-get h-map)
                      (h-decide h-handle h-read r-enter h-stage))))))

(defthm ul-expired-row
  (let ((late (ul-late row later)))
    (implies (and (r-real row) (eq (h-get :op row) :sign)
                  (natp later) (<= (ul-deadline row) later))
             (and (ul-quiet client late)
                  (equal (h-get :pre late) (h-get :pre row))
                  (equal (h-get :post late) (h-get :pre row))
                  (not (h-t-live (h-get :pre row) (h-get :obs row) later))
                  (eq (h-get :reply late) :authority))))
  :hints (("Goal" :use (uret-sign-expired
                         (:instance ul-early (row (ul-late row later)))
                         (:instance r-step-real (st (h-get :pre row))
                              (wire (h-get :wire row)) (now later)
                              (obs (h-get :obs row)))) ))
  :rule-classes nil)

(local (in-theory (disable ul-late ul-sid ul-deadline)))

(local (defthm ul-has-record
  (implies (sp-chain :c1 (ul-sid row)
                  (r-accept-prefix "opaque" client :c1 clock row xs))
           (sp-record (ul-sid row) (r-alpha "opaque" client :c1 clock xs)))
  :hints (("Goal" :in-theory (e/d (sp-chain r-accept-prefix sp-record)
                           (sp-confirmation sp-owner sp-occurs))))
  :rule-classes nil))

(local (defthm ul-close-step
  (let ((ys (cons (list :close sid) xs))
        (tr (r-alpha "opaque" client :c1 clock xs)))
    (implies (and (r-trace initial "opaque" client :c1 clock xs) (sp-record sid tr))
             (and (r-trace initial "opaque" client :c1 clock ys)
                  (equal (r-alpha "opaque" client :c1 clock ys) (cons (list :close sid) tr))
                  (equal (r-last-state initial ys) (r-last-state initial xs)))))
  :hints (("Goal" :in-theory (enable r-trace r-coupled r-local-checks
           r-schedule r-common-window r-opaque-window sp-shape r-block
           r-concrete r-last-state r-alpha)))
  :rule-classes nil))

(local (defthm ul-retired
  (and (not (sp-live :c1 sid (cons (list :close sid) tr)))
       (implies (sp-nk-conform tr p)
                (sp-nk-conform (cons (list :close sid) tr) p)))
  :hints (("Goal" :in-theory (enable sp-live sp-nk-conform sp-nk-permits sp-action)))))

;; Replace the timely receive by the same input delivered after expiry.
;; No accepted service event is created by the delayed branch.
(defthm ul-expiry
  (let* ((ys (cons (list :rx row) xs))
         (zs (ul-delayed row later xs))
         (tr (r-alpha "opaque" client :c1 clock zs)))
    (implies (and (ul-history initial client clock ys)
                  (eq (ul-kind client (list :rx row)) :sign)
                  (natp later) (<= (ul-deadline row) later))
             (and (r-trace initial "opaque" client :c1 clock zs)
                  (sp-trace-p tr)
                  (implies (ul-epoch-zero client xs) (sp-nk-valid tr p))
                  (equal tr (cons (list :close (ul-sid row))
                                  (r-alpha "opaque" client :c1 clock xs)))
                  (not (sp-live :c1 (ul-sid row) tr))
                  (not (h-t-live (h-get :pre row) (h-get :obs row) later))
                  (eq (h-get :reply (ul-late row later)) :authority)
                  (equal (r-last-state initial zs) (h-get :pre row)))))
  :hints (("Goal" :use (ul-signed-state ul-expired-row ul-has-record
                        ul-service ul-nk-valid
                        (:instance ul-extend (row (ul-late row later)))
                        (:instance ul-simulation (xs (cons (list :rx (ul-late row later)) xs)))
                        (:instance ul-close-step (sid (ul-sid row))
                             (xs (cons (list :rx (ul-late row later)) xs)))
                        (:instance r-simulation (xs (ul-delayed row later xs))
                          (mech "opaque") (c :c1) (p :platform)))
           :in-theory (enable sp-nk-valid fp-profile)))
  :rule-classes nil)
