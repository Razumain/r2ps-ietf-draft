; W7.4. L1 view at a single slot and pending change. The generation
; ordinal g is a history index, not the numerical value of a 32-byte id.
; Keep the actual new identifier paired with the checked stored value.
(in-package "ACL2")
(include-book "../../model/g7-commit")

(defun r7-record (q gen id value)
  (list (g7-id q gen) (list id value)))

(defun r7-auth (plan old serial expiry)
  (if (eq (car plan) :update)
      (g7-task (g7-target plan) (g7-old plan) old serial expiry)
    (g7-grant plan serial expiry)))

; View of the relevant authority only. A live, single-use update task
; occupies the session cell. For grant-based operations, consumed status
; comes from the token store. Other credentials and tokens are hidden.
(defun r7-before (plan old auth spent)
  (let* ((update (eq (car plan) :update))
         (w (list (cons :session (and update auth))
                  (cons :blocked (eq (car plan) :recover)))))
    (g7-state (g7-old plan) old (and spent (list (g7-token auth))) nil
              (g7-start-work plan (and update auth) w))))

; Content and checker evidence are separate projections. Permission is
; the observed gate, never inferred from the presence of a record.
(defun r7-command (plan auth id value checked permit)
  (let ((q (g7-target plan)) (gen (+ 1 (g7-old plan))))
    (list :finalize q (g7-old plan) plan auth (r7-record q gen id value)
          (and checked (g7-check plan (r7-record q gen id checked)))
          (and permit :permit))))

(defund r7-shape (kind q g run end old serial expiry spent id value checked permit now)
  (and (g7-slotp q) (natp g) run (g7-before now end)
       (case kind
         (:enrol (and (equal g 0) (not old)))
         (:recover (and (posp g) old))
         (:update (and (posp g) old (<= end expiry)))
         (otherwise nil))
       serial (g7-before now expiry) (not spent)
       id value (equal value checked) permit))

(defthm r7-authorized
  (let* ((plan (g7-plan kind q g run end))
         (auth (r7-auth plan old serial expiry))
         (e (r7-command plan auth id value checked permit))
         (s (r7-before plan old auth spent)))
    (implies (r7-shape kind q g run end old serial expiry spent id value checked permit now)
             (g7-authorized q e now s)))
  :hints (("Goal" :in-theory (e/d (r7-shape g7-authorized g7-current g7-authority
                                  g7-content g7-at g7-put)
                                  (g7-slotp g7-before g7-check g7-id))))
  :rule-classes nil)

(defthm r7-model-write
  (let* ((plan (g7-plan kind q g run end))
         (auth (r7-auth plan old serial expiry))
         (e (r7-command plan auth id value checked permit))
         (s (r7-before plan old auth spent))
         (next (g7-step q e now s))
         (notice (g7-change q e now s)))
    (implies (r7-shape kind q g run end old serial expiry spent id value checked permit now)
             (and notice
                  (equal (g7-write q s next) (g7-observed-write notice))
                  (equal (g7-write q s next)
                         (list q g (+ 1 g) (r7-record q (+ 1 g) id value)))
                  (equal (nth 3 notice) run)
                  (equal (car (g7-spent next)) (g7-token auth))
                  (not (g7-work next)))))
  :hints (("Goal"
           :use (r7-authorized
                 (:instance g7-install-iff-notice
                    (e (r7-command (g7-plan kind q g run end)
                                   (r7-auth (g7-plan kind q g run end) old serial expiry)
                                   id value checked permit))
                    (s (r7-before (g7-plan kind q g run end) old
                                  (r7-auth (g7-plan kind q g run end) old serial expiry) spent)))
                 (:instance g7-commit-state
                    (e (r7-command (g7-plan kind q g run end)
                                   (r7-auth (g7-plan kind q g run end) old serial expiry)
                                   id value checked permit))
                    (s (r7-before (g7-plan kind q g run end) old
                                  (r7-auth (g7-plan kind q g run end) old serial expiry) spent))))
           :in-theory (e/d (r7-shape g7-content g7-authority)
                           (r7-auth g7-change g7-observed-write g7-at
                            g7-slotp g7-check g7-id g7-start-work g7-before))))
  :rule-classes nil)
