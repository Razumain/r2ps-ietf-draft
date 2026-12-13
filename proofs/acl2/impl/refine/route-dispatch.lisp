;; G2 from the actual change of the service dispatch field, independent
;; of any supplied symbolic event. Even if T subsequently fails, a
;; change pins the original verified packet and pre-commit session.
(in-package "ACL2")
(include-book "rows")
(include-book "route")

(local
 (defthm r9-only-sign-writes
   (implies (not (eq (h-get :op plan) :sign))
            (equal (h-get :dispatch (h-commit st req plan)) (h-get :dispatch st)))
   :hints (("Goal" :in-theory (enable h-commit h-finish h-delete h-save h-swap h-evict)))
   :rule-classes nil))

(local
 (defthm r9-byte-dispatch
   (let* ((req (h-read st wire now obs)) (pre (h-stage st req now))
          (plan (h-decide pre req now obs nil)))
     (implies (not (equal (h-get :dispatch (wp-at 0 (h-handle st wire now obs)))
                          (h-get :dispatch st)))
              (and (r-enter st req now) (eq (h-get :op plan) :sign))))
   :hints (("Goal" :in-theory (enable wp-at h-handle h-handle-as h-process r-enter)
            :use ((:instance h-stage-frame (req (h-read st wire now obs)) (name :dispatch))
                  (:instance r9-only-sign-writes
                             (st (h-stage st (h-read st wire now obs) now))
                             (req (h-read st wire now obs))
                             (plan (h-decide (h-stage st (h-read st wire now obs) now)
                                             (h-read st wire now obs) now obs nil))))))
   :rule-classes nil))

(local
 (defthm r9-admission-not-sign
   (not (equal (h-get :op (h-admission st req now obs run key ledger terminal pdata))
               :sign))
   :hints (("Goal" :in-theory (enable h-admission)))))

(local
 (defthm r9-nonsign
   (and (not (equal (h-get :op (h-start st req now obs)) :sign))
        (not (equal (h-get :op (h-installation st req now obs)) :sign))
        (not (equal (h-get :op (h-assertion st req now obs)) :sign))
        (not (equal (h-get :op (h-ke3 st req now obs)) :sign)))
   :hints (("Goal" :in-theory (enable h-start h-installation h-assertion h-ke3)))))

(local
 (defthm r9-signed
   (let ((d (h-decide st req now obs nil)))
     (implies (eq (h-get :op d) :sign)
              (and (equal (h-get :svc req) "private")
                   (equal d (h-sign st req now obs))
                   (equal (h-get :args d)
                          (list (h-get :sid req) (h-get :client req)
                                (wp-get "value" (h-get :data req)) (h-get :nonce req))))))
   :hints (("Goal" :in-theory (enable h-decide h-exchange h-sign)))
   :rule-classes nil))

(defund r9-changed (row)
  (not (equal (h-get :dispatch (h-get :post row))
              (h-get :dispatch (h-get :pre row)))))

(defthm r9-dispatch-go
  (implies (and (r-real row) (r9-changed row))
           (and (eq (h-get :op row) :sign)
                (r9-go row)
                (equal (h-get :svc (h-get :req row)) "private")))
  :hints (("Goal" :in-theory (enable r9-go r9-changed)
           :use (r-real-projections
                 (:instance r9-byte-dispatch
                            (st (h-get :pre row)) (wire (h-get :wire row))
                            (now (h-get :now row)) (obs (h-get :obs row)))
                 (:instance r9-signed (st (h-get :before row))
                            (req (h-get :req row)) (now (h-get :now row))
                            (obs (h-get :obs row))))))
  :rule-classes nil)

(local
 (defthm r9-commit-sign
   (implies (eq (h-get :op plan) :sign)
            (equal (h-get :dispatch (h-commit st req plan)) (h-get :args plan)))
   :hints (("Goal" :in-theory (enable h-commit)))
   :rule-classes nil))

(defthm r9-g2-dispatch
  (let* ((req (h-get :req row)) (d (h-get :dispatch (h-get :post row))))
    (implies (and (r-real row) (r9-changed row))
             (and (equal (r9-sp row) :sign-handler)
                  (equal (h-get :svc req) "private")
                  (eq (h-get :mode req) :2fa)
                  (r9-verified row)
                  (h-session-ok (h-get :before row) req (h-get :now row))
                  (equal d (list (h-get :sid req) (h-get :client req)
                                 (wp-get "value" (h-get :data req)) (h-get :nonce req))))))
  :hints (("Goal" :in-theory (enable r9-service)
           :use (r9-dispatch-go r9-g2 r-real-commit r-real-projections
                 (:instance r9-signed (st (h-get :before row))
                            (req (h-get :req row)) (now (h-get :now row))
                            (obs (h-get :obs row)))
                 (:instance r9-commit-sign (st (h-get :before row))
                            (req (h-get :req row)) (plan (h-get :plan row))))))
  :rule-classes nil)

(local
 (defthm r9-sign-has-no-factor
   (implies (and (r-real row) (r9-changed row))
            (and (equal (nth 4 (r9-p row id)) :sign)
                 (not (g9-factor-roles (r9-p row id)))))
   :hints (("Goal" :use (r9-dispatch-go r9-entered r9-g2-dispatch)
            :in-theory (e/d (r9-p r9-path h-authority-error wp-service-error
                                   wp-route-p)
                             (h-final h-opaque h-login h-registered h-active-slot
                              h-pending r2ps-json-valuep))))
   :rule-classes nil))

(local
 (defthm r9-decision-name
   (implies (g9-dispatch p cfg wire inner rows)
            (equal (g9-dispatch p cfg wire inner rows)
                   (list :dispatch (car p) (cadr p) (nth 4 p))))
   :hints (("Goal" :in-theory (enable g9-dispatch)))
   :rule-classes nil))

;; A real service write requires no external factor rows for the
;; request. Admission of its session was a different receipt.
(defthm r9-service-receipt
  (let ((rec (r9-receipt row id cfg nil)))
    (implies (and (r-real row) (r9-changed row) (r9-bind row cfg) id)
             (and (equal (nth 5 rec) (r9-observed row id cfg))
                  (equal (nth 6 rec)
                         (list :dispatch id (h-get :version (h-get :pre row)) :sign)))))
  :hints (("Goal" :use (r9-dispatch-go r9-transport-log r9-sign-has-no-factor
                         (:instance r9-decision-name
                                    (p (r9-p row id)) (wire (h-get :wire row))
                                    (inner (r9-inner-bytes row))
                                    (rows (r9-observed row id cfg))))
           :in-theory (enable r9-receipt r9-p r9-path r9-observed)))
  :rule-classes nil)
