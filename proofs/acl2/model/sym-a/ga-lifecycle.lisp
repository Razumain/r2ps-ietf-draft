; G7, GOALS L814-824, decision 18a. Lift the credential frames and
; permanent-block results to the run-checked interface.
(in-package "ACL2")
(include-book "ga-history")
(include-book "ga-block")
(include-book "ga-optional")

; Check the submitted command itself. A rejected identifier must not
; count as an authorized write even if the old generation check passed.
(defund ga-checked-authorized (q e id now st)
  (and (equal (ga-input q e id (cdr st)) e)
       (gg-authorized q e now (car st))))

(local (in-theory (disable ga-step ga-input ga-begin ga-issue ga-fresh
                           ga-store-recordp gg-changed gg-authorized gg-step
                           gg-change gg-write g7-record g7-g g7-blocked
                           g7-revoked g7-authority g7-valid-grant)))

(local
 (defthm ga-checked-authorization-iff
   (iff (gg-authorized q (ga-input q e id (cdr st)) now (car st))
        (ga-checked-authorized q e id now st))
   :hints (("Goal"
            :use ((:instance gg-preconditions
                    (e (ga-input q e id (cdr st))) (s (car st))))
            :in-theory (e/d (ga-checked-authorized ga-input)
                            (g7-current g7-branch g7-has-round g7-before
                             g7-valid-task g7-mode g7-recordp g7-check))))
   :rule-classes nil))

(defthm ga-checked-install-iff
  (iff (gg-changed (car st) (car (ga-step q e id now st)))
       (ga-checked-authorized q e id now st))
  :hints (("Goal" :use (ga-checked-authorization-iff
                         (:instance gg-changed-iff
                           (e (ga-input q e id (cdr st))) (s (car st)))
                         (:instance gg-install-iff-notice
                           (e (ga-input q e id (cdr st))) (s (car st))))
           :in-theory (enable ga-step)))
  :rule-classes nil)

; Both recovery results start with an independently observed change.
(defthm ga-checked-recovery-requires-permanent-block
  (let ((s (car st)) (after (car (ga-step q e id now st))))
    (implies (and (gg-changed s after) (eq (car (cadddr e)) :recover))
             (and (posp (g7-g s)) (g7-record s) (g7-blocked s)
                  (not (g7-revoked s))
                  (g7-valid-grant (cadddr e) (g7-authority e) now))))
  :hints (("Goal" :use (ga-checked-install-iff
                         (:instance ga-recovery-requires-permanent-block (s (car st))))
           :in-theory (enable ga-checked-authorized)))
  :rule-classes nil)

(defthm ga-checked-block-allows-only-recovery-install
  (let ((s (car st)) (after (car (ga-step q e id now st))))
    (implies (and (gg-changed s after) (posp (g7-g s)) (g7-blocked s))
             (eq (car (cadddr e)) :recover)))
  :hints (("Goal" :use (ga-checked-install-iff
                         (:instance ga-permanent-block-allows-only-recovery-install
                           (s (car st))))
           :in-theory (enable ga-checked-authorized)))
  :rule-classes nil)

(defthm ga-checked-block-or-revocation-stays-with-predecessor
  (let ((s (car st)) (after (car (ga-step q e id now st))))
    (implies (and (or (g7-blocked s) (g7-revoked s))
                  (not (ga-checked-authorized q e id now st)))
             (and (or (g7-blocked after) (g7-revoked after))
                  (equal (g7-g after) (g7-g s))
                  (equal (g7-record after) (g7-record s)))))
  :hints (("Goal" :use (ga-checked-authorization-iff
                         (:instance ga-block-or-revocation-stays-with-predecessor
                           (e (ga-input q e id (cdr st))) (s (car st))))
           :in-theory (enable ga-step)))
  :rule-classes nil)

; Project each input at its own position in the history. In particular,
; later checks see identifiers issued by earlier first rounds.
(local
 (defun ga-checked-commands (q xs now st)
   (if (atom xs) nil
     (cons (ga-input q (caar xs) (cdar xs) (cdr st))
           (ga-checked-commands q (cdr xs) (+ 1 now)
                                (ga-step q (caar xs) (cdar xs) now st))))))
(local
 (defthm ga-checked-exec-projection
   (equal (car (ga-exec q xs now st))
          (gg-exec q (ga-checked-commands q xs now st) now (car st)))
   :hints (("Goal" :induct (ga-exec q xs now st)
            :in-theory (enable ga-step)))
   :rule-classes nil))

(defthm ga-checked-permanent-block-persists-at-same-generation
  (let ((s (car st)) (after (car (ga-exec q xs now st))))
    (implies (and (or (g7-blocked s) (g7-revoked s))
                  (equal (g7-g after) (g7-g s)))
             (and (or (g7-blocked after) (g7-revoked after))
                  (equal (g7-record after) (g7-record s)))))
  :hints (("Goal" :use (ga-checked-exec-projection
                         (:instance ga-permanent-block-persists-at-same-generation
                           (s (car st)) (xs (ga-checked-commands q xs now st))))))
  :rule-classes nil)

; Pure unlock or session admission (including displacement) does not
; modify the issuance table or any part of the credential.
(local
 (defthm ga-policy-projection
   (implies (member-eq (car life) '(:unlock :open))
            (equal (ga-step q life id now st)
                   (cons (gg-step q life now (car st)) (cdr st))))
   :hints (("Goal" :in-theory (enable ga-step ga-begin ga-input)))))

(defthm ga-checked-pure-policy-preserves-credential
  (implies (member-eq (car life) '(:unlock :open))
           (let* ((next (ga-step q life id now st)) (after (car next)))
             (and (equal (g7-g after) (g7-g (car st)))
                  (equal (g7-record after) (g7-record (car st)))
                  (equal (cdr next) (cdr st))
                  (not (gg-changed (car st) after)))))
  :hints (("Goal" :use ((:instance ga-pure-policy-preserves-credential (s (car st))))))
  :rule-classes nil)

; The independent write must itself pass the identifier check and the
; ordinary authorization checks at its own position in either order.
(defthm ga-checked-policy-and-independent-write
  (implies (member-eq (car life) '(:unlock :open))
           (let* ((mid (ga-step q life id now st))
                  (after (car (ga-step q write next at mid)))
                  (allowed (ga-checked-authorized q write next at mid)))
             (and (iff (gg-changed (car st) after) allowed)
                  (implies (not allowed)
                           (and (equal (g7-g after) (g7-g (car st)))
                                (equal (g7-record after) (g7-record (car st))))))))
  :hints (("Goal" :use (ga-checked-pure-policy-preserves-credential
                         (:instance ga-checked-install-iff
                           (e write) (id next) (now at)
                           (st (ga-step q life id now st))))
           :in-theory (enable gg-changed)))
  :rule-classes nil)

(defthm ga-checked-independent-write-and-policy
  (implies (member-eq (car life) '(:unlock :open))
           (let* ((mid (ga-step q write next now st))
                  (post (ga-step q life id at mid)) (after (car post)))
             (and (iff (gg-changed (car st) after)
                       (ga-checked-authorized q write next now st))
                  (equal (g7-g after) (g7-g (car mid)))
                  (equal (g7-record after) (g7-record (car mid)))
                  (equal (cdr post) (cdr mid)))))
  :hints (("Goal"
           :use ((:instance ga-checked-install-iff (e write) (id next))
                 (:instance ga-checked-pure-policy-preserves-credential
                   (st (ga-step q write next now st)) (now at)))
           :in-theory (enable gg-changed)))
  :rule-classes nil)
