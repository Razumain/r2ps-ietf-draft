; Work-area provenance is independent of every budget decision.
(in-package "ACL2")
(include-book "commit")

(defun gg-held (tag v w)
  (if (eq tag :offers)
      (member-equal v (g7-at :offers w))
    (and v (equal (g7-at :session w) v))))
(defun gg-issued (tag v q e now s)
  (let ((x (cadddr e)))
    (and (g7-current q e s)
         (if (eq tag :offers)
             (and (eq (car e) :begin) (g7-begin q e now s)
                  (equal v (list (g7-offer x) (g7-authority e))))
           (and (eq (car e) :open) (gg-may-open q x now e s)
                (equal v (list (cadr x) q (g7-g s) (g7-record s)
                               (car x) (caddr x))))))))
(defun gg-earlier (tag v q xs now s)
  (and (consp xs)
       (or (gg-issued tag v q (car xs) now s)
           (gg-earlier tag v q (cdr xs) (+ 1 now) (gg-step q (car xs) now s)))))
(defthm gg-held-nil (not (gg-held tag v nil))
  :hints (("Goal" :in-theory (enable g7-at))))
(defthm gg-removed-subset
  (implies (member-equal v (remove-equal item xs))
           (member-equal v xs)))
(in-theory (disable gg-can-reserve gg-may-open g7-begin gg-endable
                    gg-may-unlock gg-live-service g7-offer gg-pa
                    gg-budget po-step gg-factor
                    g7-current g7-authority gg-revoke-p g7-opaque
                    g7-before g7-work g7-record g7-g g7-revoked))
(defthm gg-progress-source
  (implies (and (g7-current q e s)
                (gg-held tag v (gg-progress q e now s))
                (not (gg-held tag v (g7-work s))))
           (gg-issued tag v q e now s))
  :hints (("Goal" :in-theory (enable gg-progress g7-work)))
  :rule-classes nil)
(defthm gg-step-source
  (implies (and (gg-held tag v (g7-work (gg-step q e now s)))
                (not (gg-held tag v (g7-work s))))
           (gg-issued tag v q e now s))
  :hints (("Goal" :use gg-progress-source
           :in-theory (e/d (gg-step g7-work) (gg-held gg-issued))))
  :rule-classes nil)
(in-theory (disable gg-held gg-issued))
(defthm gg-source
  (implies (and (gg-held tag v (g7-work (gg-exec q xs now s)))
                (not (gg-held tag v (g7-work s))))
           (gg-earlier tag v q xs now s))
  :hints (("Goal" :induct (gg-exec q xs now s))
          ("Subgoal *1/2" :use ((:instance gg-step-source (e (car xs))))))
  :rule-classes nil)
(defthm gg-history-source
  (implies (gg-held tag v (g7-work (gg-exec q xs 0 (g7-empty))))
           (gg-earlier tag v q xs 0 (g7-empty)))
  :hints (("Goal" :use ((:instance gg-source (now 0) (s (g7-empty))))
           :in-theory (enable g7-work)))
  :rule-classes nil)
(defthm gg-both-rounds
  (let* ((s (gg-exec q xs 0 (g7-empty)))
         (p (cadddr e)) (a (g7-authority e))
         (update (eq (car p) :update)))
    (implies (gg-authorized q e now s)
             (and (gg-earlier :offers (list (g7-offer p) (and update a))
                              q xs 0 (g7-empty))
                  (implies update
                           (gg-earlier :session a q xs 0 (g7-empty))))))
  :hints (("Goal" :use
           ((:instance gg-history-source (tag :offers)
             (v (list (g7-offer (cadddr e))
                      (and (eq (car (cadddr e)) :update) (g7-authority e)))))
            (:instance gg-history-source (tag :session) (v (g7-authority e))))
           :in-theory (e/d (gg-held gg-authorized g7-authorized)
                           (g7-valid-grant g7-plan-ok g7-check g7-recordp
                            g7-token g7-empty gg-exec))))
  :rule-classes nil)
