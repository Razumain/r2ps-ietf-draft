;; PI-2 (GOALS 246, 302–306, 393). Next-generation offers issue on a
;; fresh reserved generation and do not write the installed-key ledger.
(in-package "ACL2")
(include-book "eval-routing")

(local
 (defthm p4he-save-without-ledger
   (implies (not (h-get :ledger run))
            (equal (h-get :policy (h-save st req run)) (h-get :policy st)))
   :hints (("Goal" :in-theory (enable h-save)))))

(local
 (defthm p4he-stage-without-login
   (implies (not (h-login req))
            (and (equal (h-get :policy (h-stage st req now)) (h-get :policy st))
                 (equal (h-get :slots (h-stage st req now)) (h-get :slots st))))
   :hints (("Goal" :in-theory (enable h-stage h-expire h-finish h-delete)))))

(defthm p4he-offer-source
  (let* ((d (h-start st req now obs)) (run (h-get :args d))
         (p (h-provider req now obs :offer)) (gen (h-get :new-gen p)))
    (implies (and (h-opaque req) (not (h-login req)) (eq (h-get :op d) :start))
             (and p (eq (h-get :independent p) t)
                  (h-nonempty-bytes (h-get :response p))
                  (equal (h-get :body d) (h-first-body req p))
                  (h-generation gen)
                  (not (h-row :used-gens gen st))
                  (not (h-generation-in-use gen (h-get :slots st)))
                  (equal (h-get :new-gen run) gen)
                  (equal (h-get :id run) (h-get :id p))
                  (equal (h-get :continuation run) (h-get :continuation p))
                  (not (h-get :ledger run)))))
  :hints (("Goal" :in-theory (enable h-start h-first-result h-first-ok
                              h-offer-p h-fresh-offer h-new-run h-refuse h-deny)))
  :rule-classes nil)

(defthm p4he-next-generation-offer
  (let* ((st (h-get :before row)) (req (h-get :req row))
         (post (h-get :post row)) (pre (h-get :pre row))
         (run (h-pending post req)) (p (h-provider req (h-get :now row)
                                                   (h-get :obs row) :offer))
         (gen (h-get :new-gen run)))
    (implies (and (r-real row) (eq (p4he-kind row) :next-generation))
             (and p (eq (h-get :independent p) t)
                  (h-nonempty-bytes (h-get :response p))
                  (equal (h-get :body (h-get :plan row)) (h-first-body req p))
                  (h-generation gen) (equal gen (h-get :new-gen p))
                  (equal (h-get :id run) (h-get :id p))
                  (equal (h-get :continuation run) (h-get :continuation p))
                  (not (h-generation-in-use gen (h-get :slots st)))
                  (not (h-row :used-gens gen st))
                  (eq (h-row :used-gens gen post) t)
                  (equal (h-get :policy post) (h-get :policy pre))
                  (equal (h-get :slots post) (h-get :slots pre)))))
  :hints (("Goal" :use (p4he-dispatch r-real-projections r-real-commit
                         (:instance p4he-save-without-ledger
                                    (st (h-get :before row)) (req (h-get :req row))
                                    (run (h-get :args (h-get :plan row))))
                         (:instance p4he-stage-without-login
                                    (st (h-get :pre row)) (req (h-get :req row))
                                    (now (h-get :now row)))
                         (:instance p4he-offer-source
                                    (st (h-get :before row)) (req (h-get :req row))
                                    (now (h-get :now row)) (obs (h-get :obs row)))
                         (:instance h-run-reserved
                                    (st (h-get :before row)) (req (h-get :req row))
                                    (run (h-get :args (h-get :plan row))))
                         (:instance h-noninstallation
                                    (st (h-get :before row)) (req (h-get :req row))
                                    (plan (h-get :plan row))))
           :in-theory (e/d (p4he-kind h-commit) (p4he-save-without-ledger p4he-stage-without-login))))
  :rule-classes nil)
