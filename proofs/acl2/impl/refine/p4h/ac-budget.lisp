;; Accounting for the measured prefix. Q takes the maximum of the whole
;; range, including the zero-unlock cap, without monotonicity of B.
(in-package "ACL2")
(include-book "ac-delivery")
(include-book "ac-window")
(defun ph-q (n p)
  (if (zp n) (h-cap 0 p)
    (max (h-cap n p) (ph-q (1- n) p))))
(defthm ph-maximum
  (implies (and (natp n) (natp h) (<= h n))
           (<= (h-cap h p) (ph-q n p)))
  :hints (("Goal" :induct (ph-q n p))
          ("Subgoal *1/2" :cases ((equal h n))))
  :rule-classes nil)
(defund ph-prefix (slot initial xs limit allowed stops)
  (nthcdr (cdr (ph-window (ph-stream slot initial xs) limit allowed stops)) xs))
(local (in-theory (disable ph-count ph-stream ph-run ph-fit ph-at ph-window ph-q ph-results
                           ph-raw ph-take ph-occ ph-window-rec)))
(defthm ph-measured-limit
  (let* ((ys (ph-prefix slot initial xs limit allowed stops))
         (ops (ph-stream slot initial ys)) (p (h-get :params initial))
         (r (len (ph-results slot initial ys g a)))
         (c (ph-count :reserve g a ops)) (h (ph-count :unlock g a ops)))
    (implies (and (ph-initial slot initial) (natp limit))
             (and (<= r c) (<= c (h-cap h p)) (<= h limit)
                  (<= (h-cap h p) (ph-q limit p))
                  (<= r (ph-q limit p)))))
  :hints (("Goal" :use
    ((:instance ph-delivery-limit (commands xs)
                (j (cdr (ph-window (ph-stream slot initial xs) limit allowed stops))))
     (:instance ph-measured-lifts (ops (ph-stream slot initial xs)))
     (:instance ph-maximum (n limit) (p (h-get :params initial))
                (h (ph-count :unlock g a (ph-stream slot initial
                                        (ph-prefix slot initial xs limit allowed stops))))))
     :in-theory (enable ph-prefix ph-take)))
  :rule-classes nil)

;; The caller chooses any list of generation/interval pairs. This even
;; bounds sums that list the same interval more than once.
(defun ph-sum (slot initial ys bins)
  (if (atom bins) 0
    (+ (len (ph-results slot initial ys (caar bins) (cdar bins)))
       (ph-sum slot initial ys (cdr bins)))))
(defthm ph-total
  (let ((ys (ph-prefix slot initial xs limit allowed stops)))
    (implies (and (ph-initial slot initial) (natp limit))
             (<= (ph-sum slot initial ys bins)
                 (* (len bins) (ph-q limit (h-get :params initial))))))
  :hints (("Goal" :induct (len bins))
          ("Subgoal *1/1" :use ((:instance ph-measured-limit
                                          (g (caar bins)) (a (cdar bins))))))
  :rule-classes nil)
