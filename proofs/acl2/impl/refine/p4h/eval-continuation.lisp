;; Decision 18b. A proof-side selector exposes the common consistency
;; check, without choosing a deployment profile or adding a wire field.
(in-package "ACL2")
(include-book "eval-offer")

(defund p4he-continuation (profile st req)
  (case profile
    (:stateless-a (wp-get "continuation" (h-pdata req)))
    (:server-b (h-get :continuation (h-pending st req)))
    (otherwise nil)))

(local
 (defthm p4he-install-matches
   (let ((p (h-provider req now obs :record)) (run (h-pending st req)))
     (implies (and (h-opaque req)
                   (eq (h-get :op (h-installation st req now obs)) :install))
              (and (h-record-match req run p) (h-install-authority st req now))))
   :hints (("Goal" :in-theory (enable h-installation h-stop h-refuse h-deny)))
   :rule-classes nil))

(defthm p4he-continuation-common-check
  (let* ((run (h-pending st req)) (p (h-provider req now obs :record))
         (c (p4he-continuation profile st req)))
    (implies (and (member-eq profile '(:stateless-a :server-b))
                  (h-opaque req)
                  (eq (h-get :op (h-installation st req now obs)) :install))
             (and (wp-p-text c) (equal (h-get :continuation p) c)
                  (equal (h-get :id p) (h-get :id run))
                  (h-current st req run now)
                  (h-generation (h-get :new-gen run))
                  (eq (h-row :used-gens (h-get :new-gen run) st) t)
                  (not (h-generation-in-use (h-get :new-gen run) (h-get :slots st))))))
  :hints (("Goal" :use p4he-install-matches
           :in-theory (enable p4he-continuation h-record-match h-install-authority)))
  :rule-classes nil)

(defthm p4he-opaque-install-needs-echo-and-row
  (implies (and (h-opaque req)
                (or (not (wp-get "continuation" (h-pdata req)))
                    (not (h-pending st req))))
           (not (eq (h-get :op (h-installation st req now obs)) :install)))
  :hints (("Goal" :use p4he-install-matches
           :in-theory (enable h-install-authority h-current h-record-match wp-p-text)))
  :rule-classes nil)

;; The current concrete finalizer requires both sources. A stateless
;; authenticated token decoder and a server-only path using the legacy
;; p_data wire format remain implementation obligations. Neither is
;; inferred from a profile parameter or from the provider's valid bit.

(local
 (defthm p4he-record-dispatch
   (let ((d (h-decide st req now obs nil)))
     (implies (and (eq (h-get :op d) :install)
                   (not (h-login req)) (h-final req)
                   (not (equal (h-get :svc req) "private")))
              (equal d (h-installation st req now obs))))
   :hints (("Goal" :in-theory (enable h-decide h-exchange h-refuse h-deny)))
   :rule-classes nil))

(local
 (defthm p4he-installed-generation
   (equal (h-get :gen (h-slot gen record)) gen)
   :hints (("Goal" :in-theory (enable h-slot h-get h-map)))))

(local
 (defthm p4he-swap-generation
   (equal (h-get :gen (h-active-slot (h-swap st req record) req))
          (h-get :new-gen (h-pending st req)))
   :hints (("Goal" :in-theory (e/d (h-swap h-row) (h-slot))))))

(defthm p4he-opaque-receipt-continuation
  (let* ((st (h-get :before row)) (req (h-get :req row))
         (now (h-get :now row)) (obs (h-get :obs row))
         (run (h-pending st req)) (p (h-provider req now obs :record))
         (c (p4he-continuation profile st req)))
    (implies (and (r-real row) (eq (h-get :op row) :install)
                  (member-eq profile '(:stateless-a :server-b))
                  (not (h-login req)) (h-opaque req) (h-final req)
                  (not (equal (h-get :svc req) "private")))
             (and (wp-p-text c) (equal (h-get :continuation p) c)
                  (equal (h-get :id p) (h-get :id run))
                  (h-current st req run now)
                  (equal (h-get :gen (h-active-slot (h-get :post row) req))
                         (h-get :new-gen run)))))
  :hints (("Goal" :use (r-real-projections r-real-commit
                         (:instance p4he-record-dispatch
                                    (st (h-get :before row)) (req (h-get :req row))
                                    (now (h-get :now row)) (obs (h-get :obs row)))
                         (:instance p4he-continuation-common-check
                                    (st (h-get :before row)) (req (h-get :req row))
                                    (now (h-get :now row)) (obs (h-get :obs row))))
           :in-theory (e/d (h-commit) (h-active-slot))))
  :rule-classes nil)
