; W7.4c. Recover the actual reservation supplying a projected credit.
; Newest event first. Other clients and non-accounting rows may interleave.
(in-package "ACL2")
(include-book "nk")

(defun wn-latest (c tr)
  (if (atom tr) nil
    (if (and (equal c (cadar tr)) (sp-action (car tr))) tr
      (wn-latest c (cdr tr)))))

(local (in-theory (disable sp-action nk-step nk-admit sp-trace-p
                           po-h po-c po-u nk-epoch nk-serial nk-phase)))

(local
 (defthm wn-reserve-origin
   (let ((next (nk-step e a p)))
     (implies (and (nk-admit e a p) (equal (nk-phase next) :reserved))
              (and (eq (car e) :evaluate-request)
                   (equal (cadr e) (nk-epoch next))
                   (equal (caddr e) (nk-serial next))
                   (equal (po-c next) (+ 1 (po-c a)))
                   (equal (po-u next) (+ 1 (po-u a))))))
   :hints (("Goal" :in-theory (enable nk-step nk-admit nk-phase nk-update
                                      nk-epoch nk-serial po-c po-u po-move)))
   :rule-classes nil))

(defthm wn-reservation
  (let* ((a (sp-nk-state c tr p))
         (past (wn-latest c tr))
         (e (sp-action (car past)))
         (prior (sp-nk-state c (cdr past) p)))
    (implies (and (sp-nk-conform tr p) (eq (nk-phase a) :reserved))
             (and (consp past) (<= (len past) (len tr))
                  (equal (cadar past) c)
                  (equal (car e) :evaluate-request)
                  (equal (cadr e) (nk-epoch a))
                  (equal (caddr e) (nk-serial a))
                  (equal (po-c a) (+ 1 (po-c prior)))
                  (equal (po-u a) (+ 1 (po-u prior))))))
  :hints (("Goal" :induct (wn-latest c tr)
           :in-theory (enable sp-nk-state sp-nk-conform sp-nk-permits))
          ("Subgoal *1/2" :use ((:instance wn-reserve-origin
                    (e (sp-action (car tr))) (a (sp-nk-state c (cdr tr) p)))))
          ("Subgoal *1/1" :in-theory (enable nk-phase sp-nk-state)))
  :rule-classes nil)
