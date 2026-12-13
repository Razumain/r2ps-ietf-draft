; W5.10. Recover the six concrete formulas by functional instantiation.
; All selectors specialize here. No such choice is made in the five
; generic books. Check translated terms independently at the end.
(in-package "ACL2")
(include-book "history")
(include-book "origin")
(include-book "observe")
(include-book "../g7-history")
(include-book "../g7-origin")
(include-book "../mi-observations")

(defconst *gg-nk-subst*
  '((gg-params (lambda () *g7-limits*))
    (gg-freeze nk-blocked)
    (gg-epoch nk-epoch)
    (po-b nk-b)
    (po-admit nk-admit)
    (po-aux-ok nk-aux-ok)
    (po-update nk-update)
    (po-step nk-step)
    (sp-filter sp-allow)
    (gg-authorized g7-authorized)
    (gg-budget g7-budget)
    (gg-pa g7-pa)
    (gg-unlock-ticket g7-unlock-ticket)
    (gg-revoke-p g7-revoke-p)
    (gg-factor g7-factor)
    (gg-can-reserve g7-can-reserve)
    (gg-reserve g7-reserve)
    (gg-clear-attempt g7-clear-attempt)
    (gg-frozen g7-frozen)
    (gg-close-attempt g7-close-attempt)
    (gg-may-open g7-may-open)
    (gg-open g7-open)
    (gg-may-unlock g7-may-unlock)
    (gg-unlock g7-unlock)
    (gg-start-work g7-start-work)
    (gg-end-work g7-end-work)
    (gg-endable g7-endable)
    (gg-live-service g7-live-service)
    (gg-progress g7-progress)
    (gg-step g7-step)
    (gg-exec g7-exec)
    (gg-change g7-change)
    (gg-write g7-write)
    (gg-observed-write g7-observed-write)
    (gg-held g7-held)
    (gg-issued g7-issued)
    (gg-earlier g7-earlier)
    (gg-changed mi-changed)
    (gg-snapshots mi-snapshots)
    (gg-notices mi-notices)))

(defmacro gg-specialize (name generic formula)
  `(defthm ,name ,formula
     :hints (("Goal" :by (:functional-instance ,generic ,@*gg-nk-subst*)
              :expand ((g7-exec q history now s)
                       (g7-earlier tag v q xs now s)
                       (mi-snapshots q xs now s)
                       (mi-notices q xs now s))
              :in-theory (e/d (po-shape ,@(strip-cadrs (cdr *gg-nk-subst*)))
                              (mi-write-history))))
     :rule-classes nil))

(gg-specialize gg-nk-install-iff-notice gg-install-iff-notice
  (let* ((after (g7-step q e now s))
         (ev (g7-change q e now s)) (write (g7-write q s after)))
    (and (iff write ev)
         (iff ev (g7-authorized q e now s))
         (equal write (g7-observed-write ev))
         (implies ev
                  (and (equal (nth 7 ev) (g7-authority e))
                       (equal (nth 3 ev) (g7-run (cadddr e)))
                       (equal (car (g7-spent after)) (g7-token (nth 7 ev))))))))

(gg-specialize gg-nk-both-rounds gg-both-rounds
  (let* ((s (g7-exec q xs 0 (g7-empty)))
         (p (cadddr e)) (a (g7-authority e))
         (update (eq (car p) :update)))
    (implies (g7-authorized q e now s)
             (and (g7-earlier :offers (list (g7-offer p) (and update a))
                              q xs 0 (g7-empty))
                  (implies update
                           (g7-earlier :session a q xs 0 (g7-empty)))))))

(gg-specialize gg-nk-no-double-consumption gg-no-double-consumption
  (let* ((after (g7-step q e now s))
         (later (g7-exec q xs (+ 1 now) after)))
    (implies (and (g7-authorized q e now s)
                  (g7-authorized q next time later))
             (not (equal (g7-token (g7-authority e))
                         (g7-token (g7-authority next)))))))

(gg-specialize gg-nk-no-install gg-no-install
  (implies (not (g7-authorized q e now s))
           (let ((after (g7-step q e now s)))
             (and (equal (g7-g after) (g7-g s))
                  (equal (g7-record after) (g7-record s))
                  (equal (g7-spent after) (g7-spent s))))))

(gg-specialize gg-nk-changed-iff gg-changed-iff
  (let ((after (g7-step q e now s)))
    (and (iff (mi-changed s after) (g7-change q e now s))
         (implies (mi-changed s after)
                  (and (g7-authorized q e now s)
                       (equal (g7-write q s after)
                              (g7-observed-write (g7-change q e now s))))))))

(gg-specialize gg-nk-write-history gg-write-history
  (equal (mi-snapshots q xs now s) (mi-notices q xs now s)))

; Compare functional substitution on the generic theorem with both
; the newly checked corollary and the unchanged legacy statement.
(defun gg-compare (triples mapping wrld)
  (declare (xargs :mode :program))
  (if (endp triples) t
    (let* ((row (car triples))
           (general (getpropc (car row) 'theorem nil wrld))
           (instance (getpropc (cadr row) 'theorem nil wrld))
           (legacy (getpropc (caddr row) 'theorem nil wrld)))
      (and general instance legacy
           ; The only lambda in the substitution is definition-internal.
           (not (member-eq 'gg-params (all-fnnames general)))
           (equal instance legacy)
           (equal (sublis-fn-simple mapping general) instance)
           (gg-compare (cdr triples) mapping wrld)))))

(defconst *gg-targets*
  '(
    (gg-install-iff-notice gg-nk-install-iff-notice g7-install-iff-notice)
    (gg-both-rounds gg-nk-both-rounds g7-both-rounds)
    (gg-no-double-consumption gg-nk-no-double-consumption g7-no-double-consumption)
    (gg-no-install gg-nk-no-install g7-no-install)
    (gg-changed-iff gg-nk-changed-iff mi-changed-iff)
    (gg-write-history gg-nk-write-history mi-write-history)))

(defun gg-nk-exact (wrld)
  (declare (xargs :mode :program))
  (and (equal (len *gg-targets*) 6)
       (gg-compare *gg-targets*
                   (pairlis$ (strip-cars (cdr *gg-nk-subst*))
                             (strip-cadrs (cdr *gg-nk-subst*)))
                   wrld)))
(make-event
 (if (gg-nk-exact (w state))
     (value '(value-triple :gg-six-exact))
   (er soft 'gg-nk-exact "A concrete G7 formula differs from its instance.")))
