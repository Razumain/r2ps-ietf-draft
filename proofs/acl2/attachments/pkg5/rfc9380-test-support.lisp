; Fixture text is ASCII, as specified by RFC 9380 appendices J and K.
(in-package "ACL2")
(defun r2ps-kat-char-codes (chars)
  (declare (xargs :guard (character-listp chars)))
  (if (endp chars) nil (cons (char-code (car chars)) (r2ps-kat-char-codes (cdr chars)))))
(defun r2ps-kat-ascii (string)
  (declare (xargs :guard (stringp string)))
  (r2ps-kat-char-codes (coerce string 'list)))
