; A single term dictionary per pair, shared across worlds. High part
; is the full observation handle. Low part indexes the metadata map.
(in-package "ACL2")
(include-book "legal")
(include-book "observer")
(include-book "outcomes")

(defun c3bx-raw (rows)
  (reverse (p4g-view nil nil (c3-tape rows))))
(defun c3bx-encode (xs table)
  (if (atom xs) nil
    (let ((x (car xs)))
      (cons (+ (* 256 (position-equal x table))
               (position-equal (c3bo-label x) table))
            (c3bx-encode (cdr xs) table)))))
(defun c3bx-lossless (xs ids table)
  (if (atom xs) (null ids)
    (and (consp ids)
         (equal (nth (floor (car ids) 256) table) (car xs))
         (equal (nth (mod (car ids) 256) table) (c3bo-label (car xs)))
         (c3bx-lossless (cdr xs) (cdr ids) table))))
(defun c3bx-rows (s rightp)
  (wb-case (assoc-equal (if rightp (cadar s) (caar s)) *wb-cases*)))
(defun c3bx-table (s)
  (let ((xs (append (c3bx-raw (c3bx-rows s nil)) (c3bx-raw (c3bx-rows s t)))))
    (remove-duplicates-equal (append xs (c3bo-project xs)))))
(defun c3bx-code (s rightp)
  (let* ((rows (c3bx-rows s rightp)) (raw (c3bx-raw rows)))
    (list (c3p-lean-one s rightp) (c3bt-numbers s rows)
          (c3bx-encode raw (c3bx-table s))
          (list (len (p4g-view nil nil nil)) (len (c3-setup))))))
(defun c3bx-world (s rightp)
  (let ((code (c3bx-code s rightp)) (table (c3bx-table s)))
    (and (nat-listp (c3p-join code))
         (< (len table) 256) (no-duplicatesp-equal table)
         (c3bx-lossless (c3bx-raw (c3bx-rows s rightp)) (caddr code) table))))
(defun c3bx-all (ss)
  (if (atom ss) t
    (and (c3bx-world (car ss) nil) (c3bx-world (car ss) t)
         (c3bx-all (cdr ss)))))
(defthm c3bx-roundtrip
  (c3bx-all *c3p-schedules*) :rule-classes nil)

; Canonical per-pair input to Lean. Private dictionary and both raw
; histories are also exported separately for independent comparison.
(defun c3bx-line (ns)
  (if (atom ns) ""
    (str::cat (tx-scalar (car ns)) (if (consp (cdr ns)) "," "")
              (c3bx-line (cdr ns)))))
(defun c3bx-lines (data)
  (if (atom data) nil
    (cons (c3bx-line (car data)) (c3bx-lines (cdr data)))))
(defun c3bx-file (s)
  (list* (caar s) (cadar s)
         (c3bx-lines (append (c3bx-code s nil) (c3bx-code s t)))))
