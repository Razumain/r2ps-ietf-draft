; Consumption persists through any suffix of the serialized history.
(in-package "ACL2")
(include-book "commit")
(in-theory (disable g7-g g7-spent g7-revoked g7-work g7-record))
(defthm gg-never-decreases
  (<= (g7-g s) (g7-g (gg-exec q xs now s)))
  :hints (("Goal" :induct (gg-exec q xs now s)))
  :rule-classes :linear)
(defthm gg-step-preserves-consumption
  (implies (member-equal token (g7-spent s))
           (member-equal token (g7-spent (gg-step q e now s))))
  :hints (("Goal" :use (gg-commit-state gg-no-install))))
(defthm gg-spent-persists
  (implies (member-equal token (g7-spent s))
           (member-equal token (g7-spent (gg-exec q xs now s))))
  :hints (("Goal" :induct (gg-exec q xs now s))))
(defthm gg-no-double-consumption
  (let* ((after (gg-step q e now s))
         (later (gg-exec q xs (+ 1 now) after)))
    (implies (and (gg-authorized q e now s)
                  (gg-authorized q next time later))
             (not (equal (g7-token (g7-authority e))
                         (g7-token (g7-authority next))))))
  :hints (("Goal"
           :use (gg-commit-state
                 (:instance gg-spent-persists
                   (token (g7-token (g7-authority e)))
                   (now (+ 1 now)) (s (gg-step q e now s)))
                 (:instance gg-authorized-shape
                   (s (gg-exec q xs (+ 1 now) (gg-step q e now s)))
                   (e next) (now time)))
           :in-theory (disable gg-spent-persists)))
  :rule-classes nil)
