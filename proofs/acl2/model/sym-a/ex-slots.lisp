; 30A. Project one slot without moving any logical commit or its time.
(in-package "ACL2")
(include-book "../g7-scope")

(defun ex-slot-command (q e)
  (if (or (equal (cadr e) q) (g7-revoke-p q e))
      e
    '(:unrelated)))

(defun ex-slot-history (q history)
  (if (atom history) nil
    (cons (ex-slot-command q (car history)) (ex-slot-history q (cdr history)))))

(local
 (defthm ex-unrelated-command-stutters
   (equal (g7-step q '(:unrelated) now st) st)
   :hints (("Goal" :use ((:instance g7-scope-frame (e '(:unrelated)) (other q) (alt st)))
            :in-theory (enable g7-step g7-current g7-slotp g7-revoke-p)))))

(defthm ex-slot-command-frame
  (equal (g7-step q (ex-slot-command q e) now st)
         (g7-step q e now st))
  :hints (("Goal" :in-theory (disable g7-exec g7-slotp g7-branch))))

; Per-slot projection admits arbitrary interleaving with another active
; slot of the same client. Registration-wide revocation is preserved.
(defthm ex-slot-history-frame
  (equal (g7-exec q (ex-slot-history q history) now st)
         (g7-exec q history now st))
  :hints (("Goal" :induct (g7-exec q history now st)
           :in-theory (disable ex-slot-command))))
