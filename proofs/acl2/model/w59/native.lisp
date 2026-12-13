; Native SP observer adapter. A configuration installation anchors
; the public initial knowledge and the indexed frame snapshot. The
; individual emission and decision adapters live in the case books.
(in-package "ACL2")
(include-book "schema")
(defun tx-publications (xs)
  (if (atom xs) nil
    (cons (tx-event "Observation" "verifier" "c0" '("network" 1 nil)
                    nil "ok" nil 0 (list (car xs)))
          (tx-publications (cdr xs)))))
(defun tx-snapshot-events (tr)
  (cons (tx-event "ConfigBound" "verifier" "c0" '("observer" 1 1 1 1 1)
                  nil "ok" nil 0 nil)
        (tx-publications (reverse (sp-frame tr)))))
(defun tx-sp-export (tr table)
  (tx-export "native/sp" (tx-snapshot-events tr) table))
(defthm tx-publications-exact
  (implies (true-listp xs)
           (equal (tx-frame (tx-publications xs)) xs)))
(in-theory (disable sp-frame tx-header tx-body tx-line tx-publications))
(defthm tx-native-frame
  (equal (tx-frame (tx-snapshot-events tr)) (reverse (sp-frame tr))))
(defthm tx-native-total
  (string-listp (tx-sp-export tr table))
  :hints (("Goal" :use (:instance tx-export-total
                         (key "native/sp") (events (tx-snapshot-events tr)))
           :in-theory (disable tx-export tx-snapshot-events))))
(defthm tx-native-no-extra
  (implies (equal (sp-frame tr) (sp-frame other))
           (equal (tx-public (cdr (tx-sp-export tr table)))
                  (tx-public (cdr (tx-sp-export other table)))))
  :hints (("Goal" :in-theory (disable tx-snapshot-events tx-export))))
(defthm tx-native-exact
  (implies (subsetp-equal (reverse (sp-frame tr)) table)
           (equal (reverse (tx-symbols (tx-public (cdr (tx-sp-export tr table))) table))
                  (sp-frame tr)))
  :hints (("Goal" :use (:instance tx-export-faithful
                         (key "native/sp") (events (tx-snapshot-events tr)))
           :in-theory (disable tx-snapshot-events tx-export tx-symbols tx-public))))
(defthm tx-self-covers
  (subsetp-equal xs xs)
  :hints (("Goal" :induct (len xs))))
(defthm tx-native-canonical
  (let ((table (reverse (sp-frame tr))))
    (equal (reverse (tx-symbols (tx-public (cdr (tx-sp-export tr table))) table))
           (sp-frame tr)))
  :hints (("Goal" :use (:instance tx-native-exact (table (reverse (sp-frame tr))))
           :in-theory (disable tx-sp-export)))
  :rule-classes nil)
