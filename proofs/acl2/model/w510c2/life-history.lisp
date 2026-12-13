;; The Phase 4 H spent-session cut also survives the three extended calls.
(in-package "ACL2")
(include-book "life-block")
(include-book "life-displace")

(local
 (defthm c2-life-insert-preserves-spent
   (implies (h7-spent-sid sid st)
            (h7-spent-sid sid (h-insert st req now)))
   :hints (("Goal" :in-theory (enable h7-spent-sid h-row)))))

(local
 (defthm c2-life-delete-session-preserves-spent
   (implies (and (h-state-p st) (h7-spent-sid sid st))
            (h7-spent-sid sid (h-delete :sessions key st)))
   :hints (("Goal" :in-theory (enable h7-spent-sid h-state-p h-delete h-row)))))

(local
 (defthm c2-life-delete-run-preserves-spent
   (implies (h7-spent-sid sid st)
            (h7-spent-sid sid (h-delete :runs key st)))
   :hints (("Goal" :in-theory (enable h7-spent-sid h-delete h-row)))))

(local
 (defthm c2-life-pending-lookup
   (implies (and (alistp rows) sid (not (h7-pending-sid sid rows)))
            (not (equal (h-get :sid (h-get key rows)) sid)))
   :hints (("Goal" :induct (h7-pending-sid sid rows)
            :in-theory (enable h-get h-map)))))

(local
 (defthm c2-life-finish-preserves-spent
   (implies (and (h-state-p st) (h7-spent-sid sid st))
            (h7-spent-sid sid (h-finish st req args)))
   :hints (("Goal" :use ((:instance c2-life-pending-lookup
                                     (rows (h-get :runs st)) (key (h-run-key req))))
            :in-theory (e/d (h7-spent-sid h-state-p h-finish h-row h-pending h-delete)
                             (c2-life-pending-lookup))))))

(local
 (defthm c2-life-block-preserves-spent
   (implies (and (h-state-p st) (h7-spent-sid sid st))
            (h7-spent-sid sid (c2-life-block st client now permit)))
   :hints (("Goal" :in-theory
            (enable c2-life-block h-evict h7-spent-sid h-state-p h-row)))))

(local
 (defthm c2-life-end-preserves-spent
   (implies (and (h-state-p st) (h7-spent-sid sid st))
            (h7-spent-sid sid (c2-life-end st req now checked)))
   :hints (("Goal" :in-theory (enable c2-life-end)))))

(local
 (defthm c2-life-displace-preserves-spent
   (implies (and (h-state-p st) (h7-spent-sid sid st))
            (h7-spent-sid sid (c2-life-displace st req now obs old allow-replace)))
   :hints (("Goal" :use c2-life-displacement-plan-ops
            :in-theory (enable c2-life-displace h-commit)))))

(defthm c2-life-new-calls-preserve-spent
  (implies (and (h-state-p st) (h7-spent-sid sid st))
           (and (h7-spent-sid sid (c2-life-block st client now permit))
                (h7-spent-sid sid (c2-life-end st req now checked))
                (h7-spent-sid sid (c2-life-displace st req now obs old allow-replace))))
  :rule-classes nil)

;; These symbols select calls in a proof schedule and carry no wire data.
(defund c2-life-call (st input)
  (case (car input)
    (c2-life-block (c2-life-block st (nth 1 input) (nth 2 input) (nth 3 input)))
    (c2-life-end (c2-life-end st (nth 1 input) (nth 2 input) (nth 3 input)))
    (c2-life-displace (c2-life-displace st (nth 1 input) (nth 2 input)
                                      (nth 3 input) (nth 4 input) (nth 5 input)))
    (otherwise (h7-call st input))))

(defun c2-life-run (st inputs)
  (if (atom inputs) st
    (c2-life-run (c2-life-call st (car inputs)) (cdr inputs))))

(local
 (defthm c2-life-one-call-preserves-spent
   (implies (and (h-state-p st) (h7-spent-sid sid st))
            (and (h-state-p (c2-life-call st input))
                 (h7-spent-sid sid (c2-life-call st input))))
   :hints (("Goal" :use ((:instance h7-spent-history (inputs (list input)))
                         (:instance c2-life-new-calls-preserve-spent
                                    (client (nth 1 input)) (req (nth 1 input))
                                    (now (nth 2 input)) (permit (nth 3 input))
                                    (checked (nth 3 input)) (obs (nth 3 input))
                                    (old (nth 4 input)) (allow-replace (nth 5 input))))
            :in-theory (enable c2-life-call)))))

(defthm c2-life-spent-history
  (implies (and (h-state-p st) (h7-spent-sid sid st))
           (and (h-state-p (c2-life-run st inputs))
                (h7-spent-sid sid (c2-life-run st inputs))))
  :hints (("Goal" :induct (c2-life-run st inputs))))

(defthm c2-life-late-receipt-from-any-suffix
  (let ((post (c2-life-run st inputs)))
    (implies (and (h-state-p st) (h7-spent-sid sid st)
                  (eq (h-get :mode obs) :2fa) (equal (h-get :sid obs) sid))
             (and (not (h-t-session-key post sid))
                  (not (consp (h-read post wire now obs)))
                  (equal (car (h-handle-as post wire now obs expected)) post))))
  :hints (("Goal" :use (c2-life-spent-history
                         (:instance h7-missing-session-receipt (st (c2-life-run st inputs))))
           :in-theory (e/d (h7-spent-sid) (c2-life-spent-history))))
  :rule-classes nil)

(defthm c2-life-deferred-receipt-from-any-suffix
  (let* ((post (c2-life-run st inputs))
         (staged (h-stage post req now)))
    (implies (and (h-state-p st) (h7-spent-sid sid st)
                  (eq (h-get :mode req) :2fa) (equal (h-get :sid req) sid))
             (and (eq (h-get :op (h-decide staged req now obs expected)) :deny)
                  (equal (car (h-process post req now obs expected)) staged))))
  :hints (("Goal" :use (c2-life-spent-history
                         (:instance h7-missing-session-before-decision
                                    (st (c2-life-run st inputs))))
           :in-theory (e/d (h7-spent-sid) (c2-life-spent-history))))
  :rule-classes nil)
