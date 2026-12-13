;; Real wire data with the development attachments, plus a separate
;; logical theorem about the explicit resulting service word.
(in-package "ACL2")
(include-book "script")
(include-book "fixture")
(include-book "../witness")

(r-freeze *wc-sample* (wf-path))
(r-freeze *wc-fixed-tr* (wc-alpha (wf-init) *ci-client* nil *wc-sample*))

(defun wc-example (tr p)
  (and (equal (len tr) 17)
       (sp-nk-valid tr p)
       (equal (wc-tickets :evaluate-request tr) '((1 12) (0 6) (0 1)))
       (equal (wc-tickets :release tr) '((1 12) (0 6) (0 1)))
       (equal (wc-tally (sp-nk-state :c1 (nthcdr 12 tr) p)) '(0 0 1))
       (equal (wc-tally (sp-nk-state :c1 (nthcdr 7 tr) p)) '(0 0 2))
       (equal (wc-tally (sp-nk-state :c1 (nthcdr 6 tr) p)) '(0 1 2))
       (equal (wc-tally (sp-nk-state :c1 (nthcdr 2 tr) p)) '(0 1 3))
       (equal (wc-tally (sp-nk-state :c1 tr p)) '(1 0 0))))

(defun wc-trial (initial client xs)
  (let* ((tr (wc-alpha initial client nil xs)) (p (h-get :params initial)))
    (and (wc-one initial client xs (cadr (nth 6 xs)) (cadr (nth 5 xs))
                 (cadr (nth 4 xs)) (cadr (nth 3 xs)) (cadr (nth 2 xs))
                 (cadr (nth 1 xs)) (cadar xs))
         (wc-nk initial client nil xs)
         (equal (wc-ops initial client xs) *wc-complete*)
         (equal p '(2 . 6))
         (equal (len (rc-events xs)) 3)
         (equal tr *wc-fixed-tr*)
         (wc-example tr p)
         (wc-covered initial client nil xs :demo-seed 1)
         (wc-covered initial client nil (cdr xs) :demo-seed 1))))

(assert-event (wc-trial (wf-init) *ci-client* *wc-sample*))
(defthm wc-nonvacuous
  (wc-example *wc-fixed-tr* '(2 . 6))
  :rule-classes nil)
