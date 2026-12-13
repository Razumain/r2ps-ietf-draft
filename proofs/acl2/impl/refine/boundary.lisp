;; Initialization, independent controls and logical erasure. Immutable
;; proof histories are private. Only exposures project key availability.
(in-package "ACL2")
(include-book "physical")
(include-book "install-generation")

(defthm re-empty
  (implies (r-initial st)
           (and (r-concrete st nil) (equal (r-last-state st nil) st)
                (not (r-alpha mech client c clock nil))
                (sp-trace-p nil) (fi-valid nil)))
  :hints (("Goal" :in-theory (enable fi-valid sp-trace-p)))
  :rule-classes nil)

(defthm re-projected-control
  (let ((tr (r-alpha mech client c clock xs)))
    (and (equal (r-alpha mech client c clock (cons (list :sign-access client) xs))
                (cons (list :sign-access c) tr))
         (equal (r-alpha mech client c clock (cons (list :extract-device client) xs))
                (cons (list :extract-device c) tr))
         (equal (r-alpha mech client c clock (cons (list :leak-factor client) xs))
                (cons (list :leak-factor c) tr))
         (equal (r-alpha mech client c clock (cons (list :reveal-session sid) xs))
                (cons (list :reveal-session sid) tr))
         (equal (r-alpha mech client c clock (cons '(:server-control) xs))
                (cons '(:server-control :ctx) tr))
         (equal (r-alpha mech client c clock (cons (list :close sid) xs))
                (cons (list :close sid) tr))))
  :hints (("Goal" :in-theory (enable r-block)))
  :rule-classes nil)

(defthm re-sign-exposure
  (and (not (sp-protected c (cons (list :sign-access c) tr)))
       (not (sp-protected c (cons (list :extract-device c) tr)))
       (sp-lost sid (cons (list :reveal-session sid) tr))
       (sp-lost sid (cons '(:server-control :ctx) tr))
       (not (sp-live c sid (cons (list :close sid) tr))))
  :hints (("Goal" :in-theory (e/d (sp-live sp-protected sp-lost)
                                   (sp-owner sp-before sp-record))))
  :rule-classes nil)

(defthm re-early
  (implies (and (r-real row) (not (rr-enter row)))
           (and (equal (h-get :post row) (h-get :pre row))
                (equal (h-get :before row) (h-get :pre row))
                (eq (h-get :op row) :early)
                (not (r-block mech client c clock (list :rx row) tr))))
  :hints (("Goal" :use r-real-projections
           :in-theory (e/d (rr-enter r-enter wp-at h-handle h-handle-as r-block r-login)
                            (h-pending h-login r-sign-row))))
  :rule-classes nil)

(defthm re-deny
  (implies (and (r-real row) (eq (h-get :op row) :deny))
           (and (equal (h-get :post row) (h-get :before row))
                (equal (h-get :before row)
                       (h-stage (h-get :pre row) (h-get :req row) (h-get :now row)))))
  :hints (("Goal" :use (r-real-projections r-real-commit
                (:instance h-refused-commit (st (h-get :before row))
                           (req (h-get :req row)) (plan (h-get :plan row))))
           :in-theory (disable h-refused-commit)))
  :rule-classes nil)

(local
 (defthm re-drop
   (not (assoc-equal k (h-drop k rows)))
   :hints (("Goal" :induct (h-drop k rows) :in-theory (enable h-drop)))))

(local
 (defthm re-delete
   (not (h-row :sessions sid (h-delete :sessions sid st)))
   :hints (("Goal" :in-theory (enable h-delete h-row h-map h-get h-put)))))

(local
 (defthm re-no-key
   (implies (eq (h-get :op plan) :sign)
            (not (h-row :sessions (h-get :sid req) (h-commit st req plan))))
   :hints (("Goal" :use ((:instance re-delete (sid (h-get :sid req))))
            :in-theory (e/d (h-commit h-row) (re-delete))))
   :rule-classes nil))

(defthm re-dismissed
  (let* ((req (h-get :req row)) (sid (h-get :sid req)))
    (implies (and (r-real row) (eq (h-get :op row) :sign))
             (and (not (h-row :sessions sid (h-get :post row)))
                  (equal (r-block mech client c clock (list :rx row) tr)
                         (if (r-sign-row mech client row)
                             (r-touch c row clock)
                           (and (h-login req) (equal (h-get :client req) client)
                                (equal (h-get :mech req) mech)
                                (r-login mech c row clock tr)))))))
  :hints (("Goal" :use (r-real-projections r-real-commit
                  (:instance re-no-key (st (h-get :before row)) (req (h-get :req row))
                            (plan (h-get :plan row))))
           :in-theory (e/d (r-block) (r-sign-row r-touch h-login))))
  :rule-classes nil)
