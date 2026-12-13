;; Derive the interval list from the measured prefix. The empty initial
;; interval counts. Every command uses its incoming interval. Include the
;; unfinished interval after the final authorized, nonterminal success.
(in-package "ACL2")
(include-book "ac-budget")
(defun ph-current (ops) (cons (ph-gen ops) (ph-int ops)))
(defun ph-visited (ops)
  (if (atom ops) (list (cons 0 0))
    (add-to-set-equal (ph-current (cdr ops)) (ph-visited (cdr ops)))))
(defun ph-bins (ops allowed stops)
  (let ((bins (ph-visited ops)))
    (if (and (consp ops) (eq (car ops) :success)
             (not (ph-stop ops allowed stops)))
        (add-to-set-equal (ph-current ops) bins)
      bins)))
(defthm ph-visited-unique
  (no-duplicatesp-equal (ph-visited ops)))
(defthm ph-bins-unique
  (no-duplicatesp-equal (ph-bins ops allowed stops)))
(defthm ph-visited-all
  (implies (ph-occ k g a ops)
           (member-equal (cons g a) (ph-visited ops)))
  :hints (("Goal" :induct (len ops) :in-theory (disable ph-gen ph-int))))
(defthm ph-bins-all
  (implies (ph-occ k g a ops)
           (member-equal (cons g a) (ph-bins ops allowed stops)))
  :hints (("Goal" :use ph-visited-all
           :in-theory (disable ph-visited-all ph-occ ph-stop ph-current ph-visited))))
(defthm ph-complete
  (let* ((ops (ph-stream slot initial xs))
         (bins (ph-bins ops allowed stops))
         (bin (ph-bin (car pair) ops)))
    (implies (member-equal pair (ph-pairs slot initial xs))
             (member-equal bin bins)))
  :hints (("Goal" :use (ph-owns
                 (:instance ph-bins-all (k :reserve) (ops (ph-stream slot initial xs))
                    (g (car (ph-bin (car pair) (ph-stream slot initial xs))))
                    (a (cdr (ph-bin (car pair) (ph-stream slot initial xs))))))
           :in-theory (disable ph-bin ph-bins ph-pairs ph-archive ph-stream ph-occ
                               ph-sole-bin ph-bins-all ph-archive-issued)))
  :rule-classes nil)
(defthm ph-horizon
  (let* ((ys (ph-prefix slot initial xs limit allowed stops))
         (bins (ph-bins (ph-stream slot initial ys) allowed stops)))
    (implies (and (ph-initial slot initial) (natp limit))
             (and (no-duplicatesp-equal bins)
                  (implies (member-equal pair (ph-pairs slot initial ys))
                           (member-equal (ph-bin (car pair) (ph-stream slot initial ys)) bins))
                  (<= (ph-sum slot initial ys bins)
                      (* (len bins) (ph-q limit (h-get :params initial)))))))
  :hints (("Goal" :use
           ((:instance ph-total
             (bins (ph-bins (ph-stream slot initial (ph-prefix slot initial xs limit allowed stops))
                            allowed stops)))
            (:instance ph-complete (xs (ph-prefix slot initial xs limit allowed stops))))
           :in-theory (disable ph-sum ph-bins ph-stream ph-pairs ph-q ph-bin)))
  :rule-classes nil)
