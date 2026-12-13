; Ordering of competing decisions under P3. A rejected proposal is
; checked with the actual permission predicate, never appended as a commit.
(in-package "ACL2")
(include-book "account")
(defun w17-pending (s) (w17-release s 2 0 (w17-free s)))
(defun w17-order (s lift-first)
  (let* ((tr (w17-pending s))
         (lift '(:reopen-admin 0 0 :authorized)) (finish '(:ke3 2 0 :verified))
         (chosen (if lift-first lift finish)) (later (if lift-first finish lift))
         (post (cons chosen tr)) (b (w17-nk post)))
    (and (w17-account-ok s post)
         (w17-projection s tr '(0 2 0 2) 2 0 :released)
         (oa-nk-valid s (cons lift tr) *w17-limits*)
         (oa-nk-valid s (cons finish tr) *w17-limits*)
         (not (oa-nk-permits later post *w17-limits*))
         (equal (nk-step (oa-action later) b *w17-limits*) b)
         (not (oa-phase s (oa-ticket s finish) post))
         (if lift-first
             (w17-projection s post '(0 2 1 2) 0 1 nil)
           (w17-projection s post '(1 0 0 0) 0 0 nil)))))
(defun w17-limit (s)
  (w17-release s 4 1 (w17-close s 3 1 (w17-admin s))))
(defun w17-closed-gate (s tr)
  (and (not (oa-nk-permits (list :ke1 5 1 (oa-device-ref s 5)) tr *w17-limits*))
       (not (oa-nk-permits '(:reopen-admin 0 1 :authorized) tr *w17-limits*))))
; The model delegates deadline ordering to the caller. Supply the
; expiration input at the exclusive cutoff only.
(defun w17-limit-result (s now)
  (let* ((tr (w17-limit s)) (expire (<= (+ 100 10) now))
         (event (if expire '(:expire 4 1) '(:ke3 4 1 :verified)))
         (post (cons event tr)))
    (and (w17-admin-observed s) (w17-account-ok s post)
         (w17-projection s tr '(0 4 1 4) 2 1 :released)
         (w17-closed-gate s tr)
         (not (nk-blocked (w17-nk tr) *w17-limits*))
         (not (oa-nk-permits '(:ke3 4 1 :verified) post *w17-limits*))
         (if expire
             (and (w17-closed-gate s post)
                  (w17-projection s post '(0 4 1 4) 2 1 nil)
                  (nk-blocked (w17-nk post) *w17-limits*))
           (and (w17-projection s post '(1 0 0 0) 0 1 nil)
                (not (nk-blocked (w17-nk post) *w17-limits*)))))))
(defthm w17-g5cancel
  (and (w17-setup :cancel) (w17-order (w17-subject :cancel) t))
  :rule-classes nil)
(defthm w17-g5finish
  (and (w17-setup :finish) (w17-order (w17-subject :finish) nil))
  :rule-classes nil)
(defthm w17-g5block
  (and (w17-setup :block) (w17-limit-result (w17-subject :block) 110))
  :rule-classes nil)
(defthm w17-g5last
  (and (w17-setup :last) (w17-limit-result (w17-subject :last) 100))
  :rule-classes nil)
