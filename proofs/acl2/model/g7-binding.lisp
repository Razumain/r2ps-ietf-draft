; W4.2 G7. Bind the actual verified record and authority type.
(in-package "ACL2")
(include-book "g7-history")
(defthm g7-token-owner
  (implies (g7-authorized q e now s)
           (equal (cadr (g7-token (g7-authority e))) q))
  :hints (("Goal" :use g7-preconditions
           :in-theory (e/d (g7-token)
                           (g7-branch g7-has-round g7-before g7-check g7-recordp
                            g7-mode g7-slotp g7-current g7-authority))))
  :rule-classes nil)
(defthm g7-different-slot-authorities
  (implies (and (g7-authorized q e now s)
                (g7-authorized other next time alt)
                (not (equal q other)))
           (not (equal (g7-token (g7-authority e))
                       (g7-token (g7-authority next)))))
  :hints (("Goal" :use (g7-token-owner
                        (:instance g7-token-owner (q other) (e next)
                                   (now time) (s alt)))))
  :rule-classes nil)
(defthm g7-checked-contents
  (implies (g7-authorized q e now s)
           (let* ((p (cadddr e)) (verified (nth 6 e))
                  (stored (g7-record (g7-step q e now s))))
             (and (equal (cadr verified) (g7-offer p))
                  (equal stored (caddr verified))
                  (equal (car stored) (car (caddr verified)))
                  (equal (cadr stored) (cadr (caddr verified)))
                  (if (g7-opaque q)
                      (and (eq (car verified) :record-validated)
                           (equal (car stored) (g7-id q (+ 1 (g7-g s)))))
                    (eq (car verified) :registration-verified)))))
  :hints (("Goal" :use (g7-preconditions g7-commit-state)
           :in-theory (disable g7-target g7-old g7-id g7-offer g7-valid-task
                               g7-valid-grant g7-branch g7-has-round g7-before
                               g7-opaque g7-mode g7-authority g7-content)))
  :rule-classes nil)
; Even the session presented to the service gate, independently of
; the command's expected generation, must be current at acceptance.
(defthm g7-service-generation
  (implies (and (eq (car e) :service) (g7-request-ok q e now s))
           (let ((a (cadddr e)))
             (and (eq (car a) :ordinary) (equal (cadr a) q)
                  (equal (caddr a) (g7-g s))
                  (equal (cadddr a) (g7-record s))
                  (equal a (g7-at :session (g7-work s)))
                  (g7-before now (nth 5 a)))))
  :hints (("Goal" :use g7-authorized-shape
           :in-theory (enable g7-request-ok g7-progress)))
  :rule-classes nil)
(defthm g7-retired-session
  (let ((later (g7-exec q xs (+ 1 now) (g7-step q e now s))))
    (implies (and (g7-authorized q e now s) (eq (car next) :service)
                  (equal (caddr (cadddr next)) (g7-g s)))
             (not (g7-request-ok q next time later))))
  :hints (("Goal" :use
           ((:instance g7-never-decreases (now (+ 1 now)) (s (g7-step q e now s)))
            (:instance g7-service-generation (e next) (now time)
             (s (g7-exec q xs (+ 1 now) (g7-step q e now s)))))))
  :rule-classes nil)
