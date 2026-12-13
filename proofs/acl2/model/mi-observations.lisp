; Links from state differences and indexed operation observations.
(in-package "ACL2")
(include-book "g7-commit")
(include-book "ctx-isolation")
(include-book "g9-history")

; Compare store snapshots before inspecting the generation event.
(defun mi-changed (s after)
  (or (not (equal (g7-record s) (g7-record after)))
      (not (equal (g7-g s) (g7-g after)))))
(in-theory (disable g7-authorized g7-change g7-observed-write g7-step g7-record
                    g7-g g7-write))
(defthm mi-changed-iff
  (let ((after (g7-step q e now s)))
    (and (iff (mi-changed s after) (g7-change q e now s))
         (implies (mi-changed s after)
                  (and (g7-authorized q e now s)
                       (equal (g7-write q s after)
                              (g7-observed-write (g7-change q e now s)))))))
  :hints (("Goal" :use (g7-install-iff-notice g7-no-install)
           :in-theory (enable g7-write)))
  :rule-classes nil)
(defun mi-snapshots (q xs now s)
  (if (atom xs) nil
    (let ((after (g7-step q (car xs) now s)))
      (cons (if (mi-changed s after) (g7-write q s after) nil)
            (mi-snapshots q (cdr xs) (+ 1 now) after)))))
(defun mi-notices (q xs now s)
  (if (atom xs) nil
    (cons (g7-observed-write (g7-change q (car xs) now s))
          (mi-notices q (cdr xs) (+ 1 now) (g7-step q (car xs) now s)))))
(defthm mi-write-history
  (equal (mi-snapshots q xs now s) (mi-notices q xs now s))
  :hints (("Goal" :induct (mi-snapshots q xs now s)
           :in-theory (disable mi-changed))
          ("Subgoal *1/2" :use ((:instance mi-changed-iff (e (car xs)))
                                 (:instance g7-install-iff-notice (e (car xs))))
           :in-theory (disable mi-changed))))

; Start with a difference in a store projection. Recover receiver scope
; and authenticated lookups for the call that actually changed it.
(defthm mi-changed-scope
  (implies (not (equal (cx-project d (cx-commit c writes db)) (cx-project d db)))
           (and (equal d c) (consp writes)))
  :hints (("Goal" :cases ((consp writes))))
  :rule-classes nil)
(defthm mi-receipt-scope
  (let ((writes (cx-receive c x m kind sid f run epk nonce data packet db)))
    (implies (not (equal (cx-project d (cx-commit c writes db)) (cx-project d db)))
             (and (equal d c) (cx-ready c x db)
                  (equal packet (cx-envelope m kind c x sid f run epk nonce data))
                  (implies (eq m :2fa) (cx-live c x sid f run db)))))
  :hints (("Goal" :use ((:instance mi-changed-scope
                          (writes (cx-receive c x m kind sid f run epk nonce data packet db))))
           :in-theory (e/d (cx-receive cx-exchange) (cx-commit-view cx-commit))))
  :rule-classes nil)
(defthm mi-prepared-index
  (implies (and (natp i) (< i (len slots)))
           (equal (nth i (g9-prepare slots p cfg))
                  (g9-expected (nth i slots) p cfg)))
  :hints (("Goal" :induct (nth i slots))))
(defthm mi-executed-index
  (implies (and (g9-dispatch p cfg outer inner rows) (natp i) (< i (len rows)))
           (let* ((slot (nth i (g9-required p))) (actual (nth i rows)))
             (and (equal (nth i (g9-log p cfg outer inner rows)) actual)
                  (equal actual (g9-expected slot p cfg))
                  (equal (nth 10 actual) (g9-operation slot p cfg))
                  (equal (nth 6 actual) (g9-key (cadr slot) cfg)))))
  :hints (("Goal" :use (g9-no-downgrade
                         (:instance mi-prepared-index (slots (g9-required p)))
                         (:instance g9-stage-details (actual (nth i rows))
                                    (slot (nth i (g9-required p)))))
           :in-theory (e/d (g9-dispatch) (mi-prepared-index g9-prepare g9-required
                                          g9-key g9-route g9-outer-ok g9-inner-ok))))
  :rule-classes nil)
