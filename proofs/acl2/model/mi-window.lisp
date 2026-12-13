; A2. Filter the insertion history at server time. Only current entries
; contribute. No allocation of a permanent set of used nonces.
(in-package "ACL2")
(include-book "fido/server")
(defun mi-retained (now xs)
  (if (atom xs) nil
    (let ((n (sp-insertion (car xs))))
      (if (sp-current n now)
          (cons (sp-rid (cadar xs) n) (mi-retained now (cdr xs)))
        (mi-retained now (cdr xs))))))
(defun mi-count (rid xs)
  (if (atom xs) 0 (+ (if (equal (car xs) rid) 1 0) (mi-count rid (cdr xs)))))
(defthm mi-retention
  (equal (sp-hits rid now xs) (mi-count rid (mi-retained now xs)))
  :hints (("Goal" :induct (mi-retained now xs)
           :in-theory (e/d (sp-hits) (sp-insertion sp-current sp-rid)))))
(defun mi-input (e)
  (sp-input (cadr e) (caddr e) (cadddr e) (nth 4 e)))
(defun mi-accepted (xs)
  (if (atom xs) nil
    (if (eq (caar xs) :accept)
        (cons (mi-input (car xs)) (mi-accepted (cdr xs)))
      (mi-accepted (cdr xs)))))
(defthm mi-same-input
  (implies (equal (mi-input e) (mi-input other))
           (and (equal (cadr e) (cadr other)) (equal (nth 4 e) (nth 4 other))))
  :hints (("Goal" :in-theory (e/d (sp-input sp-pub) (sp-data sp-hash sp-h2))))
  :rule-classes nil)
(defthm mi-input-prior
  (implies (member-equal (mi-input e) (mi-accepted xs))
           (sp-earlier (cadr e) (nth 4 e) xs))
  :hints (("Goal" :induct (mi-accepted xs)
           :in-theory (e/d (sp-earlier) (mi-input)))
          (and stable-under-simplificationp
               '(:use ((:instance mi-same-input (other (car xs))))))))
(in-theory (disable mi-input mi-retention sp-accept-ok sp-verify sp-box
                    sp-step-p sp-earlier sp-hits sp-current sp-rid sp-new
                    fi-step sp-live sp-frame ds-check))
(defthm mi-a2-commit
  (implies (and (or (fi-step e tr) (sp-step-p e tr)) (eq (car e) :accept))
           (let* ((c (cadr e)) (n (nth 4 e)) (rid (sp-rid c n)) (now (len tr)))
             (and (<= (car n) (+ 2 now)) (<= now (+ 100 (car n)))
                  (equal (mi-count rid (mi-retained now tr)) 0)
                  (equal (mi-count rid (mi-retained now (cons e tr))) 1)
                  (not (member-equal (mi-input e) (mi-accepted tr))))))
  :hints (("Goal" :use (fi-accept-step sp-accept-verified sp-one-insertion
                         (:instance sp-fresh-input (c (cadr e)) (n (nth 4 e)))
                         (:instance mi-input-prior (xs tr))
                         (:instance mi-retention (rid (sp-rid (cadr e) (nth 4 e)))
                                    (now (len tr)) (xs tr))
                         (:instance mi-retention (rid (sp-rid (cadr e) (nth 4 e)))
                                    (now (len tr)) (xs (cons e tr))))
           :in-theory (e/d (sp-step-p sp-new sp-current)
                           (mi-input-prior sp-phase sp-shape mi-retained))))
  :rule-classes nil)
(defthm mi-a2-distinct
  (implies (or (fi-valid tr) (sp-trace-p tr))
           (no-duplicatesp-equal (mi-accepted tr)))
  :hints (("Goal" :induct (mi-accepted tr)
           :in-theory (enable fi-valid sp-trace-p))
          (and stable-under-simplificationp
               '(:use ((:instance mi-a2-commit (e (car tr)) (tr (cdr tr))))))))
(assert-event
 (and (sp-current '(10 :n) 8) (sp-current '(10 :n) 110)
      (equal (mi-retained 110 '((:request :c1 nil (10 :n)))) '((:ctx :c1 :n)))
      (not (mi-retained 111 '((:request :c1 nil (10 :n)))))))
