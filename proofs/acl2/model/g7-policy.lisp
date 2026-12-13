; W4.2 PI-5, PI-O1, PI-O2 and unsuccessful close.
(in-package "ACL2")
(include-book "g7-scope")
(defthm g7-revoke-frame
  (implies (and (eq (car e) :revoke) (not (equal (cadr e) (car q))))
           (equal (g7-step q e now s) s))
  :hints (("Goal" :use g7-authorized-shape
           :in-theory (e/d (g7-step g7-progress g7-revoke-p)
                           (g7-scope-frame))))
  :rule-classes nil)
(defthm g7-unlock-of-blocked
  (implies (and (eq (car e) :unlock) (g7-blocked s))
           (equal (g7-step q e now s) s))
  :hints (("Goal" :use g7-authorized-shape
           :in-theory (e/d (g7-step g7-progress g7-revoke-p)
                           (g7-scope-frame nk-admit))))
  :rule-classes nil)
(defthm g7-lift-effect
  (implies (and (eq (car e) :unlock) (g7-request-ok q e now s))
           (and (g7-may-unlock q e s)
                (equal (g7-work (g7-step q e now s))
                       (g7-unlock (cadddr e) (g7-work s)))
                (equal (g7-g (g7-step q e now s)) (g7-g s))
                (equal (g7-record (g7-step q e now s)) (g7-record s))))
  :hints (("Goal" :use g7-authorized-shape
           :in-theory (e/d (g7-step g7-progress g7-request-ok g7-current g7-revoke-p)
                           (g7-may-unlock g7-unlock g7-slotp g7-scope-frame))))
  :rule-classes nil)
(defthm g7-permanent-until-change
  (implies (and (g7-blocked s) (not (g7-authorized q e now s))
                (not (g7-revoked (g7-step q e now s))))
           (g7-blocked (g7-step q e now s)))
  :hints (("Goal" :in-theory
           (e/d (g7-step g7-progress g7-revoke-p)
                (g7-begin g7-endable g7-offer g7-run g7-scope-frame
                 nk-admit g7-budget g7-current))))
  :rule-classes nil)
(defthm g7-blocked-commit-kind
  (implies (and (g7-blocked s) (posp (g7-g s)) (g7-authorized q e now s))
           (eq (car (cadddr e)) :recover))
  :hints (("Goal" :in-theory
           (e/d (g7-authorized)
                (g7-current g7-plan g7-run g7-before g7-has-round g7-token
                 g7-valid-task g7-valid-grant g7-recordp g7-check))))
  :rule-classes nil)
(local (defthm g7-remove-all
         (not (member-equal x (remove-equal x xs)))))
(defthm g7-close-no-change
  (implies (and (or (eq (car e) :cancel) (eq (car e) :finalize))
                (g7-current q e s)
                (not (g7-authorized q e now s))
                (g7-endable (cadddr e) (g7-authority e) now s))
           (let* ((after (g7-step q e now s))
                  (p (cadddr e)) (a (g7-authority e)))
             (and (equal (g7-record after) (g7-record s))
                  (equal (g7-g after) (g7-g s))
                  (equal (g7-at :closed (g7-work after))
                         (list :change-closed p :no-install))
                  (not (g7-has-round p a after))
                  (implies (eq (car p) :update)
                           (not (g7-at :session (g7-work after)))))))
  :hints (("Goal" :in-theory
           (e/d (g7-step g7-progress g7-current g7-revoke-p)
                (g7-endable g7-offer g7-slotp g7-authority g7-scope-frame))))
  :rule-classes nil)
