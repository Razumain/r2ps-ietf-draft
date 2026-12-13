; W7.4. Public deterministic W7.1/3 fixtures. Inspect the checked KE2
; output and the actual constrained N/K state. The projection counts the
; same start even on failed transmission. No actual provider is assumed.
(in-package "ACL2")
(include-book "ledger-transfer")
(include-book "../handlers/development-inputs")

(defun r5-example (st wire obs outcome)
  (let* ((row (r-step st wire (hc-time 1) obs))
         (s (r5-subject row :demo-seed 1))
         (p (h-get :params st))
         (post (h-get :post row))
         (tr (r5-extend s nil outcome)))
    (and (r5-cut row s nil p outcome)
         (equal (nth 3 s) *hd-gen0*)
         (r5-linked s tr p (h-row :policy *hd-slot* post))
         (r5-all s tr p)
         (equal (oa-count s tr) '(0 1 0 1))
         (equal (len (oa-history s tr)) 1)
         (equal (oa-find s (oa-ticket s (car tr)) (cdr tr)) (cdr tr))
         (equal (h-row :policy *hd-slot* post) '(0 0 1 0 (1 0 1 :released)))
         (if (eq outcome :continue)
             (and (stringp (h-get :reply row))
                  (hc-receive (wp-at 0 (hc-send 1 nil)) (h-get :reply row) (hc-time 1)))
           (eq (h-get :reply row) :transmit)))))

(assert-event
 (let* ((wire (wp-at 1 (hc-send 1 nil))) (obs (hd-observe 1 wire)))
   (and (r5-example (hd-init) wire obs :continue)
        (r5-example (hd-init) wire (h-put :iv nil obs) :stop))))
