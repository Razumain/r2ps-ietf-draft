; G7 earlier evidence. Reconstruct prior inputs from chronological
; history, independently of the final change command.
(in-package "ACL2")
(include-book "g7-commit")
(defun g7-held (tag v w)
  (if (eq tag :offers)
      (member-equal v (g7-at :offers w))
    (and v (equal (g7-at :session w) v))))
(defun g7-issued (tag v q e now s)
  (let ((x (cadddr e)))
    (and (g7-current q e s)
         (if (eq tag :offers)
             (and (eq (car e) :begin) (g7-begin q e now s)
                  (equal v (list (g7-offer x) (g7-authority e))))
           (and (eq (car e) :open) (g7-may-open q x now e s)
                (equal v (list (cadr x) q (g7-g s) (g7-record s)
                               (car x) (caddr x))))))))
(defun g7-earlier (tag v q xs now s)
  (and (consp xs)
       (or (g7-issued tag v q (car xs) now s)
           (g7-earlier tag v q (cdr xs) (+ 1 now) (g7-step q (car xs) now s)))))
(defthm g7-held-nil (not (g7-held tag v nil))
  :hints (("Goal" :in-theory (enable g7-at))))
(defthm g7-removed-subset
  (implies (member-equal v (remove-equal item xs))
           (member-equal v xs)))
(in-theory (disable g7-can-reserve g7-may-open g7-begin g7-endable
                    g7-may-unlock g7-live-service g7-offer g7-pa
                    g7-budget nk-step nk-blocked g7-factor
                    g7-current g7-authority g7-revoke-p g7-opaque
                    g7-before g7-work g7-record g7-g g7-revoked))
(defthm g7-progress-source
  (implies (and (g7-current q e s)
                (g7-held tag v (g7-progress q e now s))
                (not (g7-held tag v (g7-work s))))
           (g7-issued tag v q e now s))
  :hints (("Goal" :in-theory (enable g7-progress g7-work)))
  :rule-classes nil)
(defthm g7-step-source
  (implies (and (g7-held tag v (g7-work (g7-step q e now s)))
                (not (g7-held tag v (g7-work s))))
           (g7-issued tag v q e now s))
  :hints (("Goal" :use g7-progress-source
           :in-theory (e/d (g7-step g7-work) (g7-held g7-issued))))
  :rule-classes nil)
(in-theory (disable g7-held g7-issued))
(defthm g7-source
  (implies (and (g7-held tag v (g7-work (g7-exec q xs now s)))
                (not (g7-held tag v (g7-work s))))
           (g7-earlier tag v q xs now s))
  :hints (("Goal" :induct (g7-exec q xs now s))
          ("Subgoal *1/2" :use ((:instance g7-step-source (e (car xs))))))
  :rule-classes nil)
(defthm g7-history-source
  (implies (g7-held tag v (g7-work (g7-exec q xs 0 (g7-empty))))
           (g7-earlier tag v q xs 0 (g7-empty)))
  :hints (("Goal" :use ((:instance g7-source (now 0) (s (g7-empty))))
           :in-theory (enable g7-work)))
  :rule-classes nil)
(defthm g7-both-rounds
  (let* ((s (g7-exec q xs 0 (g7-empty)))
         (p (cadddr e)) (a (g7-authority e))
         (update (eq (car p) :update)))
    (implies (g7-authorized q e now s)
             (and (g7-earlier :offers (list (g7-offer p) (and update a))
                              q xs 0 (g7-empty))
                  (implies update
                           (g7-earlier :session a q xs 0 (g7-empty))))))
  :hints (("Goal" :use
           ((:instance g7-history-source (tag :offers)
             (v (list (g7-offer (cadddr e))
                      (and (eq (car (cadddr e)) :update) (g7-authority e)))))
            (:instance g7-history-source (tag :session) (v (g7-authority e))))
           :in-theory (e/d (g7-held g7-authorized)
                           (g7-valid-grant g7-plan-ok g7-check g7-recordp
                            g7-token g7-empty g7-exec))))
  :rule-classes nil)
