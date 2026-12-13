;; Terminal policy event comes from the matched W7.3 decision.
(in-package "ACL2")
(include-book "rows")

(local
 (defthm wc-admission-ledger
   (let ((a (h-get :args (h-admission st req now obs run key ledger terminal data))))
     (equal (h-get :ledger a) ledger))
   :hints (("Goal" :in-theory (enable h-admission h-stop h-get h-map h-plan)))))

(local
 (defthm wc-stopped
   (and (not (h-get :session (h-get :args (h-stop ledger terminal))))
        (equal (h-get :ledger (h-get :args (h-stop ledger terminal))) ledger)
        (not (h-get :op nil)))
   :hints (("Goal" :in-theory (enable h-stop h-get h-map h-plan)))))

(defun wc-terminal (req now obs)
  (if (eq (h-get :valid (h-provider req now obs :ke3)) t) :success :failure))

(local (in-theory (disable h-pending h-provider h-login h-opaque h-final
                   h-ledger h-allowed h-admission h-stop h-explicit-bool
                   ci-d-opaque-exec ci-bytes wp-binary h-authority-error)))

(defthm wc-finish-plan
  (let* ((d (h-decide st req now obs nil)) (args (h-get :args d))
         (k (wc-terminal req now obs))
         (next (h-account k (h-ledger st req) (h-get :params st))))
    (implies (and (h-login req) (h-opaque req) (h-final req)
                  (eq (h-get :op d) :finish))
             (and next (equal (h-get :ledger args) next)
                  (equal (h-get :ledger (h-pending st req)) (h-ledger st req))
                  (implies (h-get :session args) (eq k :success)))))
  :hints (("Goal" :in-theory (enable h-login h-ke3 h-exchange h-decide)))
  :rule-classes nil)

(local
 (defthm wc-commit-finish
   (implies (and (eq (h-get :op plan) :finish) (h-get :ledger (h-get :args plan)))
            (equal (h-ledger (h-commit st req plan) req)
                   (h-get :ledger (h-get :args plan))))
   :hints (("Goal" :in-theory (enable h-commit h-finish h-ledger h-row h-store h-delete)))))

(defthm wc-finish-row
  (let* ((st (h-get :before row)) (req (h-get :req row))
         (k (wc-terminal req (h-get :now row) (h-get :obs row)))
         (next (h-account k (h-ledger st req) (h-get :params st))))
    (implies (and (r-real row) (h-login req) (h-opaque req) (h-final req)
                  (eq (h-get :op row) :finish))
             (and next (equal (h-ledger (h-get :post row) req) next)
                  (equal (h-get :ledger (h-pending st req)) (h-ledger st req))
                  (implies (ul-session row) (eq k :success)))))
  :hints (("Goal" :use (r-real-projections r-real-commit
                         (:instance wc-finish-plan (st (h-get :before row))
                           (req (h-get :req row)) (now (h-get :now row))
                           (obs (h-get :obs row))))
           :in-theory (disable wc-terminal r-real r-enter h-decide h-handle h-read h-stage)))
  :rule-classes nil)

(defthm wc-settle
  (let* ((st (h-get :before row)) (req (h-get :req row)) (k (wc-rx-kind client row))
         (s (wc-book client st)) (next (h-account k s (h-get :params st))))
    (implies (and (r-real row) (member-eq k '(:success :failure)))
             (and next (equal (wc-book client (h-get :post row)) next)
                  (equal (h-get :ledger (h-pending st req)) s)
                  (iff (wc-valid row) (eq k :success)))))
  :hints (("Goal" :use wc-finish-row
           :in-theory (e/d (wc-rx-kind wc-terminal h-opaque h-ledger)
                           (ul-lapse r-real h-row ul-session))))
  :rule-classes nil)
