(in-package "ACL2")
(include-book "start")
(include-book "settle")
(include-book "expiry")

(local
 (defthm wc-params-kept
   (equal (h-get :params (h-commit st req plan)) (h-get :params st))
   :hints (("Goal" :in-theory (enable h-commit h-save h-finish h-swap h-evict h-delete)))))

(local (in-theory (disable r-real wc-book wc-scope ul-lapse wc-valid
                           h-pending r-enter h-decide h-handle h-read h-stage
                           h-commit ul-session rc-release rc-payment h-final)))

(local
 (defthm wc-early
   (implies (and (r-real row) (eq (h-get :op row) :early))
            (equal (h-get :post row) (h-get :pre row)))
   :hints (("Goal" :use (r-real-projections re-early)
            :in-theory (enable rr-enter r-enter h-decide h-exchange h-start
                     h-ke3 h-assertion h-admission h-sign h-installation)))))

(defthm wc-parameters
  (implies (and (r-real row) (wc-scope client (h-get :req row)))
           (equal (h-get :params (h-get :post row))
                  (h-get :params (h-get :pre row))))
  :hints (("Goal" :use (wc-before r-real-commit)))
  :rule-classes nil)

(local
 (defthm wc-rx-class
   (let ((k (wc-rx-kind client row)))
     (implies (not (eq k :outside))
              (and (or (wc-scope client (h-get :req row))
                       (eq (h-get :op row) :early))
                   (cond ((not k)
                          (or (eq (h-get :op row) :early)
                              (and (eq (h-get :op row) :deny) (not (ul-lapse row)))))
                         ((eq k :expire)
                          (and (eq (h-get :op row) :deny) (ul-lapse row)))
                         (t (and (member-eq k '(:reserve :failure :success))
                                 (not (ul-lapse row))
                                 (not (eq (h-get :op row) :early))))))))
   :hints (("Goal" :in-theory (enable wc-rx-kind)))
   :rule-classes nil))

(defthm wc-actual-row
  (let* ((k (wc-rx-kind client row)) (st (h-get :pre row)) (post (h-get :post row))
         (s (wc-book client st)) (p (h-get :params st)))
    (implies (and (r-real row) (not (eq k :outside)))
             (and (equal (h-get :params post) p)
                  (if k
                      (and (h-account k s p)
                           (equal (wc-book client post) (h-account k s p)))
                    (equal (wc-book client post) s)))))
  :hints (("Goal" :use (wc-rx-class wc-before wc-parameters re-deny wc-reserve wc-settle)
           :cases ((eq (wc-rx-kind client row) :reserve)
                   (eq (wc-rx-kind client row) :expire)
                   (not (wc-rx-kind client row)))))
  :rule-classes nil)

(defthm wc-physical-step
  (let* ((post (wc-post client x st)) (s (wc-book client st)) (p (h-get :params st))
         (k (wc-kind client x st)))
    (implies (wc-domain client x st)
             (and (equal (h-get :params post) p)
                  (equal (wc-book client post) (wc-physical client x st))
                  (implies k (and (member-eq k '(:reserve :failure :expire :unlock :success))
                                  (h-account k s p))))))
  :hints (("Goal" :use ((:instance wc-actual-row (row (cadr x)))
                         (:instance wc-rx-class (row (cadr x)))
                         (:instance wc-unlock (now (cadr x)) (permit (caddr x))))
           :in-theory (disable h-local-scope wc-subject)))
  :rule-classes nil)
