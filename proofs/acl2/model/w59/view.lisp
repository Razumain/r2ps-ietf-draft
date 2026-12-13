; W5.9. Only observer handles survive erasure. Terms never enter the
; serializer. A symbol table gives the denotation of an abstract atom
; to the model, not to the recipient of the observation stream.
(in-package "ACL2")
(include-book "std/strings/decimal" :dir :system)
(include-book "../../spike/observations")
(defun tx-handle (term table)
  (if (atom table) 0
    (if (equal term (car table)) 1
      (let ((i (tx-handle term (cdr table)))) (if (zp i) 0 (1+ i))))))
(defthm tx-handle-nat (natp (tx-handle term table)) :rule-classes :type-prescription)
(defthm tx-denotes
  (implies (member-equal x table)
           (and (posp (tx-handle x table))
                (equal (nth (1- (tx-handle x table)) table) x)))
  :hints (("Goal" :induct (tx-handle x table))))
(defun tx-line (i body)
  (coerce (append (coerce "{\"view\":" 'list)
                  (str::nat-to-dec-chars (nfix i))
                  (cons #\, (coerce (if (stringp body) body "") 'list))) 'string))
(defun tx-digits (chars)
  (if (or (atom chars) (equal (car chars) #\,)) nil
    (cons (car chars) (tx-digits (cdr chars)))))
(defun tx-peek (line)
  (str::dec-digit-chars-value (tx-digits (nthcdr 8 (coerce line 'list)))))
(defthm tx-cut
  (implies (and (true-listp xs) (not (member-equal #\, xs)))
           (equal (tx-digits (append xs (cons #\, ys))) xs)))
(defthm tx-dec-no-comma
  (implies (str::dec-digit-char-list*p xs)
           (not (member-equal #\, xs)))
  :hints (("Goal" :induct (len xs) :in-theory (enable str::dec-digit-char-list*p))))
(defthm tx-peek-line
  (equal (tx-peek (tx-line i body)) (nfix i))
  :hints (("Goal" :use ((:instance tx-dec-no-comma
                                    (xs (str::nat-to-dec-chars (nfix i)))))
           :in-theory (disable tx-dec-no-comma str::nat-to-dec-chars
                               str::dec-digit-chars-value nfix))))
(defun tx-public (lines)
  (if (atom lines) nil
    (let ((i (tx-peek (car lines))))
      (if (zp i) (tx-public (cdr lines)) (cons i (tx-public (cdr lines)))))))
(defun tx-symbols (handles table)
  (if (atom handles) nil
    (cons (nth (1- (car handles)) table) (tx-symbols (cdr handles) table))))
; A row pairs a pre-rendered internal record with zero or one publication.
; Absence is NIL. A present publication is a singleton, even for NIL.
(defun tx-lines (rows table)
  (if (atom rows) nil
    (cons (tx-line (if (cdar rows) (tx-handle (cadar rows) table) 0) (caar rows))
          (tx-lines (cdr rows) table))))
(defun tx-observations (rows)
  (if (atom rows) nil
    (if (cdar rows) (cons (cadar rows) (tx-observations (cdr rows)))
      (tx-observations (cdr rows)))))
(defun tx-ids (frame table)
  (if (atom frame) nil
    (let ((i (tx-handle (car frame) table)))
      (if (zp i) (tx-ids (cdr frame) table)
        (cons i (tx-ids (cdr frame) table))))))
(in-theory (disable tx-peek tx-line tx-handle))
(defthm tx-lines-total
  (and (string-listp (tx-lines rows table))
       (equal (len (tx-lines rows table)) (len rows)))
  :hints (("Goal" :induct (tx-lines rows table))))
(defthm tx-only-view
  (equal (tx-public (tx-lines rows table)) (tx-ids (tx-observations rows) table))
  :hints (("Goal" :induct (tx-lines rows table))))
(defthm tx-decode
  (implies (and (subsetp-equal frame table) (true-listp frame))
           (equal (tx-symbols (tx-ids frame table) table) frame))
  :hints (("Goal" :induct (len frame))))
(defthm tx-erasure
  (implies (equal (tx-observations a) (tx-observations b))
           (equal (tx-public (tx-lines a table)) (tx-public (tx-lines b table)))))
(defun tx-bind (frame bodies)
  (if (atom frame) nil
    (cons (list (car bodies) (car frame)) (tx-bind (cdr frame) (cdr bodies)))))
(defthm tx-bind-view
  (implies (true-listp frame) (equal (tx-observations (tx-bind frame bodies)) frame)))
(defthm tx-sp-observer
  (implies (subsetp-equal (sp-frame tr) table)
           (equal (tx-symbols (tx-public (tx-lines (tx-bind (sp-frame tr) bodies) table))
                              table)
                  (sp-frame tr)))
  :hints (("Goal" :in-theory (disable sp-frame))))
