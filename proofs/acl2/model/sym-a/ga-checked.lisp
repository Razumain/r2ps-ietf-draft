; Run-sensitive refinement of the generic G7 transition. The auxiliary
; table records identifiers at accepted first rounds. A final command
; carries the candidate cell in the existing credential payload.
(in-package "ACL2")
(include-book "ga-store")

(defun ga-begin (q e now s)
  (and (g7-opaque q) (eq (car e) :begin) (g7-current q e s)
       (g7-begin q e now s)))
(defun ga-input (q e id issued)
  (cond ((not (g7-opaque q)) e)
        ((eq (car e) :begin)
         (and (ga-fresh (cadddr e) id issued) e))
        ((and (eq (car e) :finalize)
              (not (ga-store-recordp (cadddr e) (g7-content e) issued)))
         (update-nth 7 nil e))
        (t e)))
(defun ga-step (q e id now st)
  (let* ((issued (cdr st)) (s (car st))
         (cmd (ga-input q e id issued)))
    (cons (gg-step q cmd now s)
          (if (ga-begin q cmd now s)
              (ga-issue (cadddr cmd) id issued)
            issued))))

(local (in-theory (disable ga-bound ga-scope ga-store-recordp ga-cell-id ga-issue
                           ga-fresh g7-opaque ga-begin g7-content g7-check g7-recordp
                           g7-current g7-branch g7-has-round g7-before g7-valid-task
                           g7-valid-grant g7-mode g7-slotp g7-token g7-authority)))
(defthm ga-begin-reserves
  (implies (and (ga-begin q e now (car st)) (ga-fresh (cadddr e) id (cdr st)))
           (ga-bound (cadddr e) id (cdr (ga-step q e id now st))))
  :hints (("Goal" :in-theory (enable ga-begin)))
  :rule-classes nil)
(defthm ga-reservation-survives-step
  (implies (ga-bound p id (cdr st))
           (ga-bound p id (cdr (ga-step q e next now st))))
  :hints (("Goal" :use ((:instance ga-reservation-stable
                        (other (cadddr (ga-input q e next (cdr st))))
                        (issued (cdr st))))
           :in-theory (disable ga-input)))
  :rule-classes nil)

(local
 (defthm ga-admitted-is-original
   (let ((cmd (ga-input q e id issued)))
     (implies (and (g7-opaque q) (gg-authorized q cmd now s))
              (and (equal cmd e)
                   (ga-store-recordp (cadddr e) (g7-content e) issued))))
   :hints (("Goal" :use ((:instance gg-preconditions (e (ga-input q e id issued))))))
   :rule-classes nil))

; Discover the installation from state alone. Derive the binding and the
; independently checked reading of the whole record, before looking at
; any event. The id parameter to GA-STEP is used only on a first round.
(defthm ga-observed-install-is-bound
  (let* ((s (car st)) (after (ga-step q e id now st))
         (stored (g7-record (car after))) (p (cadddr e)))
    (implies (and (g7-opaque q) (gg-write q s (car after)))
             (and (gg-authorized q e now s)
                  (equal stored (g7-content e))
                  (equal stored (caddr (nth 6 e)))
                  (ga-store-recordp p stored (cdr st))
                  (ga-bound p (ga-cell-id stored) (cdr st)))))
  :hints (("Goal"
           :use ((:instance ga-admitted-is-original (s (car st)) (issued (cdr st)))
                 (:instance gg-no-install (s (car st)) (e (ga-input q e id (cdr st))))
                 (:instance gg-commit-state (s (car st)) (e (ga-input q e id (cdr st))))
                 (:instance gg-preconditions (s (car st))))
           :in-theory (e/d (ga-store-recordp g7-check) (ga-input g7-offer r7-record))))
  :rule-classes nil)

(defthm ga-mismatch-preserves-record
  (let* ((s (car st)) (after (car (ga-step q e id now st))))
    (implies (and (g7-opaque q)
                  (not (ga-store-recordp (cadddr e) (g7-content e) (cdr st))))
             (and (equal (g7-record after) (g7-record s))
                  (equal (g7-g after) (g7-g s))
                  (equal (g7-spent after) (g7-spent s)))))
  :hints (("Goal"
           :use ((:instance ga-admitted-is-original (s (car st)) (issued (cdr st)))
                 (:instance gg-no-install (s (car st)) (e (ga-input q e id (cdr st)))))
           :in-theory (disable ga-input)))
  :rule-classes nil)
