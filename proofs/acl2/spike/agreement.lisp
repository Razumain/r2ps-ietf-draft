; W3.2 slice only, GOALS 61b1cd6 G1a. Occurrences are trace suffixes.
(in-package "ACL2")
(include-book "trace")

; Only the signing path has to remain honest through this acceptance.
; Key disclosure is deliberately not excluded.
(defun sp-target (e tr)
  (and (eq (car e) :accept) (sp-protected (cadr e) tr)))
(defun sp-select (e tr) (sp-find (sp-event-q e) tr))
(defun sp-map (tr)
  (if (atom tr) nil
    (let ((tail (sp-map (cdr tr))))
      (if (sp-target (car tr) (cdr tr))
          (cons (sp-select (car tr) (cdr tr)) tail) tail))))

(defthm sp-accept-verified
  (implies (sp-accept-ok e tr)
           (and (equal (nth 6 e) (sp-box (cadr e) (caddr e) (cadddr e)
                                         (nth 4 e) (nth 5 e)))
                (ds-check (nth 6 e) (sp-frame tr))
                (sp-new (cadr e) (nth 4 e) tr)
                (sp-live (cadr e) (caddr e) tr)
                (member-equal (list :received (nth 6 e)) tr)))
  :hints (("Goal" :in-theory (e/d (sp-accept-ok)
                                    (sp-live sp-new sp-box sp-frame ds-check))))
  :rule-classes nil)

(defthm sp-sender
  (implies (and (sp-trace-p tr) (sp-target e tr) (sp-step-p e tr))
           (sp-select e tr))
  :hints (("Goal" :use (sp-accept-verified
                        (:instance sp-unforgeable
                          (c (cadr e)) (sid (caddr e)) (d (cadddr e))
                          (n (nth 4 e)) (iv (nth 5 e))))
           :in-theory (disable sp-trace-p sp-protected sp-shapes sp-q
                               sp-find ds-check sp-frame sp-box sp-live sp-new)))
  :rule-classes nil)

(defthm sp-g1a-agreement-slice
  (implies (and (sp-trace-p tr) (sp-target e tr) (sp-step-p e tr))
           (let ((occ (sp-select e tr)))
             (and (consp occ) (sp-occurs occ tr)
                  (< (len (cdr occ)) (len tr))
                  (equal (caar occ) :send)
                  (equal (sp-event-q (car occ)) (sp-event-q e))
                  (equal (nth 6 e) (sp-box (cadr e) (caddr e) (cadddr e)
                                            (nth 4 e) (nth 5 e))))))
  :hints (("Goal" :use (sp-sender sp-accept-verified
                        (:instance sp-find-exact (xs tr) (q (sp-event-q e))))
           :in-theory (disable sp-trace-p sp-protected sp-find sp-occurs
                               sp-event-q sp-box ds-check sp-frame sp-new sp-live)))
  :rule-classes nil)

; Prove injectivity on occurrence identities. Equality of selected
; occurrences forces the same authenticated client and timestamp/nonce.
(defthm sp-same-selection
  (implies (and (sp-select e tr)
                (equal (sp-select e tr) (sp-select other past)))
           (and (equal (cadr e) (cadr other))
                (equal (nth 4 e) (nth 4 other))))
  :hints (("Goal" :use ((:instance sp-find-exact (xs tr) (q (sp-event-q e)))
                        (:instance sp-find-exact (xs past) (q (sp-event-q other))))
           :in-theory (disable sp-find sp-input sp-data sp-hash sp-h2 sp-occurs)))
  :rule-classes nil)

(in-theory (disable sp-select sp-target))
(defthm sp-prior-use
  (implies (and (sp-select e tr) (member-equal (sp-select e tr) (sp-map xs)))
           (sp-earlier (cadr e) (nth 4 e) xs))
  :hints (("Goal" :induct (sp-map xs) :in-theory (enable sp-target))
          (and stable-under-simplificationp
               '(:use ((:instance sp-same-selection (other (car xs)) (past (cdr xs)))))))
  :rule-classes nil)
(defthm sp-new-selection
  (implies (and (sp-trace-p tr) (sp-step-p e tr) (sp-target e tr))
           (not (member-equal (sp-select e tr) (sp-map tr))))
  :hints (("Goal" :use (sp-sender sp-accept-verified
                        (:instance sp-prior-use (xs tr))
                        (:instance sp-fresh-input (c (cadr e)) (n (nth 4 e))))
           :in-theory (e/d (sp-target)
                           (sp-trace-p sp-new sp-earlier sp-protected sp-map
                            sp-box sp-live ds-check sp-frame)))))
(defthm sp-g1a-injective-slice
  (implies (sp-trace-p tr)
           (no-duplicatesp-equal (sp-map tr)))
  :hints (("Goal" :induct (sp-map tr))))
