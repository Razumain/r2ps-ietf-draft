; W5.10 G7. The event and the store write are separate observations.
(in-package "ACL2")
(include-book "steps")

(defthm gg-preconditions
  (implies (gg-authorized q e now s)
           (let ((p (cadddr e)) (a (g7-authority e)))
             (and (g7-current q e s) (not (g7-revoked s))
                  (eq (car e) :finalize)
                  (equal (g7-target p) q) (equal (g7-old p) (g7-g s))
                  (equal (nth 5 p) (g7-mode (car p)))
                  (g7-before now (g7-until p))
                  (g7-branch p s) (g7-has-round p a s)
                  (if (eq (car p) :update)
                      (and (g7-valid-task q a now s)
                           (<= (g7-until p) (nth 5 a)))
                    (g7-valid-grant p a now))
                  (not (member-equal (g7-token a) (g7-spent s)))
                  (g7-recordp p (g7-content e))
                  (equal (nth 6 e) (g7-check p (g7-content e)))
                  (eq (nth 7 e) :permit))))
  :hints (("Goal" :in-theory (e/d (gg-authorized g7-authorized)
                    (g7-branch g7-has-round g7-before g7-check g7-recordp
                     g7-valid-task g7-valid-grant g7-mode g7-slotp))))
  :rule-classes nil)
(defthm gg-authorized-shape
  (implies (gg-authorized q e now s)
           (and (g7-current q e s) (not (g7-revoked s))
                (eq (car e) :finalize)
                (not (gg-revoke-p q e))
                (not (member-equal (g7-token (g7-authority e)) (g7-spent s)))))
  :hints (("Goal" :in-theory (e/d (gg-authorized g7-authorized)
                   (g7-current g7-plan-ok g7-has-round g7-valid-task
                    g7-valid-grant g7-recordp g7-check))
           :use gg-preconditions))
  :rule-classes nil)
(in-theory (disable g7-current gg-revoke-p g7-token g7-content g7-authority))
(defthm gg-commit-state
  (implies (gg-authorized q e now s)
           (let ((after (gg-step q e now s)))
             (and (equal (g7-g after) (+ 1 (g7-g s)))
                  (equal (g7-record after) (g7-content e))
                  (equal (g7-spent after)
                         (cons (g7-token (g7-authority e)) (g7-spent s)))
                  (not (g7-revoked after))
                  (not (g7-work after)))))
  :hints (("Goal" :use gg-authorized-shape :in-theory (enable gg-step)))
  :rule-classes nil)
(defthm gg-no-install
  (implies (not (gg-authorized q e now s))
           (let ((after (gg-step q e now s)))
             (and (equal (g7-g after) (g7-g s))
                  (equal (g7-record after) (g7-record s))
                  (equal (g7-spent after) (g7-spent s)))))
  :hints (("Goal" :in-theory (enable gg-step)))
  :rule-classes nil)
(defthm gg-generation-law
  (equal (g7-g (gg-step q e now s))
         (if (gg-authorized q e now s) (+ 1 (g7-g s)) (g7-g s)))
  :hints (("Goal" :use (gg-commit-state gg-no-install))))
(defthm gg-install-iff-notice
  (let* ((after (gg-step q e now s))
         (ev (gg-change q e now s)) (write (gg-write q s after)))
    (and (iff write ev)
         (iff ev (gg-authorized q e now s))
         (equal write (gg-observed-write ev))
         (implies ev
                  (and (equal (nth 7 ev) (g7-authority e))
                       (equal (nth 3 ev) (g7-run (cadddr e)))
                       (equal (car (g7-spent after)) (g7-token (nth 7 ev)))))))
  :hints (("Goal" :use (gg-preconditions gg-commit-state)
           :in-theory (disable g7-branch g7-has-round g7-recordp g7-valid-task
                               g7-valid-grant g7-mode g7-before)))
  :rule-classes nil)

; A policy may refuse the registration-wide action. It cannot select
; only one mechanism by inspecting a slot-specific filter argument.
(defthm gg-revocation-scope
  (implies (equal (car q) (car other))
           (equal (gg-revoke-p q e) (gg-revoke-p other e)))
  :hints (("Goal" :in-theory (enable gg-revoke-p)))
  :rule-classes nil)
