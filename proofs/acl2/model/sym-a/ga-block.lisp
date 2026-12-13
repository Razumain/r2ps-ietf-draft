; G7, GOALS L814 and L820: recovery of a permanently blocked predecessor.
(in-package "ACL2")
(include-book "../g7gen/history")

(defthm ga-recovery-requires-permanent-block
  (implies (and (gg-authorized q e now s)
                (eq (car (cadddr e)) :recover))
           (and (posp (g7-g s))
                (g7-record s)
                (g7-blocked s)
                (not (g7-revoked s))
                (g7-valid-grant (cadddr e) (g7-authority e) now)))
  :hints (("Goal" :use gg-preconditions
           :in-theory (disable g7-valid-grant g7-valid-task g7-recordp
                               g7-has-round g7-before g7-check)))
  :rule-classes nil)

(defthm ga-permanent-block-allows-only-recovery-install
  (implies (and (gg-authorized q e now s)
                (posp (g7-g s))
                (g7-blocked s))
           (eq (car (cadddr e)) :recover))
  :hints (("Goal" :use gg-preconditions
           :in-theory (disable g7-valid-grant g7-valid-task g7-recordp
                               g7-has-round g7-before g7-check)))
  :rule-classes nil)

(local
 (defthm ga-progress-preserves-block
   (implies (and (g7-blocked s) (gg-progress q e now s))
            (g7-at :blocked (gg-progress q e now s)))
   :hints (("Goal" :in-theory
            (e/d (gg-progress gg-may-unlock)
                 (gg-budget gg-live-service gg-endable
                  g7-begin g7-offer g7-run g7-before
                  gg-pa))))))

; Revocation retires the registration. It can discard the work-area
; representation of the block, and is itself absorbing.
(defthm ga-block-or-revocation-stays-with-predecessor
  (implies (and (or (g7-blocked s) (g7-revoked s))
                (not (gg-authorized q e now s)))
           (let ((after (gg-step q e now s)))
             (and (or (g7-blocked after) (g7-revoked after))
                  (equal (g7-g after) (g7-g s))
                  (equal (g7-record after) (g7-record s)))))
  :hints (("Goal" :use (ga-progress-preserves-block gg-no-install)
           :in-theory (e/d (gg-step g7-work g7-revoked)
                           (g7-current gg-revoke-p))))
  :rule-classes nil)

(defthm ga-permanent-block-persists-at-same-generation
  (implies (and (or (g7-blocked s) (g7-revoked s))
                (equal (g7-g (gg-exec q xs now s)) (g7-g s)))
           (let ((after (gg-exec q xs now s)))
             (and (or (g7-blocked after) (g7-revoked after))
                  (equal (g7-record after) (g7-record s)))))
  :hints (("Goal" :induct (gg-exec q xs now s))
          ("Subgoal *1/2"
           :use ((:instance ga-block-or-revocation-stays-with-predecessor
                    (e (car xs)))
                 (:instance gg-never-decreases (xs (cdr xs))
                    (now (+ 1 now)) (s (gg-step q (car xs) now s))))))
  :rule-classes nil)
