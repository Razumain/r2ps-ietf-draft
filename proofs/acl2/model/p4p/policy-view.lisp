; GOALS 381-385 and 710-714. Extend the W5.10a observer with commit
; time and *both* session-end labels, including cross-slot revocation.
; Records, tickets, input data, and internal reasons are never metadata.
(in-package "ACL2")
(include-book "../w510/view")
(include-book "../sym-c/g3-observer")
(include-book "../sym-c/g6-dedicated")

(defun pv-peer (q db) (j-other q (j-reg (car q) db)))
(defun pv-policy (q x now db)
  (sp-pub (list (nfix now) (j-public-view q x now db)
                (j-erasure (pv-peer q db) (pv-peer q (j-next q x now db))))))
(defun pv-clock (xs)
  (if (atom xs) nil (cons (nfix (caddar xs)) (pv-clock (cdr xs)))))
(defun pv-run (xs db)
  (if (atom xs) nil
    (let ((q (caar xs)) (x (cadar xs)) (now (caddar xs)))
      (cons (pv-policy q x now db)
            (pv-run (cdr xs) (j-next q x now db))))))
(defun pv-column (n xs)
  (if (atom xs) nil (cons (nth n (cadar xs)) (pv-column n (cdr xs)))))

(defthm pv-label
  (g3-output (sp-pub label))
  :hints (("Goal" :in-theory (enable g3-output sp-pub dy-old ds-op))))
(local (in-theory (disable j-public-view j-erasure j-next j-follow j-exec
                           j-call j-reg j-other sp-pub g3-output j-no-retention)))
(defthm pv-observer
  (let ((obs (pv-run xs db)))
    (and (equal (pv-column 0 obs) (pv-clock xs))
         (equal (pv-column 1 obs) (j-follow xs db))
         (equal (len obs) (len xs))))
  :hints (("Goal" :induct (pv-run xs db)
           :in-theory (enable sp-pub j-follow))))
(defthm pv-visible
  (g3-outputs (pv-run xs db))
  :hints (("Goal" :induct (pv-run xs db) :in-theory (enable g3-outputs))))
(defthm pv-append
  (equal (pv-run (append xs ys) db)
         (append (pv-run xs db) (pv-run ys (j-exec xs db))))
  :hints (("Goal" :induct (pv-run xs db) :in-theory (e/d (j-exec) (pv-policy)))))
(defthm pv-later
  (let* ((x (j-call q g a left nonce iat checks))
         (y (j-call q g a right nonce iat checks))
         (l (list q x now)) (r (list q y now)))
    (equal (pv-run (append before (cons l after)) db)
           (pv-run (append before (cons r after)) db)))
  :hints (("Goal" :use ((:instance j-paired-view (db (j-exec before db)) (xs after)))
           :in-theory (disable j-at)))
  :rule-classes nil)

; Both device roles and prior results. Explicit agreement output is
; retained, including when the same input was also used under DE-PWD.
(defthm pv-roles
  (g3-outputs (sc6-frame d a prior tr))
  :hints (("Goal" :induct (sc6-frame d a prior tr)
           :in-theory (e/d (sc6-frame sc6-observe) (cp-view cp-initial)))))

; Do not confuse disclosure by the observer projection with knowledge
; of a target. MI and CP conclusions are derived from producer validity.
(defun pv-all (xs db d a prior device requests replies)
  (append (pv-run xs db) (sc6-frame d a prior device) (mi-public requests replies)))
(defthm pv-complete
  (iff (member-equal x (pv-all xs db d a prior device requests replies))
       (or (member-equal x (pv-run xs db))
           (member-equal x (sc6-frame d a prior device))
           (member-equal x (mi-public requests replies))))
  :hints (("Goal" :in-theory (disable pv-run sc6-frame mi-public))))
(defthm pv-publication
  (implies (ra-valid fix cfg replies)
           (g3-outputs (pv-all xs db d a prior device requests replies)))
  :hints (("Goal" :use ((:instance mi-public-frame (tr replies) (xs requests)))
           :in-theory (disable mi-frame pv-run sc6-frame mi-public ra-valid)))
  :rule-classes nil)
(defthm pv-protected
  (implies (and (ra-valid fix cfg replies) (sp-shapes requests) (not (sp-lost sid requests)))
           (let* ((extra (pv-all xs db d a prior device requests replies))
                  (view (g3-frame extra requests)))
             (and (not (derivable-p (sp-key sid) view))
                  (not (derivable-p (sp-cek sid) view))
                  (implies (not (eq (car data) :public))
                           (not (derivable-p (sp-data sid data) view))))))
  :hints (("Goal" :use (pv-publication
                         (:instance g3-prefix (xs (pv-all xs db d a prior device requests replies))
                                    (tr requests) (d data)))
           :in-theory (disable pv-all g3-frame ra-valid sp-shapes sp-lost sp-data
                               sp-key sp-cek derivable-p)))
  :rule-classes nil)
