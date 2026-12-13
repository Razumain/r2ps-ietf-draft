;; Kestrel's parsed JSON representation keeps every member. Check names
;; after JSON unescaping, before any lookup, including inside arrays.
(in-package "ACL2")
(include-book "utf8")
(include-book "decimal")
(include-book "kestrel/json-parser/parse-json" :dir :system)

(defun r2ps-json-tree-p (kind x)
  (declare (xargs :guard t :measure (acl2-count x)))
  (case kind
    (:items (if (consp x)
                (and (r2ps-json-tree-p :value (car x))
                     (r2ps-json-tree-p :items (cdr x)))
              (null x)))
    (:members (if (consp x)
                  (and (consp (car x))
                       (r2ps-utf8-stringp (caar x))
                       (r2ps-json-tree-p :value (cdar x))
                       (r2ps-json-tree-p :members (cdr x)))
                (null x)))
    (otherwise
     (cond ((atom x)
            (or (if (member-eq x '(:null :true :false)) t nil)
                (r2ps-json-numberp x)
                (r2ps-utf8-stringp x)))
           ((and (consp (cdr x)) (null (cddr x)))
            (case (car x)
              (:object (and (alistp (cadr x))
                            (no-duplicatesp-equal (strip-cars (cadr x)))
                            (r2ps-json-tree-p :members (cadr x))))
              (:array (r2ps-json-tree-p :items (cadr x)))
              (otherwise nil)))
           (t nil)))))

(defund r2ps-json-valuep (x)
  (declare (xargs :guard t))
  (r2ps-json-tree-p :value x))

(defthm r2ps-json-object-unique-names
  (implies (and (r2ps-json-valuep x) (equal (car x) :object))
           (no-duplicatesp-equal (strip-cars (cadr x))))
  :hints (("Goal" :in-theory (enable r2ps-json-valuep)
           :expand (r2ps-json-tree-p :value x))))

(defthm r2ps-json-duplicate-rejected
  (implies (member-equal key (strip-cars rest))
           (not (r2ps-json-valuep (list :object (cons (cons key val) rest)))))
  :hints (("Goal" :in-theory (enable r2ps-json-valuep))))

(defthm r2ps-json-array-element
  (implies (and (r2ps-json-tree-p :items xs) (member-equal v xs))
           (r2ps-json-valuep v))
  :hints (("Goal" :induct (len xs) :in-theory (enable r2ps-json-valuep))))

(defthm r2ps-json-object-entry
  (implies (and (r2ps-json-tree-p :members xs) (member-equal kv xs))
           (and (r2ps-utf8-stringp (car kv)) (r2ps-json-valuep (cdr kv))))
  :hints (("Goal" :induct (len xs) :in-theory (enable r2ps-json-valuep))))

;; Select any nested node. A path is a list of zero-based child indices
;; in received order. The missing result NIL differs from JSON :null.
(defun r2ps-json-at (path x)
  (declare (xargs :guard t))
  (cond ((atom path) x)
        ((and (natp (car path)) (consp x) (consp (cdr x))
              (true-listp (cadr x)))
         (let ((child (nth (car path) (cadr x))))
           (r2ps-json-at (cdr path)
                         (if (and (eq (car x) :object) (consp child))
                             (cdr child) child))))
        (t nil)))

(defthm r2ps-json-nth-valid
  (implies (nth i xs) (member-equal (nth i xs) xs))
  :hints (("Goal" :induct (nth i xs))))

(defthm r2ps-json-child-valid
  (implies (and (r2ps-json-valuep x) (consp x) (nth i (cadr x)))
           (r2ps-json-valuep
            (if (and (eq (car x) :object) (consp (nth i (cadr x))))
                (cdr (nth i (cadr x))) (nth i (cadr x)))))
  :hints (("Goal"
           :use ((:instance r2ps-json-array-element (xs (cadr x)) (v (nth i (cadr x))))
                 (:instance r2ps-json-object-entry (xs (cadr x)) (kv (nth i (cadr x))))
                 (:instance r2ps-json-nth-valid (xs (cadr x))))
           :expand (r2ps-json-tree-p :value x)
           :in-theory (enable r2ps-json-valuep))))

(defthm r2ps-json-at-missing
  (equal (r2ps-json-at path nil) nil))

(defthm r2ps-json-at-valid
  (implies (and (r2ps-json-valuep x) (r2ps-json-at path x))
           (r2ps-json-valuep (r2ps-json-at path x)))
  :hints (("Goal" :induct (r2ps-json-at path x))
          ("Subgoal *1/2" :use (:instance r2ps-json-child-valid (i (car path))))))
