; W5.10a. Specialize the actual run-checked Package A step.
(in-package "ACL2")
(include-book "../sym-a/ga-lifecycle")
(include-book "../g7gen/instance")
(include-book "../w510-layers")

(defun j-cred (q e id now st)
  (let* ((issued (cdr st)) (s (car st))
         (cmd (ga-input q e id issued)))
    (cons (g7-step q cmd now s)
          (if (ga-begin q cmd now s)
              (ga-issue (cadddr cmd) id issued)
            issued))))
(defun j-cred-exec (q xs now st)
  (if (atom xs) st
    (j-cred-exec q (cdr xs) (+ 1 now)
                 (j-cred q (caar xs) (cdar xs) now st))))
(defund j-authorized (q e id now st)
  (and (equal (ga-input q e id (cdr st)) e)
       (g7-authorized q e now (car st))))

(defmacro j-specialize (name general formula)
  `(defthm ,name ,formula
     :hints (("Goal"
              :by (:functional-instance ,general
                   (ga-step j-cred) (ga-exec j-cred-exec)
                   (ga-checked-authorized j-authorized) ,@*gg-nk-subst*)
              :expand ((j-cred-exec q xs now st))
              :in-theory (e/d (j-authorized po-shape ,@(strip-cadrs (cdr *gg-nk-subst*)))
                              (mi-write-history))))
     :rule-classes nil))

(j-specialize j-install-iff ga-checked-install-iff
  (iff (mi-changed (car st) (car (j-cred q e id now st)))
       (j-authorized q e id now st)))
(j-specialize j-ids-stable ga-reservation-survives-suffix
  (implies (ga-bound p id (cdr st))
           (ga-bound p id (cdr (j-cred-exec q xs now st)))))

; The integrated command selector passes only begin and authorized finalize
; to this path. Failed changes may retire an update separately.
(local (in-theory (disable g7-g g7-record g7-work g7-spent g7-revoked
                           ga-input ga-begin ga-issue g7-before g7-check
                           g7-current g7-branch g7-recordp g7-valid-task
                           g7-valid-grant g7-has-round g7-token g7-authority)))
(defthm j-install-erases
  (implies (j-authorized q e id now st)
           (let* ((s (car st)) (post (car (j-cred q e id now st))))
             (and (equal (g7-g post) (+ 1 (g7-g s)))
                  (equal (g7-record post) (g7-content e))
                  (not (g7-work post))
                  (equal (g7-spent post)
                         (cons (g7-token (g7-authority e)) (g7-spent s))))))
  :hints (("Goal" :use ((:instance g7-commit-state (s (car st))))
           :in-theory (enable j-authorized)))
  :rule-classes nil)

(defthm j-begin-credential
  (implies (and (eq (car e) :begin) (g7-current q e (car st))
                (equal (ga-input q e id (cdr st)) e)
                (g7-begin q e now (car st)))
           (let* ((s (car st)) (post (car (j-cred q e id now st))))
             (and (equal (g7-g post) (g7-g s))
                  (equal (g7-record post) (g7-record s))
                  (equal (g7-work post)
                         (g7-start-work (cadddr e) (g7-authority e) (g7-work s))))))
  :hints (("Goal" :use ((:instance g7-authorized-shape (s (car st))))
           :in-theory (e/d (g7-step g7-progress g7-state g7-work g7-g g7-record
                            g7-current g7-revoked g7-revoke-p g7-start-work)
                           (g7-begin g7-slotp g7-offer g7-run))))
  :rule-classes nil)
