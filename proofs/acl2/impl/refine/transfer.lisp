;; G1a/b per receipt at every chronological prefix.
(in-package "ACL2")
(include-book "origin")

(defun r-accept-prefix (mech client c clock row xs)
  (let ((e (r-request :accept c row clock)))
    (cons (list :received (nth 6 e)) (r-alpha mech client c clock xs))))

(defun r-accepted (mech client c row)
  (and (eq (h-get :op row) :sign) (r-sign-row mech client row) (sp-client c)))

(defun r-point (initial mech client c clock row xs)
  (and (r-accepted mech client c row)
       (r-trace initial mech client c clock (cons (list :rx row) xs))))

(local (in-theory (disable r-sign-row sp-client sp-target sp-select sp-step-p
                            fi-step sp-event-q sp-record sp-occurs sp-box sp-map
                            r-alpha r-concrete r-coupled r-logged r-block
                            sp-commit-evidence fp-agreement fp-server fp-profile
                            fi-created fp-valid sp-trace-p fi-valid)))

(defthm r-actual-prefix
  (implies (r-accepted mech client c row)
           (let* ((e (r-request :accept c row clock))
                  (tr (r-accept-prefix mech client c clock row xs)))
             (equal (r-alpha mech client c clock (cons (list :rx row) xs))
                    (list* (list :close (caddr e)) e tr))))
  :hints (("Goal" :expand ((r-alpha mech client c clock (cons (list :rx row) xs)))
           :in-theory (enable r-block)))
  :rule-classes nil)

(defthm r-sign-tag
  (equal (car (r-request :accept c row clock)) :accept)
  :hints (("Goal" :in-theory (enable r-request))))

(defthm r-at-accept
  (let ((e (r-request :accept c row clock))
        (tr (r-accept-prefix mech client c clock row xs)))
    (implies (r-point initial mech client c clock row xs)
             (and (eq (car e) :accept)
                  (if (equal mech "opaque")
                      (and (sp-trace-p tr) (sp-step-p e tr))
                    (and (fi-valid tr) (fi-step e tr))))))
  :hints (("Goal" :use (r-actual-prefix
                         (:instance r-induction (xs (cons (list :rx row) xs))))
           :in-theory (e/d (sp-trace-p fi-valid)
                           (r-induction r-accept-prefix)))
          ("Goal'" :in-theory (enable r-request sp-trace-p fi-valid)))
  :rule-classes nil)

(defthm r-opaque-g1b
  (let ((e (r-request :accept c row clock))
        (tr (r-accept-prefix "opaque" client c clock row xs)))
    (implies (r-point initial "opaque" client c clock row xs)
             (and (sp-chain c (h-get :sid (h-get :req row)) tr)
                  (sp-commit-evidence e tr))))
  :hints (("Goal" :use ((:instance r-at-accept (mech "opaque"))
                         (:instance sp-commit-safe
                           (e (r-request :accept c row clock))
                           (xs (r-accept-prefix "opaque" client c clock row xs)))
                         (:instance sp-g1b-slice
                           (e (r-request :accept c row clock))
                           (tr (r-accept-prefix "opaque" client c clock row xs))))
           :in-theory (e/d (r-request)
                   (r-accept-prefix r-point sp-chain sp-commit-safe sp-verify
                    r-iv sp-current sp-hits sp-earlier r-n))))
  :rule-classes nil)
(defthm r-profile-step
  (let ((e (r-request :accept c row clock))
        (tr (r-accept-prefix "fido2" client c clock row xs)))
    (implies (and (r-point initial "fido2" client c clock row xs) (fp-profile p))
             (and (fp-valid p tr (r-calls p tr)) (fi-step e tr))))
  :hints (("Goal" :use ((:instance r-at-accept (mech "fido2")))
           :in-theory (e/d (fp-valid) (r-accept-prefix r-point))))
  :rule-classes nil)

(defthm r-fido-g1b
  (let ((e (r-request :accept c row clock))
        (tr (r-accept-prefix "fido2" client c clock row xs)))
    (implies (and (r-point initial "fido2" client c clock row xs)
                  (fp-profile p) (fi-created (car (sp-record (caddr e) tr))))
             (fp-server p e tr (r-calls p tr))))
  :hints (("Goal" :use (r-profile-step
                         (:instance fp-g1b-fido2
                           (tr (r-accept-prefix "fido2" client c clock row xs))
                           (rows (r-calls p (r-accept-prefix "fido2" client c clock row xs)))
                           (e (r-request :accept c row clock))))
           :in-theory (disable r-accept-prefix r-point)))
  :rule-classes nil)
