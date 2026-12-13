; W5.9. Export only a checked projection of a model witness. Select
; the shared CX interpretation for G3. Elsewhere intern publications
; locally, so the file carries only their order and alias structure.
(in-package "ACL2")
(include-book "store")
(include-book "transport")
(include-book "account")
(defun tx-capture (spec)
  (let ((g (cadr spec)) (mode (tx-profile (nth 2 spec))))
    (cond
     ((member-equal g '("G2one" "G2unknown" "G2forbidden" "G9reject")) (tx-control g))
     ((and (equal g "G2two") (eq mode :opq)) (tx-opq-dispatch))
     ((member-equal g '("G3cek" "G3term")) (tx-flow spec))
     ((equal g "G4transport") (tx-transport))
     ((member-equal g '("G4a" "G4b" "G4expired" "G9envelope" "G2two" "G5f"))
      (tx-exchange spec))
     ((equal g "G5expired") (tx-fido (list mode :expired) nil t))
     ((equal g "G5token") (tx-fido (list mode :token) t nil))
     ((equal g "G5other") (tx-other))
     ((member-equal g '("G5o" "G5p" "G5free" "G5unlock" "G7unlock" "G5block"
                        "G5last" "G5finish" "G5cancel")) (tx-account g))
     ((member-equal g '("G6a" "G6b")) (tx-snapshot (equal g "G6b")))
     ((member-equal g '("G7first" "G7update" "G7recover" "G7fail")) (tx-install spec))
     ((member-equal g '("G8a" "G8b")) (tx-dual spec)))))
(defun tx-file (key)
  (let* ((spec (assoc-equal key *tx-cases*)) (events (and spec (tx-capture spec))))
    (and events (tx-witness key)
         (tx-export key events (if (member-equal (cadr spec) '("G3cek" "G3term"))
                                   (tx-cx-table) (tx-frame events))))))
(defthm tx-file-total
  (string-listp (tx-file key))
  :hints (("Goal" :in-theory (disable tx-export tx-capture tx-witness tx-frame
                                      tx-cx-table assoc-equal)
           :use ((:instance tx-export-total
                            (events (tx-capture (assoc-equal key *tx-cases*)))
                            (table (if (member-equal (cadr (assoc-equal key *tx-cases*))
                                                     '("G3cek" "G3term"))
                                       (tx-cx-table)
                                     (tx-frame (tx-capture (assoc-equal key *tx-cases*))))))))))
