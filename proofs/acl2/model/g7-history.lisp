; W4.2 G7. Arbitrary future suffix, including further replacements.
(in-package "ACL2")
(include-book "g7-commit")
(in-theory (disable g7-g g7-spent g7-revoked g7-work g7-record))
(defthm g7-never-decreases
  (<= (g7-g s) (g7-g (g7-exec q xs now s)))
  :hints (("Goal" :induct (g7-exec q xs now s)))
  :rule-classes :linear)
(defthm g7-step-preserves-consumption
  (implies (member-equal token (g7-spent s))
           (member-equal token (g7-spent (g7-step q e now s))))
  :hints (("Goal" :use (g7-commit-state g7-no-install))))
(defthm g7-spent-persists
  (implies (member-equal token (g7-spent s))
           (member-equal token (g7-spent (g7-exec q xs now s))))
  :hints (("Goal" :induct (g7-exec q xs now s))))
(defthm g7-no-double-consumption
  (let* ((after (g7-step q e now s))
         (later (g7-exec q xs (+ 1 now) after)))
    (implies (and (g7-authorized q e now s)
                  (g7-authorized q next time later))
             (not (equal (g7-token (g7-authority e))
                         (g7-token (g7-authority next))))))
  :hints (("Goal"
           :use (g7-commit-state
                 (:instance g7-spent-persists
                   (token (g7-token (g7-authority e)))
                   (now (+ 1 now)) (s (g7-step q e now s)))
                 (:instance g7-authorized-shape
                   (s (g7-exec q xs (+ 1 now) (g7-step q e now s)))
                   (e next) (now time)))
           :in-theory (disable g7-spent-persists)))
  :rule-classes nil)
(defthm g7-request-current
  (implies (g7-request-ok q e now s)
           (and (not (g7-revoked s)) (equal (cadr e) q)
                (equal (caddr e) (g7-g s))))
  :hints (("Goal" :in-theory (enable g7-current g7-request-ok)))
  :rule-classes nil)
(defthm g7-no-superseded-request
  (let* ((after (g7-step q e now s))
         (later (g7-exec q xs (+ 1 now) after)))
    (implies (and (g7-authorized q e now s)
                  (natp (caddr next)) (<= (caddr next) (g7-g s)))
             (and (< (g7-g s) (g7-g later))
                  (not (g7-request-ok q next time later))
                  (not (g7-authorized q next time later))
                  (not (g7-output q next time later)))))
  :hints (("Goal" :use
           ((:instance g7-never-decreases (now (+ 1 now)) (s (g7-step q e now s)))
            (:instance g7-request-current (e next) (now time)
              (s (g7-exec q xs (+ 1 now) (g7-step q e now s))))
            (:instance g7-authorized-shape (e next) (now time)
              (s (g7-exec q xs (+ 1 now) (g7-step q e now s)))))
           :in-theory (enable g7-current)))
  :rule-classes nil)
(defthm g7-loss-preserves-install
  (implies (and (g7-authorized q e now s) (eq (car (cadddr e)) :update))
           (let ((lost (g7-finish q e now s :lost))
                 (confirmed (g7-finish q e now s :authenticated)))
             (and (g7-output q e now s)
                  (equal (car lost) (car confirmed))
                  (equal (g7-g (car lost)) (+ 1 (g7-g s)))
                  (equal (g7-record (car lost)) (g7-content e))
                  (eq (cadr lost) :indeterminate)
                  (eq (cadr confirmed) :confirmed))))
  :hints (("Goal" :use g7-commit-state))
  :rule-classes nil)
; Count independent store installations by generation differences.
(defun g7-event-count (q xs now s)
  (if (atom xs) 0
    (+ (if (g7-change q (car xs) now s) 1 0)
       (g7-event-count q (cdr xs) (+ 1 now) (g7-step q (car xs) now s)))))
(defthm g7-exact-count
  (equal (g7-g (g7-exec q xs now s))
         (+ (g7-g s) (g7-event-count q xs now s)))
  :hints (("Goal" :induct (g7-exec q xs now s)))
  :rule-classes nil)
