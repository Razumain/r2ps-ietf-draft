;; W7.4c. The G5o accounting subject is the one installed slot.
;; Recover the same W7.4 release subject at every paid evaluation.
;; Only the seed reference and generation ordinal are external names.
(in-package "ACL2")
(include-book "oa-path")
(include-book "order")

(defund wo-subject (st client seed ordinal)
  (let* ((slot (h-slot-id client "opaque"))
         (gen (h-get :gen (h-row :slots slot st))))
    (list seed (h-get :ctx st) slot gen (nfix ordinal) (list :record-ref slot gen))))

(defun wo-releases (initial client xs seed ordinal s)
  (if (atom xs) t
    (let* ((x (car xs)) (row (cadr x)) (st (wc-last initial client (cdr xs))))
      (and (implies (eq (wc-kind client x st) :reserve)
                    (and (eq (car x) :rx) (r5-evaluation row)
                         (equal (r5-subject row seed ordinal) s)
                         (rc-release row) (rc-payment row)))
           (wo-releases initial client (cdr xs) seed ordinal s)))))

(local
 (defthm wo-staged
   (and (equal (h-get :ctx (h-stage st req now)) (h-get :ctx st))
        (equal (h-get :slots (h-stage st req now)) (h-get :slots st)))
   :hints (("Goal" :in-theory (enable h-stage h-expire h-finish h-delete)))))

(local
 (defthm wo-committed
   (implies (not (equal (h-get :op plan) :install))
            (and (equal (h-get :ctx (h-commit st req plan)) (h-get :ctx st))
                 (equal (h-get :slots (h-commit st req plan)) (h-get :slots st))))
   :hints (("Goal" :in-theory (enable h-commit h-finish h-delete h-save)))))

(local
 (defthm wo-admin
   (and (equal (h-get :ctx (h-unlock st client now permit)) (h-get :ctx st))
        (equal (h-get :slots (h-unlock st client now permit)) (h-get :slots st)))
   :hints (("Goal" :in-theory (enable h-unlock)))))

(local
 (defthm wo-preserved
   (let ((st (h-get :pre row)) (before (h-get :before row)) (post (h-get :post row)))
     (implies (and (r-real row) (not (equal (h-get :op row) :install)))
              (and (equal (h-get :ctx before) (h-get :ctx st))
                   (equal (h-get :slots before) (h-get :slots st))
                   (equal (h-get :ctx post) (h-get :ctx st))
                   (equal (h-get :slots post) (h-get :slots st)))))
   :hints (("Goal" :use (r-real-projections
                  (:instance wo-staged (st (h-get :pre row)) (req (h-get :req row))
                             (now (h-get :now row)))
                  (:instance wo-committed (st (h-get :before row)) (req (h-get :req row))
                             (plan (h-get :plan row))))
            :in-theory (e/d (r-enter h-handle h-handle-as h-process wp-at)
                             (r-real wo-staged wo-committed))))
   :rule-classes nil))

(local
 (defthm wo-rx-shape
   (let ((req (h-get :req row)))
     (implies (not (eq (wc-rx-kind client row) :outside))
              (and (not (equal (h-get :op row) :install))
                   (implies (eq (wc-rx-kind client row) :reserve)
                            (and (equal (h-get :client req) client)
                                 (equal (h-get :mech req) "opaque")
                                 (h-login req) (eq (h-get :op row) :start)
                                 (equal (h-get :phase req) "evaluate"))))))
   :hints (("Goal" :in-theory (e/d (wc-rx-kind h-opaque)
                                    (ul-lapse wc-valid ul-session h-final h-login))))
   :rule-classes nil))

(defthm wo-subject-row
  (let* ((row (cadr x)) (s (wo-subject st client seed ordinal)))
    (implies (wc-domain client x st)
             (and (equal (wo-subject (wc-post client x st) client seed ordinal) s)
                  (implies (eq (wc-kind client x st) :reserve)
                           (and (eq (car x) :rx) (r5-evaluation row)
                                (equal (r5-subject row seed ordinal) s)
                                (rc-release row) (rc-payment row))))))
  :hints (("Goal" :use ((:instance wo-preserved (row (cadr x)))
                         (:instance wo-rx-shape (row (cadr x)))
                         (:instance wc-reserve (row (cadr x))))
           :in-theory (e/d (wo-subject h-row r5-evaluation h-opaque r5-subject)
                           (r-real rc-release rc-payment h-login wc-book))))
  :rule-classes nil)

(local (in-theory (disable wc-post wc-kind wc-domain wc-book r5-evaluation
                           rc-release rc-payment r5-subject)))

(defthm wo-fixed-subject
  (let ((s (wo-subject initial client seed ordinal)))
    (implies (wo-path initial client xs)
             (and (equal (wo-subject (wc-last initial client xs) client seed ordinal) s)
                  (wo-releases initial client xs seed ordinal s))))
  :hints (("Goal" :induct (len xs))
          ("Subgoal *1/1" :expand (wo-releases initial client xs seed ordinal
                                                (wo-subject initial client seed ordinal))
                          :use ((:instance wo-subject-row
                                           (st (wc-last initial client (cdr xs)))
                                           (x (car xs))))))
  :rule-classes nil)

;; The SP simulation selects a subset of this receipt domain.
(defthm wo-from-history
  (implies (and (wc-history initial client clock xs)
                (h-account-params (h-get :params initial))
                (equal (wc-book client initial) (h-zero)))
           (wo-path initial client xs))
  :hints (("Goal" :induct (len xs)
           :in-theory (e/d (wc-domain) (wc-last wc-fold ul-at ul-open ul-admit))))
  :rule-classes nil)
