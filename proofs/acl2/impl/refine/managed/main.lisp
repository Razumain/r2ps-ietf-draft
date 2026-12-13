;; One managed-CSK lifecycle. Reuse the profile-independent schedule
;; and physical writes. Instantiate G1a and G1b with the managed CSK.
(in-package "ACL2")
(include-book "profile")

(local (in-theory (disable r-real r-step r-last-state r-alpha r-block r-coupled
  r-sign-row r-accepted r-label r9-changed r9-go r-accept-prefix
  sp-live sp-target fi-state fi-consumed-count fi-log fi-valid fi-step
  r-trace r-concrete r-request r-point sp-map sp-box r-earlier r-corresponds
  fp-valid fp-agreement fp-server fp-input fp-contract r-calls
  uf-main uf-fields uf-args uf-terminal uf-challenge ul-id ul-sid ul-session
  ul-deadline ul-packet ul-times ul-again ul-finish-history rh-session
  rh-completed rx-run h-row h-stage h-expire um-operations
  um-sign-input um-final-input um-open-input)))

(defthm um-accept
  (let* ((e (r-request :accept :c1 row nil))
         (pre (r-accept-prefix "fido2" client :c1 nil row xs))
         (calls (cddr (um-operations first final send))))
    (implies (uf-main initial client xs first final send row)
             (and (fi-step e pre)
                  (fp-valid :managed pre calls)
                  (fp-agreement :managed e pre calls)
                  (fp-server :managed e pre calls))))
  :hints (("Goal"
           :use (uf-coupling um-prefix-calls
                 (:instance r-profile-step (c :c1) (clock nil) (p :managed))
                 (:instance r-mapped-agreement (c :c1) (clock nil) (p :managed)
                            (mech "fido2"))
                 (:instance r-fido-g1b-both (c :c1) (clock nil)))
           :in-theory (enable fp-profile)))
  :rule-classes nil)

;; Exactly one compatible positive observation list. The service
;; events never identify which real provider produced the signatures.
(defthm um-main-simulation
  (let* ((zs (ul-finish-history row xs again later))
         (tr (r-alpha "fido2" client :c1 nil zs))
         (e (r-request :accept :c1 row nil))
         (pre (r-accept-prefix "fido2" client :c1 nil row xs))
         (ops (um-operations first final send))
         (calls (cddr ops)))
    (implies (and (uf-main initial client xs first final send row)
                  (ul-times row again later))
             (and (r-trace initial "fido2" client :c1 nil zs)
                  (fi-valid tr) (fp-valid :managed tr ops)
                  (equal (r-calls :managed tr) ops)
                  (iff (fp-valid :managed tr rows) (equal rows ops))
                  (equal (len tr) 6)
                  (equal tr (list* (list :close (ul-sid row)) e pre))
                  (rh-completed final)
                  (equal (rx-run final) (uf-args first))
                  (eq (uf-terminal final) :consumed)
                  (eq (h-get :status (h-row :challenges (h-get :id (uf-args first))
                                              (h-get :post final))) :consumed)
                  (equal (h-row :sessions (ul-sid row) (h-get :post final)) (rh-session row))
                  (eq (fi-state (uf-challenge first) (fi-log tr)) :consumed)
                  (equal (fi-consumed-count (uf-challenge first) (fi-log tr)) 1)
                  (equal (ul-session final) (rh-session row))
                  (equal (r-label send) (r-label row))
                  (fi-step e pre) (fp-valid :managed pre calls)
                  (fp-agreement :managed e pre calls)
                  (fp-server :managed e pre calls)
                  (r-corresponds e pre) (r-earlier "fido2" client row xs)
                  (no-duplicatesp-equal (sp-map tr))
                  (eq (h-get :reply (ul-again row again)) :session-binding)
                  (eq (h-get :reply (ul-again row later)) :session-binding)
                  (equal (r-last-state initial zs) (h-get :post row))
                  (not (sp-live :c1 (ul-sid row) tr))
                  (not (h-row :sessions (ul-sid row) (r-last-state initial zs))))))
  :hints (("Goal" :use (uf-main-simulation um-accept um-prefix-calls
                 (:instance um-contract-iff
                     (tr (r-alpha "fido2" client :c1 nil (ul-finish-history row xs again later))))
                 (:instance r-simulation (mech "fido2") (c :c1) (clock nil) (p :managed)
                            (xs (ul-finish-history row xs again later))))
           :in-theory (enable fp-valid fp-profile)))
  :rule-classes nil)
