;; Semantic comparison only. Never feed these normal forms to JOSE.
;; Keep arrays ordered, represent objects as finite sets of name/value
;; pairs, compare exact decimals as rationals and strings as strict UTF-8.
(in-package "ACL2")
(include-book "domain")
(include-book "std/osets/membership" :dir :system)

(defun r2ps-json-form (kind x)
  (declare (xargs :guard t :measure (acl2-count x)
                  :verify-guards nil))
  (case kind
    (:items (if (consp x)
                (cons (r2ps-json-form :value (car x))
                      (r2ps-json-form :items (cdr x)))
              nil))
    (:members (if (and (consp x) (consp (car x)))
                  (set::insert (cons (caar x) (r2ps-json-form :value (cdar x)))
                               (r2ps-json-form :members (cdr x)))
                nil))
    (otherwise
     (cond ((or (atom x) (atom (cdr x))) x)
           ((eq (car x) :object) (list :object (r2ps-json-form :members (cadr x))))
           (t (list :array (r2ps-json-form :items (cadr x))))))))

(local (in-theory (enable set::insert-produces-set set::insert-insert set::in-insert)))

(defthm r2ps-json-member-form-set
  (set::setp (r2ps-json-form :members x))
  :hints (("Goal" :expand (r2ps-json-form :members x))))

(verify-guards r2ps-json-form)

;; Invalid arguments are rejected, even two identical malformed trees.
(defund r2ps-json-equal (x y)
  (declare (xargs :guard t))
  (and (r2ps-json-valuep x) (r2ps-json-valuep y)
       (equal (r2ps-json-form :value x) (r2ps-json-form :value y))))

(defthm r2ps-json-equal-self
  (iff (r2ps-json-equal x x) (r2ps-json-valuep x))
  :hints (("Goal" :in-theory (enable r2ps-json-equal))))

(defthm r2ps-json-equal-symmetric
  (equal (r2ps-json-equal x y) (r2ps-json-equal y x))
  :hints (("Goal" :in-theory (enable r2ps-json-equal)))
  :rule-classes nil)

(defthm r2ps-json-equal-transitive
  (implies (and (r2ps-json-equal x y) (r2ps-json-equal y z))
           (r2ps-json-equal x z))
  :hints (("Goal" :in-theory (enable r2ps-json-equal)))
  :rule-classes nil)

(defthm r2ps-json-scalar-comparison
  (implies (and (atom x) (atom y)
                (r2ps-json-valuep x) (r2ps-json-valuep y))
           (equal (r2ps-json-equal x y) (equal x y)))
  :hints (("Goal" :in-theory (enable r2ps-json-equal)
           :expand ((r2ps-json-form :value x) (r2ps-json-form :value y)))))

(defthm r2ps-json-array-cons-comparison
  (implies (and (r2ps-json-valuep (list :array (cons x xs)))
                (r2ps-json-valuep (list :array (cons y ys))))
           (equal (r2ps-json-equal (list :array (cons x xs))
                                   (list :array (cons y ys)))
                  (and (r2ps-json-equal x y)
                       (r2ps-json-equal (list :array xs) (list :array ys)))))
  :hints (("Goal" :in-theory (enable r2ps-json-equal r2ps-json-valuep))))

(defthm r2ps-json-member-form-cons
  (implies (consp kv)
           (equal (r2ps-json-form :members (cons kv xs))
                  (set::insert (cons (car kv) (r2ps-json-form :value (cdr kv)))
                               (r2ps-json-form :members xs))))
  :hints (("Goal" :expand (r2ps-json-form :members (cons kv xs)))))

(defthm r2ps-json-object-swap
  (implies (and (consp a) (consp b))
           (equal (r2ps-json-form :members (list* a b rest))
                  (r2ps-json-form :members (list* b a rest))))
  :rule-classes nil)

;; Every decoded entry contributes its exact name and normalized value.
(defthm r2ps-json-object-member
  (implies (and (alistp xs) (member-equal kv xs))
           (set::in (cons (car kv) (r2ps-json-form :value (cdr kv)))
                    (r2ps-json-form :members xs)))
  :hints (("Goal" :induct (len xs) :expand (r2ps-json-form :members xs))))

(defthm r2ps-json-members-subset
  (implies (and (alistp xs) (alistp ys) (subsetp-equal xs ys))
           (set::subset (r2ps-json-form :members xs)
                        (r2ps-json-form :members ys)))
  :hints (("Goal" :induct (len xs) :expand (r2ps-json-form :members xs))))

(defthm r2ps-json-object-order-independent
  (implies (and (r2ps-json-valuep (list :object xs))
                (r2ps-json-valuep (list :object ys))
                (subsetp-equal xs ys) (subsetp-equal ys xs))
           (r2ps-json-equal (list :object xs) (list :object ys)))
  :hints (("Goal" :in-theory (enable r2ps-json-equal r2ps-json-valuep)))
  :rule-classes nil)
