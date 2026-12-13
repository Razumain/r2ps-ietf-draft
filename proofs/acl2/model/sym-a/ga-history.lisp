; Each history element pairs an ordinary command with a first-round
; provider result. Finalization ignores that second component.
(in-package "ACL2")
(include-book "ga-checked")

(defun ga-exec (q xs now st)
  (if (atom xs) st
    (ga-exec q (cdr xs) (+ 1 now)
             (ga-step q (caar xs) (cdar xs) now st))))
(defun ga-offered (scope id q xs now st)
  (and (consp xs)
       (let ((e (caar xs)) (next (cdar xs)))
         (or (and (ga-begin q e now (car st))
                  (ga-fresh (cadddr e) next (cdr st))
                  (equal scope (ga-scope (cadddr e)))
                  (equal next id))
             (ga-offered scope id q (cdr xs) (+ 1 now)
                         (ga-step q e next now st))))))

(local (in-theory (disable ga-step ga-begin ga-fresh ga-scope ga-bound
                           g7-opaque ga-cell-id ga-store-recordp gg-write)))
(defthm ga-reservation-survives-suffix
  (implies (ga-bound p id (cdr st))
           (ga-bound p id (cdr (ga-exec q xs now st))))
  :hints (("Goal" :induct (ga-exec q xs now st))
          (and stable-under-simplificationp
               '(:use ((:instance ga-reservation-survives-step
                         (e (caar xs)) (next (cdar xs)))))))
  :rule-classes nil)
(local
 (defthm ga-source
   (implies (and (ga-bound p id (ga-issue other next issued))
                 (not (ga-bound p id issued)))
            (and (ga-fresh other next issued)
                 (equal (ga-scope p) (ga-scope other))
                 (equal next id)))
   :hints (("Goal" :in-theory (enable ga-fresh ga-bound ga-issue)))
   :rule-classes nil))
(local
 (defthm ga-source-step
   (implies (and (ga-bound p id (cdr (ga-step q e next now st)))
                 (not (ga-bound p id (cdr st))))
            (and (ga-begin q e now (car st))
                 (ga-fresh (cadddr e) next (cdr st))
                 (equal (ga-scope p) (ga-scope (cadddr e)))
                 (equal next id)))
   :hints (("Goal"
            :use ((:instance ga-source (issued (cdr st)) (other (cadddr e))))
            :in-theory (enable ga-step ga-begin)))
   :rule-classes nil))
(defthm ga-source-prefix
  (implies (ga-bound p id (cdr (ga-exec q xs now st)))
           (or (ga-bound p id (cdr st))
               (ga-offered (ga-scope p) id q xs now st)))
  :hints (("Goal" :induct (ga-exec q xs now st))
          (and stable-under-simplificationp
               '(:use ((:instance ga-source-step (e (caar xs)) (next (cdar xs)))))))
  :rule-classes nil)

(defthm ga-store-id-from-earlier-round
  (let* ((initial (cons (g7-empty) nil))
         (st (ga-exec q xs 0 initial))
         (after (ga-step q e next now st))
         (stored (g7-record (car after))) (p (cadddr e)))
    (implies (and (g7-opaque q) (gg-write q (car st) (car after)))
             (ga-offered (ga-scope p) (ga-cell-id stored) q xs 0 initial)))
  :hints (("Goal"
           :use ((:instance ga-observed-install-is-bound
                   (id next) (st (ga-exec q xs 0 (cons (g7-empty) nil))))
                 (:instance ga-source-prefix (st (cons (g7-empty) nil)) (now 0)
                   (p (cadddr e))
                   (id (ga-cell-id (g7-record (car (ga-step q e next now
                                       (ga-exec q xs 0 (cons (g7-empty) nil)))))))))
           :in-theory (enable ga-bound)))
  :rule-classes nil)

; A credential edit cannot be hidden behind an unchanged generation.
(defthm ga-changed-cell-is-write
  (let* ((before (car st)) (after (car (ga-step q e id now st))))
    (implies (not (equal (g7-record after) (g7-record before)))
             (gg-write q before after)))
  :hints (("Goal"
           :use ((:instance gg-no-install (s (car st)) (e (ga-input q e id (cdr st))))
                 (:instance gg-commit-state (s (car st)) (e (ga-input q e id (cdr st)))))
           :in-theory (e/d (ga-step gg-write) (ga-input ga-issue g7-record g7-g))))
  :rule-classes nil)

; The accepted begin is an actual saved offer in the generic transition.
(defthm ga-begin-saves-round
  (implies (and (ga-begin q e now (car st)) (ga-fresh (cadddr e) id (cdr st)))
           (g7-has-round (cadddr e) (g7-authority e)
                         (car (ga-step q e id now st))))
  :hints (("Goal"
           :use ((:instance gg-authorized-shape (s (car st))))
           :in-theory (e/d (ga-begin ga-step gg-step gg-progress gg-revoke-p
                              g7-current g7-has-round g7-begin g7-authority
                              g7-revoked g7-work gg-start-work)
                           (g7-plan-ok g7-at g7-put g7-offer g7-valid-task
                            ga-issue g7-slotp g7-g))))
  :rule-classes nil)
