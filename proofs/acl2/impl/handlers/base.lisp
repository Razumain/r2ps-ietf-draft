;; Guarded finite maps for one logical WSCA context. Replace a value,
;; including its old key material, without leaving shadow rows.
(in-package "ACL2")

(defund h-map (x)
  (declare (xargs :guard t))
  (if (alistp x) x nil))

(defthm h-map-type (alistp (h-map x))
  :hints (("Goal" :in-theory (enable h-map))))

(defund h-get (k x)
  (declare (xargs :guard t))
  (let ((pair (assoc-equal k (h-map x)))) (and (consp pair) (cdr pair))))

(defun h-drop (k x)
  (declare (xargs :guard t))
  (if (atom x) nil
    (if (and (consp (car x)) (not (equal k (caar x))))
        (cons (car x) (h-drop k (cdr x)))
      (h-drop k (cdr x)))))

(defthm h-drop-type (alistp (h-drop k x)))

(defund h-put (k v x)
  (declare (xargs :guard t))
  (cons (cons k v) (h-drop k (h-map x))))

(defthm h-put-type (alistp (h-put k v x))
  :hints (("Goal" :in-theory (enable h-put))))

(local
 (defthm h-drop-assoc
   (implies (alistp x)
            (equal (assoc-equal name (h-drop k x))
                   (if (equal k name) nil (assoc-equal name x))))
   :hints (("Goal" :induct (h-drop k x)))))

(defthm h-get-put
  (equal (h-get name (h-put k val x))
         (if (equal name k) val (h-get name x)))
  :hints (("Goal" :in-theory (enable h-put h-map h-get))))

(defthm h-get-drop
  (implies (alistp x)
           (equal (h-get name (h-drop k x))
                  (if (equal name k) nil (h-get name x))))
  :hints (("Goal" :in-theory (enable h-map h-get))))

(in-theory (disable h-drop))

(defund h-row (field index st)
  (declare (xargs :guard t))
  (h-get index (h-get field st)))

(defund h-store (field index value st)
  (declare (xargs :guard t))
  (h-put field (h-put index value (h-get field st)) st))

(defthm h-store-type (alistp (h-store field index value st))
  :hints (("Goal" :in-theory (enable h-store))))

(defthm h-field-store
  (equal (h-get name (h-store field index value st))
         (if (equal field name) (h-put index value (h-get field st))
           (h-get name st)))
  :hints (("Goal" :in-theory (enable h-store))))

(defthm h-row-store
  (equal (h-row f i (h-store field index value st))
         (if (and (equal field f) (equal i index)) value (h-row f i st)))
  :hints (("Goal" :in-theory (enable h-row))))

(defun h-hex (x)
  (declare (xargs :guard (and (natp x) (< x 16))))
  (code-char (if (< x 10) (+ x 48) (+ x 87))))

(defun h-escape (cs)
  (declare (xargs :guard (character-listp cs)))
  (if (atom cs) nil
    (let ((n (char-code (car cs))) (rest (h-escape (cdr cs))))
      (cond ((or (equal n 34) (equal n 92)) (list* #\\ (car cs) rest))
            ((< n 32) (list* #\\ #\u #\0 #\0
                             (if (< n 16) #\0 #\1)
                             (h-hex (if (< n 16) n (- n 16))) rest))
            (t (cons (car cs) rest))))))

(defthm h-escape-type
  (implies (character-listp cs) (character-listp (h-escape cs)))
  :hints (("Goal" :in-theory (disable h-hex))))

(defund h-quote (text)
  (declare (xargs :guard t))
  (if (stringp text)
      (concatenate 'string "\"" (coerce (h-escape (coerce text 'list)) 'string) "\"")
    "null"))

(defthm h-quote-string (stringp (h-quote text))
  :hints (("Goal" :in-theory (enable h-quote))) :rule-classes :type-prescription)
