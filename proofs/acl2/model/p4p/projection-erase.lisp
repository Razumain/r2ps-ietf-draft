; GOALS 201-226, 724-733. Extract actual endpoint positions from CP.
; Complete precedes local last disposition, which precedes erase at
; that endpoint. The two endpoints need not complete cleanup together.
(in-package "ACL2")
(include-book "projection-wrap")
(include-book "projection-retain")

(defun p4g-hit (kind role b e)
  (case kind
    (:match (equal e (list :match b)))
    (:complete (equal e (list :complete b)))
    (:final (cp-local-final role b e))
    (:erase (cp-local-erase role b e))))
(defun p4g-last (kind role b post)
  (and (consp post)
       (if (p4g-hit kind role b (car post)) (len (cdr post))
         (p4g-last kind role b (cdr post)))))
(local (in-theory (disable cp-local-final cp-local-erase)))
(defthm p4g-last-position
  (let ((i (p4g-last kind role b post)))
    (implies i (and (natp i) (< i (len post))
                    (p4g-hit kind role b (ra-at i post)))))
  :hints (("Goal" :induct (p4g-last kind role b post)
           :in-theory (e/d (ra-at) (p4g-hit))))
  :rule-classes nil)
(defthm p4g-none-after
  (implies (and (natp j) (< j (len post))
                (p4g-hit kind role b (ra-at j post)))
           (and (p4g-last kind role b post)
                (<= j (p4g-last kind role b post))))
  :hints (("Goal" :induct (p4g-last kind role b post)
           :in-theory (e/d (ra-at) (p4g-hit))))
  :rule-classes nil)

(local
 (defthm p4g-observed
   (and (iff (p4g-last :match role b post) (cp-seen (list :match b) post))
        (iff (p4g-last :complete role b post) (cp-seen (list :complete b) post))
        (iff (p4g-last :final role b post) (cp-finalized role b post))
        (iff (p4g-last :erase role b post) (cp-erased role b post)))
   :hints (("Goal" :induct (len post)
            :in-theory (enable cp-seen cp-finalized cp-erased)))))
(local
 (defthm p4g-limit
   (implies (p4g-last kind role b post)
            (< (p4g-last kind role b post) (len post)))
   :hints (("Goal" :use p4g-last-position))
   :rule-classes :linear))

; The maximum index of every class is used, not a supplied erasure
; index. No later final-use record may follow the selected erasure.
(defun p4g-linked (role b post)
  (let ((m (p4g-last :match role b post))
        (c (p4g-last :complete role b post))
        (f (p4g-last :final role b post))
        (e (p4g-last :erase role b post)))
    (and (implies c (and m (< m c)))
         (implies f (and c (< c f)))
         (implies e (and f (< f e))))))
(local
 (defthm p4g-role-step
   (implies (and (member-eq role '(:client :server)) (cp-step b e post))
            (cp-local-step role b e post))
   :hints (("Goal" :in-theory (e/d (cp-step) (cp-local-step cp-event-shape))))))

(local
 (defthm p4g-later-step
   (implies (and (member-eq role '(:client :server)) (p4g-linked role b post)
                 (cp-step b e post))
            (p4g-linked role b (cons e post)))
   :hints (("Goal" :use p4g-role-step
            :in-theory (e/d (cp-step cp-local-step)
                             (cp-erased cp-seen cp-finalized cp-event-shape
                              cp-both-erased p4g-role-step))))))
(defthm p4g-linked-order
  (implies (and (cp-order b post) (member-eq role '(:client :server)))
           (p4g-linked role b post))
  :hints (("Goal" :induct (cp-order b post)
           :in-theory (e/d (cp-order) (cp-step p4g-linked)))
          (and stable-under-simplificationp '(:expand (:free (r) (p4g-linked r b nil)))))
  :rule-classes nil)

(defun p4g-certificate (role b post)
  (let ((m (p4g-last :match role b post))
        (c (p4g-last :complete role b post))
        (f (p4g-last :final role b post))
        (e (p4g-last :erase role b post)))
    (and (natp m) (natp c) (natp f) (natp e)
         (< m c) (< c f) (< f e) (< e (len post))
         (equal (ra-at m post) (list :match b))
         (equal (ra-at c post) (list :complete b))
         (cp-local-final role b (ra-at f post))
         (cp-local-erase role b (ra-at e post)))))
(local (in-theory (disable ra-at cp-step cp-tail-ok cp-order cp-both-erased
                           cp-erased cp-finalized cp-seen p4g-last p4g-observed)))
(defthm p4g-certified
  (implies (and (member-eq role '(:client :server)) (cp-order b post)
                (cp-erased role b post))
           (p4g-certificate role b post))
  :hints (("Goal"
           :use (p4g-linked-order p4g-observed
                 (:instance p4g-last-position (kind :match))
                 (:instance p4g-last-position (kind :complete))
                 (:instance p4g-last-position (kind :final))
                 (:instance p4g-last-position (kind :erase)))))
  :rule-classes nil)
(defthm p4g-before-exposure
  (let* ((cut (nthcdr n post)) (past (cdr cut)))
    (implies (and (cp-tail-ok b post) (consp cut) (cp-disclosure b (car cut)))
             (and (p4g-certificate :client b past)
                  (p4g-certificate :server b past)
                  (not (equal (p4g-last :erase :client b past)
                              (p4g-last :erase :server b past))))))
  :hints (("Goal"
           :use (cp-any-prefix
                 (:instance cp-disclosure-timing (e (car (nthcdr n post)))
                            (tr (cdr (nthcdr n post))))
                 (:instance cp-tail-order (tr (cdr (nthcdr n post))))
                 (:instance p4g-certified (role :client) (post (cdr (nthcdr n post))))
                 (:instance p4g-certified (role :server) (post (cdr (nthcdr n post))))
                 (:instance cp-erasure-events-distinct
                            (e (ra-at (p4g-last :erase :client b (cdr (nthcdr n post)))
                                      (cdr (nthcdr n post))))))
           :expand (cp-tail-ok b (nthcdr n post))
           :in-theory (e/d (cp-both-erased)
                           (cp-disclosure cp-erasure-chain nthcdr))))
  :rule-classes nil)

; Preserve the live prefix in the separate combined disclosure branch.
; Exposure knowledge accumulates even if a later marker is unrelated.
(defun p4g-later (s prior xs b fs post)
  (append (cp-late b fs post) (p4g-view s prior xs)))
(defun p4g-grouped (s prior xs b fs post)
  (append (cp-late b fs post) (p4g-frame s prior xs)))
(local (in-theory (disable p4g-view p4g-frame p4g-lane p4g-cut p4g-reindex
                           derivable-p dy-derives dy-proof cp-late cp-ake
                           sp-key sp-cek sp-data cp-full-disclosure cp-matched
                           g3-frame g3-extra g3-outputs mi-public mi-frame)))
(local
 (defthm p4g-same-tree
   (equal (dy-proof x pf (p4g-later s prior xs b fs post))
          (dy-proof x pf (p4g-grouped s prior xs b fs post)))
   :hints (("Goal" :induct (dy-proof x pf (p4g-later s prior xs b fs post))
            :in-theory (e/d (dy-proof) (p4g-later p4g-grouped)))
           (and stable-under-simplificationp
                '(:use p4g-exact :in-theory (disable p4g-grouped p4g-later)
                  :expand ((p4g-later s prior xs b fs post)
                           (p4g-grouped s prior xs b fs post)))))))
(local
 (defthm p4g-same-result
   (iff (derivable-p x (p4g-later s prior xs b fs post))
        (derivable-p x (p4g-grouped s prior xs b fs post)))
   :hints (("Goal" :in-theory (disable p4g-grouped p4g-later)
            :use ((:instance dy-iff (frame (p4g-later s prior xs b fs post)))
                  (:instance dy-iff (frame (p4g-grouped s prior xs b fs post)))
                  (:instance dy-derives (frame (p4g-later s prior xs b fs post)))
                  (:instance dy-derives (frame (p4g-grouped s prior xs b fs post)))
                  (:instance dy-derives-suff (frame (p4g-later s prior xs b fs post))
                             (pf (dy-derives-witness x (p4g-grouped s prior xs b fs post))))
                  (:instance dy-derives-suff (frame (p4g-grouped s prior xs b fs post))
                             (pf (dy-derives-witness x (p4g-later s prior xs b fs post)))))))))
(local (defthm p4g-assoc (equal (append (append x y) z) (append x y z))))
(local
 (defthm p4g-groups
   (equal (p4g-grouped s prior xs b fs post)
          (g3-later (p4g-lane :effect xs) s prior (p4g-lane :device xs)
                    (mi-public (p4g-lane :service xs) (p4g-lane :response xs))
                    (p4g-lane :service xs) b fs post))
   :hints (("Goal" :in-theory (enable p4g-frame g3-frame g3-observer)))))
(defthm p4g-later-prefix
  (implies (and (p4g-admitted fix cfg xs)
                (cp-matched b (p4g-lane :service xs))
                fs (cp-tail-ok b post) (cp-full-disclosure b post))
           (let ((obs (p4g-later s prior xs b fs (nthcdr i post))))
             (and (not (derivable-p (sp-key (car b)) obs))
                  (not (derivable-p (sp-cek (car b)) obs))
                  (implies (not (eq (car d) :public))
                           (not (derivable-p (sp-data (car b) d) obs))))))
  :hints (("Goal" :use (p4g-ready
                         (:instance g3-combined (effects (p4g-lane :effect xs))
                                    (device (p4g-lane :device xs))
                                    (pub (mi-public (p4g-lane :service xs)
                                                    (p4g-lane :response xs)))
                                    (tr (p4g-lane :service xs))))
           :in-theory (disable g3-later p4g-checked p4g-grouped p4g-later)))
  :rule-classes nil)
