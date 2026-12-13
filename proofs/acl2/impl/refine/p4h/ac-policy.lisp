;; PI-3 and PI-4. Project just the public counters and their fixed parameters.
(in-package "ACL2")
(include-book "../../handlers/maintenance")
(include-book "../../handlers/dispatch")

(defun ph-view (s p) (list p (po-i s) (po-h s) (po-c s)))
(defun ph-at (slot st) (ph-view (h-row :policy slot st) (h-get :params st)))
(defun ph-next (kind v)
  (let ((p (car v)) (i (cadr v)) (h (caddr v)) (c (cadddr v)))
    (case kind
      (:install (list p 0 0 0))
      (:success (list p (+ 1 i) 0 0))
      (:unlock (list p i (+ 1 h) c))
      (:reserve (list p i h (+ 1 c)))
      (otherwise v))))
(defun ph-fit (v) (<= (cadddr v) (h-cap (caddr v) (car v))))
;; Only a grant of additional capacity or a new charge needs a fresh cap check.
(defun ph-effect (kind v w)
  (and (equal w (ph-next kind v))
       (implies (member-eq kind '(:reserve :unlock)) (ph-fit w))))
(local (in-theory (disable po-i po-h po-c)))
(defthm ph-move
  (implies (h-account k s p)
           (ph-effect k (ph-view s p) (ph-view (h-account k s p) p)))
  :hints (("Goal" :use ((:instance h-account-transition (event k))
                         (:instance h-account-bounded (s (h-account k s p))))
           :in-theory (enable h-account-effect)))
  :rule-classes nil)
(defthm ph-neutral
  (implies (and (member-eq k '(:failure :expire)) (h-account k s p))
           (equal (ph-view (h-account k s p) p) (ph-view s p)))
  :hints (("Goal" :use ph-move)))
(defthm ph-zero
  (implies (h-account-params p)
           (equal (ph-view (h-zero) p) (list p 0 0 0)))
  :hints (("Goal" :use h-account-initial)))
(in-theory (disable ph-view ph-at ph-next ph-fit ph-effect))
