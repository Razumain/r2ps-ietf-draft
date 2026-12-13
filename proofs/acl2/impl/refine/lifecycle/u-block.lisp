(in-package "ACL2")
(include-book "u-index")

;; Split the physical classification from the proof of enabledness.
(defun ul-chunk (k row clock tr)
  (case k
    (:start (r-opaque-start row :c1 clock tr))
    (:finish (r-opaque-finish row :c1 tr))
    (:send (list (r-request :send :c1 row clock)))
    (:sign (r-touch :c1 row clock))
    (otherwise nil)))

(local (defthm ul-final-list
  (true-listp (r-opaque-finish row c tr))
  :hints (("Goal" :in-theory (e/d (r-opaque-finish r-task-view) (h-provider sp-phase h-pending po-i))))))

(defthm ul-block
  (implies (not (eq (ul-kind client x) :other))
           (equal (r-block "opaque" client :c1 clock x tr)
                  (ul-chunk (ul-kind client x) (cadr x) clock tr)))
  :hints (("Goal" :in-theory
            (e/d (ul-kind r-block r-login r-expiry-view ul-lapse)
                  (h-login r-sign-row h-pending r-opaque-start
                   r-opaque-finish r-touch sp-phase)))))

(local (in-theory (e/d
 (sp-phase sp-insertion sp-record sp-shape r-opaque-window
  r-common-window r-schedule r-local-checks r-fresh r-eligible r-iv-unique
  sp-account-step sp-client sp-honest ul-sync ul-active ul-chunk)
 (ul-id ul-end ul-session ul-sid r-label r-header r-iv sp-rid sp-hits
  sp-unused-epk sp-unused-iv sp-current sp-box h-pending po-i h-ledger
  h-provider r-fido-window))))

(defthm ul-open-step
  (let ((block (ul-chunk :start row clock tr)))
    (implies (and (ul-sync s tr) (ul-open row s clock))
             (and (r-local-checks "opaque" block tr)
                  (ul-sync (ul-next :start row s) (append block tr)))))
  :hints (("Goal" :use ((:instance ul-current (n (len tr)))
                         (:instance ul-new-nonce (n (r-n row clock)) (c :c1)
                                    (now (len tr))))
           :in-theory (enable ul-open r-opaque-start ul-a ul-b r-n)))
  :rule-classes nil)

(defthm ul-admit-step
  (let ((block (ul-chunk :finish row clock tr)))
    (implies (and (ul-sync s tr) (ul-admit row s))
             (and (r-local-checks "opaque" block tr)
                  (ul-sync (ul-next :finish row s) (append block tr)))))
  :hints (("Goal" :use ((:instance ul-new-id (sid (ul-id row))))
           :in-theory (enable ul-admit r-task-view r-opaque-finish
                              ul-id ul-end ul-session)))
  :rule-classes nil)

(defthm ul-emit-step
  (let ((block (ul-chunk :send row clock tr)))
    (implies (and (ul-sync s tr) (ul-emit row s))
             (and (r-local-checks "opaque" block tr)
                  (ul-sync (ul-next :send row s) (append block tr)))))
  :hints (("Goal" :in-theory (enable ul-emit r-request ul-sid)))
  :rule-classes nil)

(defthm ul-commit-step
  (let ((block (ul-chunk :sign row clock tr))
        (e (r-request :accept :c1 row clock)))
    (implies (and (ul-sync s tr) (ul-commit row s clock)
                  (r-envelope e (cons (list :received (nth 6 e)) tr)))
             (and (r-local-checks "opaque" block tr)
                  (ul-sync (ul-next :sign row s) (append block tr)))))
  :hints (("Goal" :use ((:instance ul-current (n (+ 1 (len tr))))
                         (:instance ul-new-nonce (n (r-n row clock)) (c :c1)
                                    (now (+ 1 (len tr)))))
           :in-theory (e/d (ul-commit r-receipt r-request r-touch ul-sid r-n)
                            (r-envelope))))
  :rule-classes nil)
