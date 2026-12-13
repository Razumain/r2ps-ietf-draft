(in-package "ACL2")
(include-book "u-single")
(include-book "retire")

;; In this slice the spine contains no signing exposures. Prove the
;; target condition rather than adding a second signature-origin premise.
(local (in-theory (disable ul-filter r-block r-concrete r-accepted ul-discipline
                            r-point r-alpha ul-spine ul-fold r-request
                            r-label r-accept-prefix sp-chain sp-step-p sp-trace-p
                            sp-commit-evidence sp-map r-corresponds r-earlier)))

(defthm ul-no-exposure
   (implies (not (eq (ul-kind client x) :other))
            (and (not (member-equal '(:sign-access :c1)
                                     (r-block "opaque" client :c1 clock x tr)))
                 (not (member-equal '(:extract-device :c1)
                                     (r-block "opaque" client :c1 clock x tr)))))
   :hints (("Goal" :use ul-block
            :in-theory (e/d (ul-chunk r-task-view r-opaque-start r-opaque-finish
                               r-touch r-request)
                           (ul-kind h-provider sp-phase sp-box h-pending r-n
                             r-header r-iv nk-epoch h-ledger)))))

(defthm ul-protected
  (implies (ul-order client clock xs)
           (sp-protected :c1 (r-alpha "opaque" client :c1 clock xs)))
  :hints (("Goal" :induct (ul-order client clock xs)
           :in-theory (e/d (sp-protected sp-honest ul-discipline r-alpha)
                            (ul-next ul-open ul-admit ul-emit ul-commit ul-block)))))

(defthm ul-sign-kind
  (equal (eq (ul-kind client (list :rx row)) :sign)
         (r-accepted "opaque" client :c1 row))
  :hints (("Goal" :in-theory (enable ul-kind r-accepted sp-client sp-honest))))

(defthm ul-target
  (implies (ul-order client clock xs)
           (sp-target (r-request :accept :c1 row clock)
                      (r-accept-prefix "opaque" client :c1 clock row xs)))
  :hints (("Goal" :use ul-protected
           :in-theory (e/d (sp-target sp-protected r-accept-prefix r-request) (ul-protected sp-box r-n r-iv)))))

(defthm ul-service
  (let* ((ys (cons (list :rx row) xs))
         (e (r-request :accept :c1 row clock))
         (pre (r-accept-prefix "opaque" client :c1 clock row xs))
         (tr (r-alpha "opaque" client :c1 clock ys)))
    (implies (and (ul-history initial client clock ys)
                  (eq (ul-kind client (list :rx row)) :sign))
             (and (sp-trace-p tr)
                  (equal tr (list* (list :close (ul-sid row)) e pre))
                  (not (sp-live :c1 (ul-sid row) tr))
                  (sp-trace-p pre) (sp-step-p e pre) (sp-target e pre)
                  (sp-chain :c1 (ul-sid row) pre)
                  (sp-commit-evidence e pre)
                  (r-corresponds e pre)
                  (r-earlier "opaque" client row xs)
                  (no-duplicatesp-equal (sp-map tr)))))
  :hints (("Goal" :use ((:instance ul-simulation (xs (cons (list :rx row) xs)))
                         (:instance r-byte-g1a (mech "opaque") (c :c1))
                         (:instance r-at-accept (mech "opaque") (c :c1))
                         (:instance r-actual-prefix (mech "opaque") (c :c1))
                         (:instance r-opaque-g1b (c :c1))
                         (:instance ul-target))
           :expand ((ul-order client clock (cons (list :rx row) xs)))
           :in-theory (e/d (r-point r-request sp-live ul-sid)
                           (ul-origin sp-record ul-order
                            r-n r-iv sp-box sp-target))))
  :rule-classes nil)
