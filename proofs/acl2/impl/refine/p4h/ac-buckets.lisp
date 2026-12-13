;; Bins are indexed by the installation occurrence number within this slot
;; and by the genuine success count since that installation. Charge and lift
;; identities are strict command-prefix lengths. Neither resets on a boundary.
(in-package "ACL2")
(include-book "ac-run")
(defun ph-gen (ops)
  (if (atom ops) 0
    (+ (if (eq (car ops) :install) 1 0) (ph-gen (cdr ops)))))
(defun ph-int (ops)
  (if (atom ops) 0
    (case (car ops)
      (:install 0)
      (:success (+ 1 (ph-int (cdr ops))))
      (otherwise (ph-int (cdr ops))))))
(defun ph-occ (k g a ops)
  (if (atom ops) nil
    (let ((past (ph-occ k g a (cdr ops))))
      (if (and (eq (car ops) k) (equal (ph-gen (cdr ops)) g)
               (equal (ph-int (cdr ops)) a))
          (cons (len (cdr ops)) past)
        past))))
(defthm ph-empty-later
  (implies (or (< (ph-gen ops) g)
               (and (equal (ph-gen ops) g) (< (ph-int ops) a)))
           (not (ph-occ k g a ops)))
  :hints (("Goal" :induct (len ops) :in-theory (enable ph-gen ph-int ph-occ))))
(defun ph-count (k g a ops) (len (ph-occ k g a ops)))
(defthm ph-enumerated
  (equal (ph-fold ops p)
         (list p (ph-int ops)
               (ph-count :unlock (ph-gen ops) (ph-int ops) ops)
               (ph-count :reserve (ph-gen ops) (ph-int ops) ops)))
  :hints (("Goal" :induct (len ops) :in-theory (enable ph-next)))
  :rule-classes nil)
(defthm ph-cap-current
  (implies (ph-fit (ph-fold ops p))
           (<= (ph-count :reserve (ph-gen ops) (ph-int ops) ops)
               (h-cap (ph-count :unlock (ph-gen ops) (ph-int ops) ops) p)))
  :hints (("Goal" :use ph-enumerated :in-theory (e/d (ph-fit) (ph-count ph-fold))))
  :rule-classes nil)
;; Look backwards to the most recent commit that changed this bin.
;; In particular this needs no assumption that B is nondecreasing.
(defthm ph-cap-all
  (implies (ph-checked ops p)
           (<= (ph-count :reserve g a ops) (h-cap (ph-count :unlock g a ops) p)))
  :hints (("Goal" :induct (len ops) :in-theory (disable ph-fold))
          ("Subgoal *1/1" :use ph-cap-current))
  :rule-classes nil)
(defthm ph-arbitrary-history
  (let* ((xs (nthcdr j commands)) (ops (ph-stream slot initial xs))
         (v (ph-at slot (ph-run initial xs))) (p (h-get :params initial)))
    (implies (ph-initial slot initial)
             (and (equal v (list p (ph-int ops)
                                 (ph-count :unlock (ph-gen ops) (ph-int ops) ops)
                                 (ph-count :reserve (ph-gen ops) (ph-int ops) ops)))
                  (<= (ph-count :reserve g a ops)
                      (h-cap (ph-count :unlock g a ops) p)))))
  :hints (("Goal" :use ((:instance ph-walk (xs (nthcdr j commands)))
                         (:instance ph-enumerated (ops (ph-stream slot initial (nthcdr j commands)))
                                    (p (h-get :params initial)))
                         (:instance ph-cap-all (ops (ph-stream slot initial (nthcdr j commands)))
                                    (p (h-get :params initial))))
           :in-theory (theory 'minimal-theory)))
  :rule-classes nil)
