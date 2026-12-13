;; W7.4c. One trace for one FIDO2 lifecycle on the platform profile.
;; The platform call observations and ceremony labels are the W7.4
;; provider-contract image. No implementation of the device is inferred.
(in-package "ACL2")
(include-book "unified")
(include-book "probe")

(local (in-theory (disable r-real r-step r-last-state r-alpha r-block r-coupled
  r-sign-row r-accepted r-label r9-changed r9-go r-accept-prefix
  sp-live sp-target fi-state fi-consumed-count fi-log fi-valid fi-step
  r-trace r-concrete r-request r-point sp-map sp-box r-earlier r-corresponds
  fp-valid fp-agreement fp-server r-calls
  uf-main uf-fields uf-args uf-terminal uf-challenge ul-id ul-sid ul-session
  ul-deadline ul-packet ul-times ul-again ul-finish-history rh-session
  rh-completed rx-run h-row h-stage h-expire)))

(defthm uf-platform
  (let* ((e (r-request :accept :c1 row nil))
         (pre (r-accept-prefix "fido2" client :c1 nil row xs))
         (calls (r-calls :platform pre)))
    (implies (uf-main initial client xs first final send row)
             (and (equal (r-alpha "fido2" client :c1 nil (cons (list :rx row) xs))
                         (list* (list :close (ul-sid row)) e pre))
                  (fi-step e pre)
                  (fp-valid :platform pre calls)
                  (fp-agreement :platform e pre calls)
                  (fp-server :platform e pre calls)
                  (r-corresponds e pre)
                  (r-earlier "fido2" client row xs))))
  :hints (("Goal"
           :use (uf-coupling uf-dispatch
                 (:instance r-profile-step (c :c1) (clock nil) (p :platform))
                 (:instance r-mapped-agreement (c :c1) (clock nil) (p :platform)
                            (mech "fido2"))
                 (:instance r-fido-g1b-both (c :c1) (clock nil))
                 (:instance r-byte-g1a (mech "fido2") (c :c1) (clock nil))
                 (:instance r-actual-prefix (mech "fido2") (c :c1) (clock nil)))
           :in-theory (e/d (r-request ul-sid fp-profile) (r-n r-iv))))
  :rule-classes nil)

;; Relate the abstract acceptance pulse to both writes of the very
;; same finalize transaction, before the later service consumes its key.
(local
 (defthm uf-finish-writes
   (let* ((post (h-commit st req plan)) (run (h-pending st req))
          (session (h-get :session (h-get :args plan))))
     (implies (and (eq (h-get :op plan) :finish)
                   (eq (h-get :terminal (h-get :args plan)) :consumed) session)
              (and (eq (h-get :status (h-row :challenges (h-get :id run) post)) :consumed)
                   (equal (h-row :sessions (h-get :sid run) post) session))))
   :hints (("Goal" :in-theory (e/d (h-commit h-finish h-row h-delete) (h-pending))))
   :rule-classes nil))

(local
 (defthm uf-written
   (let ((post (h-get :post final)) (id (h-get :id (rx-run final))))
     (implies (and (r-real final) (eq (h-get :op final) :finish)
                   (eq (uf-terminal final) :consumed) (ul-session final))
              (and (eq (h-get :status (h-row :challenges id post)) :consumed)
                   (equal (h-row :sessions (ul-id final) post) (ul-session final)))))
   :hints (("Goal" :use ((:instance r-real-projections (row final))
                          (:instance r-real-commit (row final))
                          (:instance uf-finish-writes (st (h-get :before final))
                                     (req (h-get :req final)) (plan (h-get :plan final))))
            :in-theory (e/d (uf-terminal uf-args rx-run ul-id ul-session)
                             (h-pending h-decide h-handle h-read r-enter))))
   :rule-classes nil))

(defthm uf-post-final
  (let ((post (h-get :post final)) (id (h-get :id (uf-args first))))
    (implies (uf-main initial client xs first final send row)
             (and (eq (h-get :status (h-row :challenges id post)) :consumed)
                  (equal (h-row :sessions (ul-sid row) post) (rh-session row)))))
  :hints (("Goal" :use (uf-link-final uf-main-fields uf-written)
           :in-theory (enable uf-main)))
  :rule-classes nil)

;; The same r-alpha covers both cryptographic origin conditions, the
;; factor history and server agreement, dispatch, closure and retries.
;; The retries are computed byte requests at the selected physical
;; times, including one at or beyond the original deadline.
(defthm uf-main-simulation
  (let* ((zs (ul-finish-history row xs again later))
         (tr (r-alpha "fido2" client :c1 nil zs))
         (e (r-request :accept :c1 row nil))
         (pre (r-accept-prefix "fido2" client :c1 nil row xs))
         (calls (r-calls :platform pre)))
    (implies (and (uf-main initial client xs first final send row)
                  (ul-times row again later))
             (and (r-trace initial "fido2" client :c1 nil zs)
                  (fi-valid tr) (fp-valid :platform tr (r-calls :platform tr))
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
                  (fi-step e pre) (fp-valid :platform pre calls)
                  (fp-agreement :platform e pre calls)
                  (fp-server :platform e pre calls)
                  (r-corresponds e pre) (r-earlier "fido2" client row xs)
                  (no-duplicatesp-equal (sp-map tr))
                  (eq (h-get :reply (ul-again row again)) :session-binding)
                  (eq (h-get :reply (ul-again row later)) :session-binding)
                  (equal (r-last-state initial zs) (h-get :post row))
                  (not (sp-live :c1 (ul-sid row) tr))
                  (not (h-row :sessions (ul-sid row) (r-last-state initial zs))))))
  :hints (("Goal" :use (uf-main-fields uf-coupling uf-dispatch uf-platform uf-probes uf-post-final
                 (:instance r-injective-history (mech "fido2") (c :c1) (clock nil)
                            (xs (ul-finish-history row xs again later)))
                 (:instance r-simulation (mech "fido2") (c :c1) (clock nil) (p :platform)
                            (xs (ul-finish-history row xs again later))))
           :in-theory (enable fp-profile fp-valid)))
  :rule-classes nil)
