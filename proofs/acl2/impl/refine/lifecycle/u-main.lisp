;; Single-cycle result with physical observations and separated
;; cryptographic conditions only. No premise about an L1 step, eligibility,
;; cache, clock map, agreement, stage invariant, or ledger transition.
(in-package "ACL2")
(include-book "u-opening")
(include-book "u-sender")
(include-book "u-expired")
(include-book "nk-single")
(include-book "nk-necessary")

(defun ul-fresh-inputs (first row)
  (let ((n (h-get :nonce (h-get :req first)))
        (m (h-get :nonce (h-get :req row)))
        (sid (ul-sid row)))
    (and n m (not (equal n m)) (stringp sid) (not (equal sid "")))))

(defun ul-main (initial client xs first final send row)
  (and (r-concrete initial (cons (list :rx row) xs))
       (r9-changed row)
       (eq (ul-kind client (list :rx row)) :sign)
       (equal (ul-spine client xs) (ul-front first final send))
       (equal (h-get :phase (h-get :req first)) "evaluate")
       (ul-fresh-inputs first row)
       (< 8 (ul-deadline row))
       (ul-packet row nil (r-alpha "opaque" client :c1 nil xs))))

(local (in-theory (disable r-real r-step r-last-state r-alpha r-block ul-retry
  ul-again ul-order ul-origin ul-filter ul-kind ul-sign-kind ul-discipline
  ul-fold ul-next ul-epoch-zero ul-nk-sync ul-sync sp-nk-conform sp-nk-valid
  r-trace r-accept-prefix sp-map r-request sp-live sp-trace-p
  sp-commit-evidence sp-chain sp-step-p sp-target r-earlier r-corresponds
  ul-history h-row h-stage h-expire ul-spine ul-front ul-packet
  r-label ul-session ul-id ul-sid r9-changed ul-finish-history rh-completed
  ul-delayed ul-late rc-payment rc-release ul-epoch-ok)))

(local
 (defthm ul-time-type
   (implies (and (r-concrete initial (cons (list :rx row) xs))
                 (eq (ul-kind client (list :rx row)) :sign))
            (natp (ul-deadline row)))
   :hints (("Goal" :use (uret-sign-spent)
            :in-theory (e/d (r-accepted ul-sign-kind ul-sid)
              (r-sign-row h-t-selection-error h-t-outer-error h-t-map-p
               h-t-profile h-state-p uret-route))))
   :rule-classes nil))

(defthm ul-main-fields
  (implies (ul-main initial client xs first final send row)
           (and (ul-single initial client xs first final send row)
                (equal (r-label send) (r-label row))
                (equal (ul-session final) (rh-session row))
                (rh-completed final)
                (rc-release first) (rc-payment first)
                (equal (rx-run final) (h-get :args (h-get :plan first)))))
  :hints (("Goal" :use (ul-concrete-final ul-time-type ul-sender ul-paid-opening)
           :in-theory (e/d (ul-fields ul-single ul-main ul-end ul-deadline rh-session ul-sid)
                            (rx-run))))
  :rule-classes nil)

(local (in-theory (disable ul-single ul-deadline ul-fresh-inputs r-concrete)))

;; Both continuations use exactly the same state and request bytes up
;; through emission. The repeated probes in the timely branch are real
;; invocations. The two histories do not share post-decision effects.
(defthm ul-main-simulation
  (let* ((zs (ul-finish-history row xs again later))
         (tr (r-alpha "opaque" client :c1 nil zs))
         (e (r-request :accept :c1 row nil))
         (pre (r-accept-prefix "opaque" client :c1 nil row xs)))
    (implies (and (ul-main initial client xs first final send row)
                  (ul-times row again later))
             (and (r-trace initial "opaque" client :c1 nil zs)
                  (sp-trace-p tr) (equal (len tr) 10)
                  (equal tr (list* (list :close (ul-sid row)) e pre))
                  (implies (and (ul-epoch-ok :start first) (ul-epoch-ok :finish final))
                           (sp-nk-valid tr p))
                  (rc-payment first) (rh-completed final)
                  (equal (rx-run final) (h-get :args (h-get :plan first)))
                  (equal (ul-session final) (rh-session row))
                  (equal (r-label send) (r-label row))
                  (sp-chain :c1 (ul-sid row) pre)
                  (sp-step-p e pre) (sp-commit-evidence e pre)
                  (r-corresponds e pre) (no-duplicatesp-equal (sp-map tr))
                  (eq (h-get :reply (ul-again row again)) :session-binding)
                  (eq (h-get :reply (ul-again row later)) :session-binding)
                  (equal (r-last-state initial zs) (h-get :post row))
                  (not (sp-live :c1 (ul-sid row) tr))
                  (not (h-row :sessions (ul-sid row) (r-last-state initial zs))))))
  :hints (("Goal" :use (ul-main-fields ul-single-history ul-single-epoch
                      (:instance ul-lifecycle (clock nil))
                      (:instance ul-probes (clock nil))
                      (:instance ul-simulation (clock nil) (xs (cons (list :rx row) xs))))
           :in-theory (e/d (ul-sync) (ul-time ul-at ul-ids ul-eps ul-ns ul-used ul-cache
              ul-labels ul-active ul-no-iv sp-phase ul-times rx-run rh-session))))
  :rule-classes nil)
