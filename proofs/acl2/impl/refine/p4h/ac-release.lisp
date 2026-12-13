;; Classify releases from the service and returned plan, independently
;; of ph-operation, the ledger and the policy's decision.
(in-package "ACL2")
(include-book "ac-run")
(defund ph-give (slot req plan)
  (and (equal slot (h-current-id req)) (h-login req) (h-opaque req)
       (eq (h-get :op plan) :start)))
(local
 (defthm ph-not-start
   (and (not (eq (h-get :op (h-sign st req now obs)) :start))
        (not (eq (h-get :op (h-installation st req now obs)) :start))
        (not (eq (h-get :op (h-ke3 st req now obs)) :start))
        (not (eq (h-get :op (h-assertion st req now obs)) :start)))
   :hints (("Goal" :in-theory (enable h-sign h-installation h-ke3 h-assertion
                                       h-admission h-stop h-refuse h-deny)))))
(local
 (defthm ph-only-start
  (let ((plan (h-decide st req now obs expected)))
    (implies (eq (h-get :op plan) :start)
             (equal plan (h-start st req now obs))))
  :hints (("Goal" :use ph-not-start
           :in-theory (e/d (h-decide h-exchange) (ph-not-start h-allowed h-authority-error))))
  :rule-classes nil))
(local (in-theory (disable h-pending h-provider h-login h-opaque h-first-body h-first-ok
                           h-first-result h-allowed h-admission h-current-id h-read)))
(defthm ph-both-directions
  (let ((d (h-decide st req now obs expected)))
    (iff (ph-give slot req d) (equal (ph-kind slot d req now obs) :reserve)))
  :hints (("Goal" :use (ph-actual-source ph-only-start h-ke2-commits-charge)
           :in-theory (enable ph-source ph-kind ph-operation ph-write ph-give)))
  :rule-classes nil)
(defthm ph-release-site
  (let* ((d (h-decide st req now obs expected)) (p (h-first-result req now obs))
         (s (h-ledger st req)) (params (h-get :params st)))
    (implies (ph-give slot req d)
             (and (h-nonempty-bytes (h-get :ke2 p))
                  (equal (h-get :body d) (h-first-body req p))
                  (h-account :reserve s params)
                  (equal (po-c (h-charge-ticket s params)) (+ 1 (po-c s)))
                  (equal (h-row :policy slot (h-commit st req d))
                         (h-account :reserve s params)))))
  :hints (("Goal" :use (ph-only-start h-ke2-commits-charge
                         (:instance h-account-charge-before-release
                           (s (h-ledger st req)) (p (h-get :params st))))
           :in-theory (enable ph-give h-start h-first-result h-first-ok h-ledger)))
  :rule-classes nil)

;; The archive is proof history, not another handler table. It retains
;; the one original KE2 for each committed occurrence, even on send failure.
(defund ph-offer (slot x st)
  (let* ((now (caddr x)) (obs (cadddr x))
         (req (ph-entered st (cadr x) now obs))
         (plan (h-decide (h-stage st req now) req now obs (nth 4 x))))
    (and (eq (car x) :rx) req (ph-give slot req plan)
         (list (h-get :ke2 (h-first-result req now obs))))))
(defthm ph-paid-iff
  (iff (ph-offer slot x st) (equal (ph-observe slot x st) :reserve))
  :hints (("Goal" :use ((:instance ph-both-directions
     (st (h-stage st (ph-entered st (cadr x) (caddr x) (cadddr x)) (caddr x)))
     (req (ph-entered st (cadr x) (caddr x) (cadddr x))) (now (caddr x))
     (obs (cadddr x)) (expected (nth 4 x))))
     :in-theory (enable ph-offer ph-observe ph-rx-kind ph-lift))))
