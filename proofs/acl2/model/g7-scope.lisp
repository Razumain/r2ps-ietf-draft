; W4.2 G7 slot frame and irreversible PI-O2 revocation.
(in-package "ACL2")
(include-book "g7-commit")

(defthm g7-scope-frame
  (implies (and (not (equal (cadr e) other)) (not (g7-revoke-p other e)))
           (equal (g7-step other e now alt) alt))
  :hints (("Goal" :in-theory (enable g7-step g7-current))))
(defthm g7-change-one-slot
  (implies (and (g7-authorized q e now s) (not (equal q other)))
           (equal (g7-step other e now alt) alt))
  :hints (("Goal" :use g7-authorized-shape
           :in-theory (enable g7-current g7-revoke-p g7-step)))
  :rule-classes nil)
(defthm g7-dead-step
  (implies (g7-revoked s)
           (and (equal (g7-step q e now s) s)
                (not (g7-request-ok q e now s))
                (not (g7-authorized q e now s))))
  :hints (("Goal" :use g7-authorized-shape
           :in-theory (enable g7-current g7-request-ok g7-step))))
(defthm g7-dead-history
  (implies (g7-revoked s) (equal (g7-exec q xs now s) s))
  :hints (("Goal" :induct (g7-exec q xs now s))))
(defthm g7-revocation
  (implies (and (g7-revoke-p q e) (not (g7-revoked s)))
           (let ((after (g7-step q e now s)))
             (and (g7-revoked after) (not (g7-work after))
                  (equal (g7-record after) (g7-record s))
                  (equal (g7-g after) (g7-g s)))))
  :hints (("Goal" :in-theory (enable g7-step)))
  :rule-classes nil)
(defthm g7-terminal
  (implies (and (g7-revoke-p q e) (not (g7-revoked s)))
           (let* ((after (g7-step q e now s))
                  (later (g7-exec q xs (+ 1 now) after)))
             (and (equal later after)
                  (not (g7-request-ok q next time later))
                  (not (g7-authorized q next time later)))))
  :hints (("Goal" :use g7-revocation))
  :rule-classes nil)
(defthm g7-whole-registration
  (implies (and (g7-revoke-p q e) (equal (car q) (car other)))
           (and (g7-revoked (g7-step q e now s))
                (g7-revoked (g7-step other e now alt))))
  :hints (("Goal" :in-theory (enable g7-step g7-revoke-p)))
  :rule-classes nil)
