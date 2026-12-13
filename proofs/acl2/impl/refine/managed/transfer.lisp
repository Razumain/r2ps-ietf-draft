;; Map the separate byte observations into the W4.6b provider view.
;; The one represented registration is :c1. Validate the public key,
;; scope, role, signed bytes and completion before abstracting them.
(in-package "ACL2")
(include-book "binding")

(defun um-lift-one (obs input)
  (let ((scope '(:ctx :c1 (:registration :c1))) (k (fi-csk :c1))
        (done (nth 9 obs)))
    (list (car obs) (list (cadr obs) (caddr obs) scope
                           (list (car (nth 5 obs)) scope k) input
                           (list (car done) k input)))))

(defun um-lift (first final send observations)
  (and (um-bytes first final send observations)
       (list nil nil nil
             (um-lift-one (car observations) (um-sign-input send))
             (um-lift-one (cadr observations) (um-final-input first final))
             (um-lift-one (caddr observations) (um-open-input first)))))

(local (defthm um-one-exact
  (implies (um-byte-complete i op row obs)
           (equal (um-lift-one obs input) (um-operation i input)))
  :hints (("Goal" :use (:instance um-byte-checked (observation obs))
           :in-theory (e/d (um-byte-handle)
                       (h-registered ci-j-verify-exec ci-j-raw-p))))
  :rule-classes nil))

(defthm um-lift-exact
  (equal (um-lift first final send observations)
         (and (um-bytes first final send observations)
              (um-operations first final send)))
  :hints (("Goal" :use (um-bytes-checked
             (:instance um-one-exact (i 2) (op :private) (row send)
                    (obs (car observations)) (input (um-sign-input send)))
             (:instance um-one-exact (i 1) (op :finalize) (row final)
                    (obs (cadr observations)) (input (um-final-input first final)))
             (:instance um-one-exact (i 0) (op :challenge) (row first)
                    (obs (caddr observations)) (input (um-open-input first))))
           :in-theory (disable um-lift-one um-operation um-sign-input
                               um-final-input um-open-input)))
  :rule-classes nil)

(local (in-theory (disable r-real r-step r-last-state r-alpha r-block r-coupled
  r-sign-row r-accepted r-label r9-changed r9-go r-accept-prefix
  sp-live sp-target fi-state fi-consumed-count fi-log fi-valid fi-step
  r-trace r-concrete r-request r-point sp-map sp-box r-earlier r-corresponds
  fp-valid fp-agreement fp-server fp-input fp-contract r-calls
  uf-main uf-fields uf-args uf-terminal uf-challenge ul-id ul-sid ul-session
  ul-deadline ul-packet ul-times ul-again ul-finish-history rh-session
  rh-completed rx-run h-row h-stage h-expire um-lift um-operations
  um-sign-input um-final-input um-open-input)))

;; In particular a missing or rejected log never validates the profile.
(defthm um-byte-simulation
  (let* ((zs (ul-finish-history row xs again later))
         (tr (r-alpha "fido2" client :c1 nil zs))
         (pre (r-accept-prefix "fido2" client :c1 nil row xs))
         (e (r-request :accept :c1 row nil))
         (ops (um-lift first final send observations)))
    (implies (and (uf-main initial client xs first final send row)
                  (ul-times row again later))
             (and (iff (fp-valid :managed tr ops)
                       (um-bytes first final send observations))
                  (implies (um-bytes first final send observations)
                           (and (equal (r-calls :managed tr) ops)
                                (fp-agreement :managed e pre (cddr ops))
                                (fp-server :managed e pre (cddr ops))
                                (equal (nth 8 (car observations)) (um-byte-input row))
                                (equal (nth 3 (nth 9 (car observations))) (um-byte-input row))
                                (r9-verified row))))))
  :hints (("Goal" :use (um-lift-exact um-dispatch-input
               (:instance um-main-simulation (rows (um-lift first final send observations))))
           :in-theory (enable um-operations)))
  :rule-classes nil)

(defthm um-no-additional-call
  (let* ((zs (ul-finish-history row xs again later))
         (ys (uf-repeat row times zs))
         (tr (r-alpha "fido2" client :c1 nil ys)))
    (implies (and (uf-main initial client xs first final send row)
                  (ul-times row again later) (nat-listp times))
             (and (r-trace initial "fido2" client :c1 nil ys)
                  (equal tr (r-alpha "fido2" client :c1 nil zs))
                  (equal (r-calls :managed tr) (um-operations first final send))
                  (equal (r-last-state initial ys) (h-get :post row)))))
  :hints (("Goal" :use (uf-dispatch um-main-simulation
                 (:instance uf-arbitrary-retries
                      (xs (ul-finish-history row xs again later))))
           :in-theory (disable uf-repeat)))
  :rule-classes nil)
