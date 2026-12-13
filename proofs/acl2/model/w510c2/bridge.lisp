;; GOALS 302-355, 757-763. Compare independent projections on the common
;; OPAQUE accounting alphabet. A trace of ideal terms is not a byte run.
(in-package "ACL2")
(include-book "observations")
(include-book "../../impl/refine/p4h/histories")

(defun c2-operation (e)
  (and (equal (cadr e) *jf-o*)
       (case (nth 4 e)
         ((:reserve :charged) :reserve)
         ((:unlock :reopen-auto) :unlock)
         (:install :install)
         ((:open :decline) :success)
         (:failed-ke3 :failure))))
(defun c2-every-step (log prior)
  (if (atom log) prior
    (c2-every-step (cdr log) (cons (c2-operation (car log)) prior))))
(defun c2-counter-check (log ops)
  (if (atom log) t
    (let* ((e (car log)) (pre (nth 5 e)) (post (nth 6 e))
           (k (c2-operation e)) (new (cons k ops)))
      (and (equal (cdr (ph-fold ops nil))
                  (cdr (ph-view (g7-budget (jf-work pre)) nil)))
           ;; The policy deletes active work at revocation. Count its
           ;; archived charges, but do not claim a live counter thereafter.
           (if (j-dead (j-reg *jf-peer* post))
               (and (eq (nth 4 e) :revoke) (not (cdr log)) (not (jf-work post)))
             (equal (cdr (ph-fold new nil))
                    (cdr (ph-view (g7-budget (jf-work post)) nil))))
           (c2-counter-check (cdr log) new)))))
(defun c2-run-checks (keys)
  (if (atom keys) t
    (let* ((rows (wb-by-key (car keys))) (log (c2-log rows)))
      (and (consp rows)
           (c2-connected log (nth 5 (car rows)))
           (c2-counter-check log nil)
           (c2-run-checks (cdr keys))))))
(defthm c2-common-snapshots (c2-run-checks *c2-default*) :rule-classes nil)

;; Matching decision kinds are a coupling premise. No ticket, count, bound,
;; provider output or post-state equality is assumed.
(defthm c2-paid-prefix
  (let* ((past (nthcdr j commands)) (ops (c2-every-step log nil))
         (p (h-get :params initial)))
    (implies (and (ph-initial slot initial)
                  (equal (ph-stream slot initial past) ops))
             (and (equal (ph-results slot initial past g a) (ph-occ :reserve g a ops))
                  (equal (ph-at slot (ph-run initial past)) (ph-fold ops p))
                  (<= (ph-count :reserve g a ops) (h-cap (ph-count :unlock g a ops) p)))))
  :hints (("Goal" :use (ph-arbitrary-history
                         (:instance ph-walk (xs (nthcdr j commands)))
                         (:instance ph-exact-issued (xs (nthcdr j commands))))
           :in-theory (theory 'minimal-theory)))
  :rule-classes nil)

(defthm c2-measure
  (let* ((ys (ph-prefix slot initial xs limit allowed stops))
         (ops (c2-every-step log nil)) (bins (ph-bins ops allowed stops)))
    (implies (and (ph-initial slot initial) (natp limit)
                  (equal (ph-stream slot initial ys) ops))
             (and (no-duplicatesp-equal bins)
                  (implies (member-equal pair (ph-pairs slot initial ys))
                           (member-equal (ph-bin (car pair) ops) bins))
                  (<= (ph-sum slot initial ys bins)
                      (* (len bins) (ph-q limit (h-get :params initial)))))))
  :hints (("Goal" :use ph-horizon :in-theory (theory 'minimal-theory)))
  :rule-classes nil)
