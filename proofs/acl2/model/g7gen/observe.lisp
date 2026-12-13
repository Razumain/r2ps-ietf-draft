; One entry per step, including unchanged snapshots.
(in-package "ACL2")
(include-book "commit")

; Compare store snapshots before inspecting the generation event.
(defun gg-changed (s after)
  (or (not (equal (g7-record s) (g7-record after)))
      (not (equal (g7-g s) (g7-g after)))))
(in-theory (disable gg-authorized gg-change gg-observed-write gg-step g7-record
                    g7-g gg-write))
(defthm gg-changed-iff
  (let ((after (gg-step q e now s)))
    (and (iff (gg-changed s after) (gg-change q e now s))
         (implies (gg-changed s after)
                  (and (gg-authorized q e now s)
                       (equal (gg-write q s after)
                              (gg-observed-write (gg-change q e now s)))))))
  :hints (("Goal" :use (gg-install-iff-notice gg-no-install)
           :in-theory (enable gg-write)))
  :rule-classes nil)
(defun gg-snapshots (q xs now s)
  (if (atom xs) nil
    (let ((after (gg-step q (car xs) now s)))
      (cons (if (gg-changed s after) (gg-write q s after) nil)
            (gg-snapshots q (cdr xs) (+ 1 now) after)))))
(defun gg-notices (q xs now s)
  (if (atom xs) nil
    (cons (gg-observed-write (gg-change q (car xs) now s))
          (gg-notices q (cdr xs) (+ 1 now) (gg-step q (car xs) now s)))))
(defthm gg-write-history
  (equal (gg-snapshots q xs now s) (gg-notices q xs now s))
  :hints (("Goal" :induct (gg-snapshots q xs now s)
           :in-theory (disable gg-changed))
          ("Subgoal *1/2" :use ((:instance gg-changed-iff (e (car xs)))
                                 (:instance gg-install-iff-notice (e (car xs))))
           :in-theory (disable gg-changed))))
