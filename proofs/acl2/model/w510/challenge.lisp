; W5.10a PI-F1 (GOALS 335-345, 391) and the separate A8 example.
(in-package "ACL2")
(include-book "../fido/store")
(include-book "../fido/contracts")
(include-book "../g7-domain")

; One FIDO2 slot. FS is (pending . log), initially NIL. Keep the pkg10
; log across generation changes. SCOPE is the caller's current (q gen).
; RUN is the G7 triple (serial purpose deadline). The serial denotes the
; sampled challenge. Random sampling is external, freshness is checked.
; AUTHENTICATED on finalize includes outer authentication and the token
; check. VERIFIED is the assertion verdict. Neither is session admission.
(defun w5f-matches (scope run fs)
  (and (car fs) (equal (caar fs) scope) (equal (cadar fs) run)
       (eq (fi-state (car run) (cdr fs)) :live)))

(defun w5f-enabled (op scope run now authenticated verified fs)
  (declare (ignore scope verified))
  (and (eq op :issue) authenticated (not (car fs))
       (posp (car run)) (member-eq (cadr run) '(:ordinary :2fa_update))
       (g7-before now (caddr run))
       (eq (fi-state (car run) (cdr fs)) :fresh)))

(defun w5f-bound (op scope run now authenticated verified fs)
  (declare (ignore verified))
  (and (eq op :accept) authenticated (w5f-matches scope run fs)
       (g7-before now (caddr run))))

(defun w5f-accept (op scope run now authenticated verified fs)
  (and verified (w5f-bound op scope run now authenticated verified fs)))

(defun w5f-cancel (op scope run authenticated fs)
  (and (eq op :cancel) authenticated (w5f-matches scope run fs)))

(defun w5f-expire (op scope run now fs)
  (and (eq op :expire) (w5f-matches scope run fs)
       (natp now) (natp (caddr run)) (<= (caddr run) now)))

(defun w5f-retire (kind id fs)
  (cons nil (cons (list kind id t) (cdr fs))))

; :invalidate is the local effect of an authorized block, replacement or
; revocation. Retire the stored pending run even if the command has none.
(defun w5f-step (op scope run now authenticated verified fs)
  (cond ((w5f-enabled op scope run now authenticated verified fs)
         (cons (list scope run) (cons (list :issue (car run) t) (cdr fs))))
        ((w5f-bound op scope run now authenticated verified fs)
         (w5f-retire (if verified :accept :fail-bound) (car run) fs))
        ((w5f-cancel op scope run authenticated fs)
         (w5f-retire :cancel (car run) fs))
        ((w5f-expire op scope run now fs)
         (w5f-retire :expire (car run) fs))
        ((and (eq op :invalidate) (car fs))
         (w5f-retire :cancel (caadar fs) fs))
        (t fs)))

; Postconditions on the actual pkg10 state. Expiry is a strict cutoff,
; independently of when the expiry observation is scheduled.
(defun w5f-effect (op scope run now authenticated verified fs)
  (let* ((next (w5f-step op scope run now authenticated verified fs))
         (auth (w5f-accept op scope run now authenticated verified fs))
         (pre (fi-state (car run) (cdr fs)))
         (post (fi-state (car run) (cdr next))))
    (and
     (implies (w5f-enabled op scope run now authenticated verified fs)
              (and (not (car fs)) (eq pre :fresh) (posp (car run))
                   (natp (caddr run)) (< now (caddr run))
                   (equal (car next) (list scope run)) (eq post :live)))
     (implies (and (eq op :issue)
                   (not (w5f-enabled op scope run now authenticated verified fs)))
              (equal next fs))
     (implies auth
              (and (eq op :accept) authenticated verified
                   (equal (caar fs) scope) (equal (cadar fs) run)
                   (g7-before now (caddr run)) (eq pre :live)
                   (not (car next)) (eq post :consumed)))
     (implies (w5f-bound op scope run now authenticated verified fs)
              (and (not (car next))
                   (if verified (and auth (eq post :consumed))
                     (and (not auth) (eq post :invalid)))))
     (implies (and (eq op :accept)
                   (not (w5f-bound op scope run now authenticated verified fs)))
              (and (not auth) (equal next fs)))
     (implies (w5f-cancel op scope run authenticated fs)
              (and (not (car next)) (eq post :cancelled)))
     (implies (w5f-expire op scope run now fs)
              (and (not (car next)) (eq post :expired)))
     (implies (eq op :invalidate)
              (and (not (car next))
                   (implies (and (car fs)
                                 (eq (fi-state (caadar fs) (cdr fs)) :live))
                            (eq (fi-state (caadar fs) (cdr next)) :cancelled)))))))

(local (in-theory (disable fi-state fi-consumed-count)))

(defthm w5f-conforms
  (w5f-effect op scope run now authenticated verified fs)
  :rule-classes nil)

(defthm w5f-retains-terminal
  (implies (pf-terminal (fi-state id (cdr fs)))
           (equal (fi-state id (cdr (w5f-step op scope run now authenticated verified fs)))
                  (fi-state id (cdr fs))))
  :hints (("Goal" :in-theory (disable pf-terminal w5f-enabled w5f-bound
                                      w5f-expire w5f-cancel)))
  :rule-classes nil)

(defthm w5f-no-reuse
  (implies (or (pf-terminal (fi-state (car run) (cdr fs)))
               (<= (caddr run) now))
           (not (w5f-accept op scope run now authenticated verified fs)))
  :rule-classes nil)

; Connect each actual verdict to the counted pulse. FI-CONSUMED-COUNT-ONCE
; gives the bound on this same counter for every log.
(local
 (defthm w5f-count-head
   (equal (fi-consumed-count id (cons e log))
          (+ (if (car (pf-sel-step id (fi-state id log) e)) 1 0)
             (fi-consumed-count id log)))
   :hints (("Goal" :expand ((fi-consumed-count id (cons e log)))))))

(defthm w5f-pulse
  (let ((next (w5f-step op scope run now authenticated verified fs)))
    (equal (fi-consumed-count id (cdr next))
           (+ (if (and (equal id (car run))
                       (w5f-accept op scope run now authenticated verified fs))
                  1 0)
              (fi-consumed-count id (cdr fs)))))
  :rule-classes nil)

; The live projection is exactly the single occupied slot, pointwise
; for each identifier. No second pending ceremony survives a transition.
(defun w5f-aligned (id fs)
  (iff (eq (fi-state id (cdr fs)) :live)
       (and (car fs) (equal id (caadar fs)))))

(defthm w5f-aligned-initial
  (w5f-aligned id nil)
  :hints (("Goal" :in-theory (enable fi-state))))

(local
 (defthm w5f-state-head
   (equal (fi-state id (cons e log))
          (cdr (pf-sel-step id (fi-state id log) e)))
   :hints (("Goal" :expand ((fi-state id (cons e log)))))))

(defthm w5f-maintains-alignment
  (implies (w5f-aligned id fs)
           (w5f-aligned id (w5f-step op scope run now authenticated verified fs)))
  :rule-classes nil)

; A8 (GOALS 470, 771, 1221, 1266). One authenticator, PIN method and
; fixed window. The authenticator owns this independent counter. Supply
; every local attempt, including successes and attempts with no request.
; There is no reset or recovery operation within the window. Reuse of a
; scoped authorization is not another LocalUV. Enforcement is external.
(defun w5f-uv-allowed (attempt count)
  (and attempt (natp count) (< count 3)))

(defun w5f-uv-step (attempt count)
  (if (w5f-uv-allowed attempt count) (+ 1 count) count))

(defthm w5f-a8
  (implies (fi-a8-window count 3)
           (let ((next (w5f-uv-step attempt count)))
             (and (fi-a8-window next 3)
                  (<= count next)
                  (implies (and attempt (< count 3)) (equal next (+ 1 count)))
                  (implies (or (not attempt) (= count 3))
                           (and (not (w5f-uv-allowed attempt count))
                                (equal next count))))))
  :rule-classes nil)

(assert-event
 (let* ((s '(:slot 1)) (r '(11 :ordinary 20))
        (a (w5f-step :issue s r 10 t nil nil))
        (b (w5f-step :accept s r 11 t t a))
        (c (w5f-step :accept s r 11 t nil a))
        (d (w5f-step :expire s r 20 nil nil a)))
   (and (w5f-accept :accept s r 11 t t a)
        (eq (fi-state 11 (cdr b)) :consumed)
        (eq (fi-state 11 (cdr c)) :invalid)
        (eq (fi-state 11 (cdr d)) :expired)
        (not (w5f-accept :accept s r 20 t t a))
        (equal (w5f-step :issue s r 12 t nil b) b)
        (equal (w5f-step :accept s r 11 nil nil a) a)
        (equal (w5f-step :accept '(:slot 2) r 11 t t a) a)
        (equal (w5f-uv-step t (w5f-uv-step t (w5f-uv-step t 0))) 3)
        (not (w5f-uv-allowed t 3)))))
