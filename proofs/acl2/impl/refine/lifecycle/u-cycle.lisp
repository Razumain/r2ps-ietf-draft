;; One history and one trace across sign, replay and the expiry boundary.
;; A spent sign session is already closed, so crossing the original
;; deadline is observational. The second probe checks that it stays so.
(in-package "ACL2")
(include-book "u-stutter")
(include-book "nk")

(defun ul-finish-history (row xs again later)
  (ul-retry row later (ul-retry row again (cons (list :rx row) xs))))

(defun ul-times (row again later)
  (and (natp again) (natp later)
       (<= (h-get :now row) again)
       (<= again later) (<= (ul-deadline row) later)))

(local (in-theory (disable r-real r-step r-last-state r-alpha r-block ul-retry
  ul-again ul-order ul-origin ul-filter ul-kind ul-sign-kind ul-discipline
  ul-fold ul-next ul-epoch-zero ul-nk-sync ul-sync sp-nk-conform sp-nk-valid
  r-trace r-concrete r-accept-prefix sp-map r-request sp-live sp-trace-p
  sp-commit-evidence sp-chain sp-step-p sp-target r-earlier r-corresponds
  ul-deadline ul-history ul-sid h-row h-stage h-expire)))

(defthm ul-signed-state
  (let ((ys (cons (list :rx row) xs)))
    (implies (and (ul-history initial client clock ys)
                  (eq (ul-kind client (list :rx row)) :sign))
             (and (r-real row) (eq (h-get :op row) :sign)
                  (equal (h-get :pre row) (r-last-state initial xs))
                  (equal (r-last-state initial ys) (h-get :post row))
                  (ul-history initial client clock xs))))
  :hints (("Goal" :in-theory (enable ul-history ul-order ul-origin
                ul-sign-kind r-accepted r-concrete r-last-state)))
  :rule-classes nil)

(defthm ul-probes
  (let* ((ys (cons (list :rx row) xs))
         (zs (ul-finish-history row xs again later)))
    (implies (and (ul-history initial client clock ys)
                  (eq (ul-kind client (list :rx row)) :sign)
                  (ul-times row again later))
             (and (ul-history initial client clock zs)
                  (equal (r-alpha "opaque" client :c1 clock zs)
                         (r-alpha "opaque" client :c1 clock ys))
                  (equal (r-last-state initial zs) (h-get :post row))
                  (eq (h-get :reply (ul-again row again)) :session-binding)
                  (eq (h-get :reply (ul-again row later)) :session-binding)
                  (not (h-row :sessions (ul-sid row) (h-get :post row)))
                  (not (h-row :sessions (ul-sid row)
                              (h-stage (h-get :post row) (h-get :req row) later))))))
  :hints (("Goal" :use (ul-signed-state
         (:instance ul-retry-step (xs (cons (list :rx row) xs)) (now again))
         (:instance ul-retry-step (xs (ul-retry row again (cons (list :rx row) xs)))
                                  (now later))
         (:instance uret-sign-after-expiry (req (h-get :req row))))
         :in-theory (enable ul-deadline ul-sid)))
  :rule-classes nil)

;; Same theorem for every cycle ending in a sign. NK accounting for a
;; no-reopen generation is an additional conclusion on the same trace.
(defthm ul-lifecycle
  (let* ((ys (cons (list :rx row) xs))
         (zs (ul-finish-history row xs again later))
         (tr (r-alpha "opaque" client :c1 clock zs))
         (pre (r-accept-prefix "opaque" client :c1 clock row xs))
         (e (r-request :accept :c1 row clock)))
    (implies (and (ul-history initial client clock ys)
                  (eq (ul-kind client (list :rx row)) :sign)
                  (ul-times row again later))
             (and (r-trace initial "opaque" client :c1 clock zs)
                  (sp-trace-p tr)
                  (implies (ul-epoch-zero client ys) (sp-nk-valid tr p))
                  (equal tr (list* (list :close (ul-sid row)) e pre))
                  (sp-step-p e pre) (sp-commit-evidence e pre)
                  (sp-chain :c1 (ul-sid row) pre)
                  (r-corresponds e pre) (r-earlier "opaque" client row xs)
                  (no-duplicatesp-equal (sp-map tr))
                  (not (sp-live :c1 (ul-sid row) tr))
                  (eq (h-get :reply (ul-again row again)) :session-binding)
                  (eq (h-get :reply (ul-again row later)) :session-binding)
                  (equal (r-last-state initial zs) (h-get :post row))
                  (not (h-row :sessions (ul-sid row) (r-last-state initial zs)))
                  (not (h-row :sessions (ul-sid row)
                          (h-stage (r-last-state initial zs) (h-get :req row) later))))))
  :hints (("Goal" :use (ul-probes ul-service
              (:instance ul-nk-valid (xs (cons (list :rx row) xs)))
              (:instance ul-simulation (xs (ul-finish-history row xs again later))))
           :in-theory (disable ul-finish-history ul-times)))
  :rule-classes nil)
