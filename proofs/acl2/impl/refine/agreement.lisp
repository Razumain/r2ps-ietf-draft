;; Pull correspondence back to a real endpoint emission in the earlier
;; concrete prefix. A re-sealed valid JWS need not have the same IV.
(in-package "ACL2")
(include-book "profile")

(defun r-earlier (mech client row xs)
  (if (atom xs) nil
    (or (and (eq (caar xs) :emit) (r-sign-row mech client (cadar xs))
             (equal (r-label (cadar xs)) (r-label row)))
        (r-earlier mech client row (cdr xs)))))

(local (in-theory (disable r-point r-sign-row sp-event-q sp-select sp-target
                            sp-record sp-occurs sp-step-p fi-step fp-valid
                            sp-trace-p fi-valid r-alpha r-accept-prefix
                            sp-box sp-map fp-observed r-calls sp-protected)))

(local
 (defthm r-logged-match
   (implies (and (r-logged mech client c clock e xs)
                 (equal (sp-event-q e) (sp-event-q (r-request :accept c row clock))))
            (r-earlier mech client row xs))
   :hints (("Goal" :induct (r-logged mech client c clock e xs))
           ("Subgoal *1/2" :use ((:instance r-actual-match (sender (cadar xs))))))
   :rule-classes nil))

(defun r-corresponds (e tr)
  (let ((occ (sp-select e tr)))
    (and (consp occ) (sp-occurs occ tr)
         (< (len (cdr occ)) (len tr))
         (eq (caar occ) :send)
         (equal (sp-event-q (car occ)) (sp-event-q e))
         (sp-record (caddr e) (cdr occ))
         (equal (sp-record (caddr e) (cdr occ)) (sp-record (caddr e) tr))
         (no-duplicatesp-equal (sp-map (cons e tr))))))

(local
 (defthm r-opaque-agrees
   (implies (and (sp-trace-p tr) (sp-target e tr) (sp-step-p e tr))
            (r-corresponds e tr))
   :hints (("Goal" :use (sp-g1a-agreement-slice sp-g1a-record-slice
                        (:instance sp-g1a-injective-slice (tr (cons e tr))))
            :in-theory (e/d (sp-trace-p) (sp-g1a-injective-slice))))
   :rule-classes nil))

(local
 (defthm r-fi-agrees
   (implies (and (fp-valid p tr rows) (sp-target e tr) (fi-step e tr))
            (and (r-corresponds e tr) (fp-agreement p e tr rows)))
   :hints (("Goal" :use fp-g1a :in-theory (enable fp-agreement)))
   :rule-classes nil))

(defthm r-mapped-agreement
  (let ((e (r-request :accept c row clock))
        (tr (r-accept-prefix mech client c clock row xs)))
    (implies (and (r-point initial mech client c clock row xs)
                  (sp-target e tr) (fp-profile p))
             (and (r-corresponds e tr)
                  (implies (not (equal mech "opaque"))
                           (fp-agreement p e tr (r-calls p tr))))))
  :hints (("Goal" :use (r-at-accept
                    (:instance r-opaque-agrees (e (r-request :accept c row clock))
                      (tr (r-accept-prefix mech client c clock row xs)))
                    (:instance r-fi-agrees (e (r-request :accept c row clock))
                      (tr (r-accept-prefix mech client c clock row xs))
                      (rows (r-calls p (r-accept-prefix mech client c clock row xs)))))
           :in-theory (e/d (fp-valid) (r-corresponds fp-profile))))
  :rule-classes nil)

(defthm r-byte-g1a
  (let* ((e (r-request :accept c row clock))
         (tr (r-accept-prefix mech client c clock row xs))
         (occ (sp-select e tr)))
    (implies (and (r-point initial mech client c clock row xs) (sp-target e tr))
             (and (r-earlier mech client row xs)
                  (r-logged mech client c clock (car occ) xs)
                  (r-corresponds e tr))))
  :hints (("Goal" :use ((:instance r-mapped-agreement (p :platform))
                  (:instance r-send-source
                    (occ (sp-select (r-request :accept c row clock)
                             (r-accept-prefix mech client c clock row xs)))
                    (packet (nth 6 (r-request :accept c row clock))))
                  (:instance r-logged-match
                    (e (car (sp-select (r-request :accept c row clock)
                                 (r-accept-prefix mech client c clock row xs))))))
           :in-theory (e/d (r-accept-prefix) (r-earlier r-logged))))
  :rule-classes nil)

(defthm r-injective-history
  (implies (r-trace initial mech client c clock xs)
           (no-duplicatesp-equal (sp-map (r-alpha mech client c clock xs))))
  :hints (("Goal" :use (r-induction
               (:instance sp-g1a-injective-slice (tr (r-alpha mech client c clock xs)))
               (:instance fp-injective (tr (r-alpha mech client c clock xs))))
           :in-theory (disable r-induction r-coupled r-concrete sp-g1a-injective-slice
                               fp-injective)))
  :rule-classes nil)
