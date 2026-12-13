;; PI-2 (GOALS 302–306). Classify every OPAQUE first response of the
;; actual byte handler, including commitments followed by transmission loss.
(in-package "ACL2")
(include-book "../coverage")

(local
 (defthm p4he-nonstart-operations
   (and (not (eq (h-get :op (h-sign st req now obs)) :start))
        (not (eq (h-get :op (h-installation st req now obs)) :start))
        (not (eq (h-get :op (h-ke3 st req now obs)) :start))
        (not (eq (h-get :op (h-assertion st req now obs)) :start)))
   :hints (("Goal" :in-theory (enable h-sign h-installation h-ke3 h-assertion
                                       h-admission h-stop h-refuse h-deny)))))

(defthm p4he-start-dispatch
  (let ((plan (h-decide st req now obs nil)))
    (implies (eq (h-get :op plan) :start)
             (and (not (h-authority-error st req now nil))
                  (h-allowed st req obs)
                  (not (h-final req))
                  (not (equal (h-get :svc req) "private"))
                  (equal plan (h-start st req now obs)))))
  :hints (("Goal" :use p4he-nonstart-operations
           :in-theory (e/d (h-decide h-exchange h-refuse h-deny)
                          (p4he-nonstart-operations))))
  :rule-classes nil)

(defthm p4he-opaque-route
  (implies (and (h-opaque req)
                (not (h-authority-error st req now nil))
                (not (h-final req))
                (not (equal (h-get :svc req) "private")))
           (and (equal (h-get :phase req) "evaluate")
                (if (h-login req)
                    (and (eq (h-route req) :ke1)
                         (eq (h-get :status (h-active-slot st req)) :active)
                         (h-generation (h-get :gen (h-active-slot st req)))
                         (h-get :record (h-active-slot st req)))
                  (member-eq (h-route req) '(:enroll-offer :update-offer)))))
  :hints (("Goal" :in-theory (enable h-route h-authority-error wp-service-error
                              wp-route-p wp-p-row)))
  :rule-classes nil)

;; The route classification uses only the executed dispatch, never the
;; ledger, a presumed charge, or the provider's independence bit.
(defund p4he-kind (row)
  (let ((req (h-get :req row)))
    (and (eq (h-get :op row) :start)
         (h-opaque req)
         (if (h-login req) :installed :next-generation))))

(defthm p4he-dispatch
  (let ((st (h-get :before row)) (req (h-get :req row))
        (obs (h-get :obs row)) (now (h-get :now row))
        (plan (h-get :plan row)))
    (implies (and (r-real row) (p4he-kind row))
             (and (r-enter (h-get :pre row) req now)
                  (not (h-authority-error st req now nil))
                  (h-allowed st req obs)
                  (eq (h-get :op plan) :start)
                  (equal plan (h-start st req now obs))
                  (equal (h-get :phase req) "evaluate")
                  (if (eq (p4he-kind row) :installed)
                      (and (eq (h-route req) :ke1)
                           (eq (h-get :status (h-active-slot st req)) :active)
                           (h-generation (h-get :gen (h-active-slot st req)))
                           (h-get :record (h-active-slot st req)))
                    (member-eq (h-route req) '(:enroll-offer :update-offer))))))
  :hints (("Goal" :use (r-real-projections
                         (:instance p4he-start-dispatch
                                    (st (h-get :before row)) (req (h-get :req row))
                                    (now (h-get :now row)) (obs (h-get :obs row)))
                         (:instance p4he-opaque-route
                                    (st (h-get :before row)) (req (h-get :req row))
                                    (now (h-get :now row))))
           :in-theory (enable p4he-kind)))
  :rule-classes nil)

(local
 (defthm p4he-alist-field
   (implies (alistp rest)
            (equal (h-get name (cons (cons key value) rest))
                   (if (equal name key) value (h-get name rest))))
   :hints (("Goal" :in-theory (enable h-get h-map)))))

(defthm p4he-run-data-bindings
  (let ((run (h-run-data st req now p)))
    (and (equal (h-get :slot run) (h-current-id req))
         (equal (h-get :gen run) (h-get :gen (h-active-slot st req)))
         (equal (h-get :id run) (h-get :id p))
         (equal (h-get :new-gen run) (and (not (h-login req)) (h-get :new-gen p)))
         (equal (h-get :continuation run)
                (and (not (h-login req)) (h-opaque req) (h-get :continuation p)))))
  :hints (("Goal" :in-theory (enable h-run-data))))

(defthm p4he-start-plan-binding
  (let* ((d (h-start st req now obs)) (run (h-get :args d)))
    (implies (eq (h-get :op d) :start)
             (and (equal (h-get :slot run) (h-current-id req))
                  (equal (h-get :gen run) (h-get :gen (h-active-slot st req))))))
  :hints (("Goal" :in-theory (enable h-start h-new-run h-refuse h-deny)))
  :rule-classes nil)

(defthm p4he-installed-paid
  (let* ((st (h-get :before row)) (req (h-get :req row))
         (post (h-get :post row)) (run (h-pending post req)))
    (implies (and (r-real row) (eq (p4he-kind row) :installed))
             (and (r5-evaluation row) (rc-payment row)
                  (equal (h-get :slot run) (h-current-id req))
                  (equal (h-get :gen run) (h-get :gen (h-active-slot st req)))
                  (equal (h-active-slot post req) (h-active-slot st req)))))
  :hints (("Goal" :use (p4he-dispatch rc-accounted r5-actual r-real-commit
                         (:instance p4he-start-plan-binding
                                    (st (h-get :before row)) (req (h-get :req row))
                                    (now (h-get :now row)) (obs (h-get :obs row)))
                         (:instance h-noninstallation
                                    (st (h-get :before row)) (req (h-get :req row))
                                    (plan (h-get :plan row))))
           :in-theory (enable p4he-kind rc-release h-row)))
  :rule-classes nil)

(defthm p4he-installed-refuses-without-reserve
  (let* ((st (h-get :before row)) (req (h-get :req row)))
    (implies (and (r-real row) (h-login req) (h-opaque req)
                  (not (h-account :reserve (h-ledger st req) (h-get :params st))))
             (not (p4he-kind row))))
  :hints (("Goal" :use (p4he-dispatch r5-actual)
           :in-theory (enable p4he-kind r5-evaluation)))
  :rule-classes nil)
