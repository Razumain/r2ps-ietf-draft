;; Executable check, distinct from the universal handler theorems.
(in-package "ACL2")
(include-book "ac-reopen")
(include-book "../reopen/tests")
;; Use the checked prior states to avoid recomputing cryptographic calls.
(defun ph-rows (initial client xs)
  (if (atom xs) nil
    (cons (ph-observe (h-slot-id client "opaque") (ph-command client (car xs))
                      (wc-last initial client (cdr xs)))
          (ph-rows initial client (cdr xs)))))
(defthm ph-rows-exact
  (implies (wc-concrete initial client xs)
           (equal (ph-stream (h-slot-id client "opaque") initial (ph-commands client xs))
                  (ph-rows initial client xs)))
  :hints (("Goal" :induct (wc-concrete initial client xs)
           :in-theory (disable ph-command wc-l3-step wc-post))))
(r-freeze *ph-sample* (ph-rows (wf-init) *ci-client* *wc-sample*))
(defthm ph-observed-example
  (let ((ops *ph-sample*))
    (and (equal ops '(:success :reserve :unlock nil :reserve :failure :reserve))
         (equal (ph-occ :reserve 0 0 ops) '(5 2 0))
         (equal (ph-occ :unlock 0 0 ops) '(4))
         (not (ph-occ :reserve 0 1 ops))
         (equal (ph-int ops) 1)
         (equal (ph-window ops 0 nil nil) '(:excess . 3))
         (equal (ph-window ops 1 nil nil) '(:inclusive . 0))
         (equal (ph-window ops 1 '(6) nil) '(nil . 0))
         (equal (ph-window ops 1 '(6) '(1)) '(:inclusive . 5))))
  :rule-classes nil)
