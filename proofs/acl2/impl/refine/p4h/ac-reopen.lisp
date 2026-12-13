;; Relate the row-based W7.4c API to raw handler execution, without
;; requiring wc-order, a single-effect receipt, or an N/K instance.
(in-package "ACL2")
(include-book "ac-budget")
(include-book "../reopen/rows")
(defun ph-command (client x)
  (if (eq (car x) :unlock) (list :unlock client (cadr x) (caddr x))
    (let ((row (cadr x)))
      (list :rx (h-get :wire row) (h-get :now row) (h-get :obs row) nil))))
(defun ph-commands (client xs)
  (if (atom xs) nil
    (cons (ph-command client (car xs)) (ph-commands client (cdr xs)))))
(local
 (defthm ph-raw-step
  (implies (wc-l3-step x st)
           (equal (ph-post (ph-command client x) st) (wc-post client x st)))
  :hints (("Goal" :use ((:instance r-real-projections (row (cadr x))))
           :in-theory (e/d (ph-post h-handle wp-at) (r-real h-read r-enter))))))
(defthm ph-same-execution
  (implies (wc-concrete initial client xs)
           (equal (ph-run initial (ph-commands client xs)) (wc-last initial client xs)))
  :hints (("Goal" :induct (wc-concrete initial client xs)
           :in-theory (disable ph-command wc-l3-step wc-post))))
(defthm ph-reopen-ledger
  (let* ((slot (h-slot-id client "opaque")) (ops (ph-stream slot initial (ph-commands client xs)))
         (w (wc-last initial client xs)))
    (implies (and (ph-initial slot initial) (wc-concrete initial client xs))
             (and (equal (ph-view (wc-book client w) (h-get :params w))
                         (list (h-get :params initial) (ph-int ops)
                               (ph-count :unlock (ph-gen ops) (ph-int ops) ops)
                               (ph-count :reserve (ph-gen ops) (ph-int ops) ops)))
                  (ph-checked ops (h-get :params initial)))))
  :hints (("Goal" :use
           ((:instance ph-walk (slot (h-slot-id client "opaque"))
                       (xs (ph-commands client xs)))
            (:instance ph-enumerated (p (h-get :params initial))
                       (ops (ph-stream (h-slot-id client "opaque") initial (ph-commands client xs)))))
           :in-theory (e/d (ph-at) (ph-count ph-gen ph-int ph-fold ph-view ph-commands
                                    ph-stream wc-last wc-concrete ph-checked ph-run))))
  :rule-classes nil)
