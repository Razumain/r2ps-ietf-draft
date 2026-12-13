;; Preserve every concrete repeated delivery. A rejection stutters in
;; the service view. The post-state is fixed before the first retry.
(in-package "ACL2")
(include-book "spine")
(include-book "../lifecycle/retire")

(local (in-theory (disable r-real r-step r-last-state r-block
        ul-quiet r-accepted uf-kind rr-enter ul-again r-alpha r-concrete
        r-coupled r-trace ul-sid r-enter h-row h-stage h-expire)))

(defthm uf-retry-data
  (let ((retry (ul-again row now)))
    (implies (and (r-real row) (eq (h-get :op row) :sign) (natp now))
             (and (r-real retry)
                  (equal (h-get :pre retry) (h-get :post row))
                  (equal (h-get :post retry) (h-get :post row))
                  (eq (h-get :reply retry) :session-binding)
                  (eq (h-get :op retry) :early)
                  (not (r-block "fido2" client :c1 nil (list :rx retry) tr)))))
  :hints (("Goal" :use (ul-retry-data uret-sign-spent
                         (:instance uret-sign-retry (later now) (obs (h-get :obs row)))
                         (:instance re-early (row (ul-again row now)) (clock nil)
                                    (mech "fido2") (c :c1)))
           :in-theory (enable ul-again ul-quiet r-enter rr-enter)))
  :rule-classes nil)

(defthm uf-retry-step
  (let ((ys (ul-retry row now xs)))
    (implies (and (r-trace initial "fido2" client :c1 nil xs)
                  (equal (r-last-state initial xs) (h-get :post row))
                  (r-real row) (eq (h-get :op row) :sign) (natp now))
             (and (r-trace initial "fido2" client :c1 nil ys)
                  (equal (r-alpha "fido2" client :c1 nil ys)
                         (r-alpha "fido2" client :c1 nil xs))
                  (equal (r-last-state initial ys) (h-get :post row))
                  (eq (h-get :reply (ul-again row now)) :session-binding))))
  :hints (("Goal"
           :use (:instance uf-retry-data (tr (r-alpha "fido2" client :c1 nil xs)))
           :in-theory (enable r-trace r-concrete r-last-state r-coupled r-alpha)))
  :rule-classes nil)

(defun uf-repeat (row times xs)
  (if (atom times) xs
    (ul-retry row (car times) (uf-repeat row (cdr times) xs))))

(defthm uf-arbitrary-retries
  (let ((ys (uf-repeat row times xs)))
    (implies (and (r-trace initial "fido2" client :c1 nil xs)
                  (equal (r-last-state initial xs) (h-get :post row))
                  (r-real row) (eq (h-get :op row) :sign) (nat-listp times))
             (and (r-trace initial "fido2" client :c1 nil ys)
                  (equal (r-alpha "fido2" client :c1 nil ys)
                         (r-alpha "fido2" client :c1 nil xs))
                  (equal (r-last-state initial ys) (h-get :post row)))))
  :hints (("Goal" :induct (uf-repeat row times xs) :in-theory (disable ul-retry))
          ("Subgoal *1/2" :use (:instance uf-retry-step (now (car times))
                                          (xs (uf-repeat row (cdr times) xs)))))
  :rule-classes nil)

(defthm uf-probes
  (let* ((ys (cons (list :rx row) xs))
         (zs (ul-finish-history row xs again later)))
    (implies (and (r-trace initial "fido2" client :c1 nil ys)
                  (r-real row) (eq (h-get :op row) :sign)
                  (ul-times row again later))
             (and (r-trace initial "fido2" client :c1 nil zs)
                  (equal (r-alpha "fido2" client :c1 nil zs)
                         (r-alpha "fido2" client :c1 nil ys))
                  (equal (r-last-state initial zs) (h-get :post row))
                  (eq (h-get :reply (ul-again row again)) :session-binding)
                  (eq (h-get :reply (ul-again row later)) :session-binding)
                  (not (h-row :sessions (ul-sid row) (h-get :post row)))
                  (not (h-row :sessions (ul-sid row)
                              (h-stage (h-get :post row) (h-get :req row) later))))))
  :hints (("Goal" :use (
         (:instance uf-retry-step (xs (cons (list :rx row) xs)) (now again))
         (:instance uf-retry-step (xs (ul-retry row again (cons (list :rx row) xs)))
                                  (now later))
         (:instance uret-sign-after-expiry (req (h-get :req row))))
         :in-theory (e/d (ul-deadline ul-sid r-last-state) (ul-retry))))
  :rule-classes nil)
