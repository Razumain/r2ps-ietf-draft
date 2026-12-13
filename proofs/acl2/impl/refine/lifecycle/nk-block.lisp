; W7.4b. Discharge NK permit checks on the actual SP chunks, not
; a separate accounting trace. The counters and phases are derived.
(in-package "ACL2")
(include-book "nk-state")


(local
 (defthm ul-nk-charge
   (let* ((e (list :evaluate-request 0 r t))
          (a (nk-step e ledger p))
          (f (list :release 0 r t))
          (b (nk-step f a p)))
     (implies (and (equal (nk-epoch ledger) 0)
                   (not (nk-phase ledger))
                   (equal (nk-short ledger) 0)
                   (equal (po-c ledger) 0) (equal (po-u ledger) 0)
                   (natp r) (< (nk-serial ledger) r))
              (and (nk-admit e ledger p)
                   (nk-admit f a p)
                   (equal (nk-serial b) r)
                   (equal (nk-epoch b) 0)
                   (equal (nk-phase b) :released)
                   (equal (nk-short b) 1)
                   (equal (po-c b) 1)
                   (equal (po-u b) 0))))
   :hints (("Goal" :in-theory (enable nk-admit nk-step nk-update nk-phase
                                       nk-short nk-epoch nk-serial po-c po-u po-data po-move)))
   :rule-classes nil))

(local
 (defthm ul-nk-success
   (let* ((e (list :success 0 r t))
          (b (nk-step e ledger p)))
     (implies (and (equal (nk-epoch ledger) 0)
                   (equal (nk-phase ledger) :released)
                   (equal (nk-serial ledger) r))
              (and (nk-admit e ledger p)
                   (equal (nk-serial b) r)
                   (equal (nk-epoch b) 0)
                   (not (nk-phase b))
                   (equal (nk-short b) 0)
                   (equal (po-c b) 0)
                   (equal (po-u b) 0))))
   :hints (("Goal" :in-theory (enable nk-admit nk-step nk-update nk-phase
                                       nk-short nk-epoch nk-serial po-c po-u po-data po-move)))
   :rule-classes nil))

(local (in-theory
        (e/d (ul-chunk ul-next ul-nk-sync ul-epoch-ok
               sp-nk-state sp-action sp-nk-permits sp-nk-conform sp-phase)
             (nk-admit nk-step nk-update nk-phase nk-short nk-epoch nk-serial
               po-c po-u po-data po-move
              h-ledger h-pending h-provider r-label r-header r-iv r-n sp-box
              ul-id ul-end ul-sid ul-a ul-b ul-draw ul-clock-ok nk-n nk-k))))

(defthm ul-nk-start
  (let ((next (append (ul-chunk :start row clock tr) tr)))
    (implies (and (ul-nk-sync s tr p) (sp-nk-conform tr p)
                  (ul-open row s clock) (ul-epoch-ok :start row))
             (and (ul-nk-sync (ul-next :start row s) next p)
                  (sp-nk-conform next p))))
  :hints (("Goal" :use ((:instance ul-nk-charge
                          (ledger (sp-nk-state :c1 tr p)) (r (+ 1 (len tr)))))
           :in-theory (enable r-opaque-start)))
  :rule-classes nil)

(defthm ul-nk-finish
  (let ((next (append (ul-chunk :finish row clock tr) tr)))
    (implies (and (ul-nk-sync s tr p) (sp-nk-conform tr p)
                  (ul-admit row s) (ul-epoch-ok :finish row))
             (and (ul-nk-sync (ul-next :finish row s) next p)
                  (sp-nk-conform next p))))
  :hints (("Goal" :use ((:instance ul-nk-success
                          (ledger (sp-nk-state :c1 tr p)) (r (caddr (sp-phase :c1 tr)))))
           :in-theory (enable r-opaque-finish r-task-view ul-session)))
  :rule-classes nil)

(defthm ul-nk-send
  (let ((next (append (ul-chunk :send row clock tr) tr)))
    (implies (and (ul-nk-sync s tr p) (sp-nk-conform tr p)
                  (ul-emit row s) (ul-epoch-ok :send row))
             (and (ul-nk-sync (ul-next :send row s) next p)
                  (sp-nk-conform next p))))
  :hints (("Goal" :in-theory (enable r-request)))
  :rule-classes nil)

(defthm ul-nk-sign
  (let ((next (append (ul-chunk :sign row clock tr) tr)))
    (implies (and (ul-nk-sync s tr p) (sp-nk-conform tr p)
                  (ul-commit row s clock) (ul-epoch-ok :sign row))
             (and (ul-nk-sync (ul-next :sign row s) next p)
                  (sp-nk-conform next p))))
  :hints (("Goal" :in-theory (enable r-touch r-request)))
  :rule-classes nil)
