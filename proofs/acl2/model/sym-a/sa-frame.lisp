;; G5o/G7. The same projection of other active slots is valid for
;; parameterized gg-step. Keep registration-scoped revocations and time.
(in-package "ACL2")
(include-book "ex-slots")
(include-book "../g7gen/commit")

(defthm sa-other-active-stutters
  (implies (and (not (equal (cadr e) q))
                (not (g7-revoke-p q e)))
           (equal (gg-step q e now s) s))
  :hints (("Goal" :in-theory (enable gg-step g7-current g7-revoke-p gg-revoke-p))))
(defthm sa-neutral-stutters
  (equal (gg-step q '(:unrelated) now s) s)
  :hints (("Goal" :in-theory (enable gg-step g7-current g7-slotp gg-revoke-p))))
(defthm sa-one-slot-step
  (equal (gg-step q (ex-slot-command q e) now s)
         (gg-step q e now s))
  :hints (("Goal" :in-theory (disable g7-revoke-p))))
(defthm sa-one-slot-history
  (equal (gg-exec q (ex-slot-history q history) now s)
         (gg-exec q history now s))
  :hints (("Goal" :induct (gg-exec q history now s)
           :in-theory (disable ex-slot-command))))

;; An installation yields a fresh ledger for this subject only. The old
;; generation remains a separate history for the interval proofs.
(defthm sa-installed-fresh-ledger
  (implies (gg-authorized q e now s)
           (let* ((next (gg-step q e now s))
                  (b (gg-budget (g7-work next))))
             (and (equal (g7-g next) (+ 1 (g7-g s)))
                  (equal b (po-init))
                  (equal (po-i b) 0)
                  (equal (po-h b) 0)
                  (equal (po-c b) 0)
                  (not (g7-blocked next)))))
  :hints (("Goal" :use gg-commit-state
           :in-theory (enable g7-at g7-blocked po-i po-h po-c po-init)))
  :rule-classes nil)
(defthm sa-other-slot-install
  (implies (and (gg-authorized other e now alt) (not (equal other q)))
           (equal (gg-step q e now s) s))
  :hints (("Goal" :use ((:instance gg-authorized-shape (q other) (s alt)))
           :in-theory (enable g7-current g7-revoke-p gg-step gg-revoke-p)))
  :rule-classes nil)
