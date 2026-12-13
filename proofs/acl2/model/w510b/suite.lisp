(in-package "ACL2")
(include-book "plans")

(defun wb-case (case)
  (wb-run (nth 4 case) 1 (cadddr case) (wb-init (caddr case)) nil))
(defun wb-prefixes (cases)
  (if (atom cases) t
    (and (wb-all-safe (wb-case (car cases))) (wb-prefixes (cdr cases)))))
(defthm wb-case-inventory
  (and (equal (len *wb-cases*) 178)
       (no-duplicatesp-equal (strip-cars *wb-cases*))
       (wb-prefixes *wb-cases*))
  :rule-classes nil)
