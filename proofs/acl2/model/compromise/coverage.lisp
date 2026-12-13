; G6 finite coverage. Each operation contributes one opaque reference.
; No type or uniqueness assumption on the references or ledger is needed.
(in-package "ACL2")

; Retain the last occurrence of each reference.
(defun cp-distinct (xs)
  (cond ((atom xs) nil)
        ((member-equal (car xs) (cdr xs)) (cp-distinct (cdr xs)))
        (t (cons (car xs) (cp-distinct (cdr xs))))))

(defthm cp-distinct-member
  (iff (member-equal x (cp-distinct xs))
       (member-equal x xs)))

(defthm cp-distinct-no-duplicates
  (no-duplicatesp-equal (cp-distinct xs)))

(defthm cp-distinct-bound
  (<= (len (cp-distinct xs)) (len xs))
  :rule-classes :linear)

(defun cp-covered (prior ops)
  (cp-distinct (append prior ops)))

(local
 (defthm cp-member-append
   (iff (member-equal x (append xs ys))
        (or (member-equal x xs) (member-equal x ys)))))

(defthm cp-covered-member
  (iff (member-equal x (cp-covered prior ops))
       (or (member-equal x prior) (member-equal x ops))))

(defthm cp-coverage-bound
  (<= (len (cp-covered prior ops))
      (+ (len (cp-distinct prior)) (len ops)))
  :hints (("Goal" :induct (cp-distinct prior)))
  :rule-classes nil)

; Each distinct element of a subset accounts for a separate list cell
; in the containing list. Remove that cell only at the last occurrence.
(local
 (defthm cp-member-remove-other
   (implies (not (equal x y))
            (iff (member-equal x (remove1-equal y ys))
                 (member-equal x ys)))))

(local
 (defthm cp-subset-remove-other
   (implies (and (subsetp-equal xs ys) (not (member-equal y xs)))
            (subsetp-equal xs (remove1-equal y ys)))
   :hints (("Goal" :induct (subsetp-equal xs ys)))))

(local
 (defthm cp-remove-one-length
   (implies (member-equal y ys)
            (equal (len (remove1-equal y ys)) (1- (len ys))))))

(local
 (defun cp-subset-induct (xs ys)
   (cond ((atom xs) ys)
         ((member-equal (car xs) (cdr xs))
          (cp-subset-induct (cdr xs) ys))
         (t (cp-subset-induct (cdr xs) (remove1-equal (car xs) ys))))))

(local
 (defthm cp-subset-length
   (implies (subsetp-equal xs ys)
            (<= (len (cp-distinct xs)) (len ys)))
   :hints (("Goal" :induct (cp-subset-induct xs ys)))
   :rule-classes nil))

(defthm cp-subset-bound
  (implies (subsetp-equal known (cp-covered prior ops))
           (<= (len (cp-distinct known))
               (+ (len (cp-distinct prior)) (len ops))))
  :hints (("Goal" :use (cp-coverage-bound
                        (:instance cp-subset-length
                                   (xs known) (ys (cp-covered prior ops))))
                  :in-theory (disable cp-covered)))
  :rule-classes nil)

(defthm cp-repeated-reference-example
  (let ((prior '(:a :a)) (ops '(:b :a :b)) (known '(:b :b :a)))
    (and (equal (len (cp-distinct prior)) 1)
         (equal (len ops) 3)
         (equal (cp-covered prior ops) '(:a :b))
         (subsetp-equal known (cp-covered prior ops))
         (equal (len (cp-distinct known)) 2)))
  :rule-classes nil)
