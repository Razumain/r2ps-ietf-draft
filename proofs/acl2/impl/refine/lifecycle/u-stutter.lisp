;; Real receive rows remain in the history. An early return stutters
;; even if it is the hundredth retry, or the first after the deadline.
(in-package "ACL2")
(include-book "u-service")
(include-book "../boundary")

(defund ul-quiet (client row)
  (and (r-real row) (eq (h-get :op row) :early)
       (not (ul-kind client (list :rx row)))))

(local (in-theory (disable r-real r-step r-last-state r-block
                            r-accepted ul-filter ul-sign-kind ul-kind
                            ul-origin ul-fold ul-order ul-sync ul-next
                            ul-discipline h-login h-pending r-sign-row)))

(defthm ul-early
  (implies (and (r-real row) (eq (h-get :op row) :early)
                (not (consp (h-get :req row))))
           (and (ul-quiet client row)
                (equal (h-get :post row) (h-get :pre row))))
  :hints (("Goal" :use (re-early)
           :in-theory (enable ul-quiet ul-kind ul-lapse rr-enter r-enter)))
  :rule-classes nil)

(local (defthm ul-noop
  (and (equal (ul-next nil row s) s) (ul-discipline nil row s clock)
       (not (ul-chunk nil row clock tr)))
  :hints (("Goal" :in-theory (enable ul-next ul-discipline ul-chunk)))))

(defthm ul-extend
  (let ((ys (cons (list :rx row) xs)))
    (implies (and (ul-history initial client clock xs)
                  (ul-quiet client row)
                  (equal (h-get :pre row) (r-last-state initial xs)))
             (and (ul-history initial client clock ys)
                  (equal (r-alpha "opaque" client :c1 clock ys)
                         (r-alpha "opaque" client :c1 clock xs))
                  (equal (r-last-state initial ys) (h-get :post row)))))
  :hints (("Goal" :in-theory (enable ul-quiet ul-order ul-origin r-last-state)))
  :rule-classes nil)

(defun ul-again (row now)
  (r-step (h-get :post row) (h-get :wire row) now (h-get :obs row)))
(defun ul-retry (row now xs)
  (cons (list :rx (ul-again row now)) xs))
(defun ul-deadline (row)
  (h-get :expires (h-row :sessions (ul-sid row) (h-get :pre row))))

(local (defthm ul-pre
   (equal (h-get :pre (r-step st wire now obs)) st)
   :hints (("Goal" :in-theory (e/d (r-step h-get h-map)
                      (h-decide h-handle h-read r-enter h-stage))))))

(defthm ul-retry-data
  (let ((retry (ul-again row now)))
    (implies (and (r-real row) (eq (h-get :op row) :sign) (natp now))
             (and (ul-quiet client retry)
                  (equal (h-get :pre retry) (h-get :post row))
                  (equal (h-get :post retry) (h-get :post row))
                  (eq (h-get :reply retry) :session-binding))))
  :hints (("Goal" :use (uret-sign-spent
                         (:instance uret-sign-retry (later now) (obs (h-get :obs row)))
                         (:instance ul-early (row (ul-again row now)))
                         (:instance r-step-real (st (h-get :post row))
                              (wire (h-get :wire row)) (obs (h-get :obs row))))
           :in-theory (disable h-decide h-handle h-read r-enter h-stage uret-route
                        h-state-p h-row h-t-selection-error h-t-map-p h-t-outer-error
                        h-t-profile)))
  :rule-classes nil)

(local (in-theory (disable ul-history ul-again r-alpha r-concrete)))

(defthm ul-retry-step
  (let ((ys (ul-retry row now xs)))
    (implies (and (ul-history initial client clock xs)
                  (equal (r-last-state initial xs) (h-get :post row))
                  (r-real row) (eq (h-get :op row) :sign) (natp now))
             (and (ul-history initial client clock ys)
                  (equal (r-alpha "opaque" client :c1 clock ys)
                         (r-alpha "opaque" client :c1 clock xs))
                  (equal (r-last-state initial ys) (h-get :post row))
                  (eq (h-get :reply (ul-again row now)) :session-binding))))
  :hints (("Goal" :use (ul-retry-data
                        (:instance ul-extend (row (ul-again row now))))))
  :rule-classes nil)
