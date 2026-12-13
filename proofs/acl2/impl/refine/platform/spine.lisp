;; W7.4c, one platform-CSK lifecycle. Filter only by concrete effects.
;; Retain controls and lapses as :other so a clean lifecycle cannot
;; silently erase them. An unrelated invocation or early return can
;; stutter anywhere between the selected occurrences.
(in-package "ACL2")
(include-book "../lifecycle/u-cycle")
(include-book "../cut")

(defund uf-kind (client x)
  (let* ((row (cadr x)) (q (h-get :req row)) (op (h-get :op row)))
    (case (car x)
      (:emit (and (r-sign-row "fido2" client row) :send))
      (:rx (cond ((and (eq op :sign) (r-sign-row "fido2" client row)) :sign)
                 ((and (h-login q) (equal (h-get :client q) client)
                       (equal (h-get :mech q) "fido2"))
                  (cond ((ul-lapse row) :other)
                        ((eq op :start) :issue)
                        ((eq op :finish) :finish)
                        (t nil)))
                 (t nil)))
      (otherwise :other))))

(defun uf-spine (client xs)
  (if (atom xs) nil
    (let ((k (uf-kind client (car xs))) (tail (uf-spine client (cdr xs))))
      (if k (cons (cons k (cadar xs)) tail) tail))))

(defun uf-front (first final send)
  (list (cons :send send) (cons :finish final) (cons :issue first)))

(defun uf-clean (entries)
  (if (atom entries) t
    (and (not (eq (caar entries) :other)) (uf-clean (cdr entries)))))

;; Nil logical clock throughout the six-step slice. The three
;; distinct request nonces share the same short freshness window.
(defun uf-chunk (k row tr)
  (case k
    (:issue (r-fido-start row :c1 nil tr))
    (:finish (r-fido-finish row :c1 nil tr))
    (:send (list (r-request :send :c1 row nil)))
    (:sign (r-touch :c1 row nil))
    (otherwise nil)))

(defun uf-sequence (entries)
  (if (atom entries) nil
    (let ((tr (uf-sequence (cdr entries))))
      (append (uf-chunk (caar entries) (cdar entries) tr) tr))))

(defun uf-check (entries)
  (if (atom entries) t
    (let ((tr (uf-sequence (cdr entries))))
      (and (r-local-checks "fido2" (uf-chunk (caar entries) (cdar entries) tr) tr)
           (uf-check (cdr entries))))))

(local
 (defthm uf-finish-list
   (true-listp (r-fido-finish row c clock tr))
   :hints (("Goal" :in-theory (e/d (r-fido-finish r-task-view)
                                     (h-pending fi-slot r-n fi-assertion fi-ka fi-token fi-outer))))))

(defthm uf-block
  (implies (not (eq (uf-kind client x) :other))
           (equal (r-block "fido2" client :c1 nil x tr)
                  (uf-chunk (uf-kind client x) (cadr x) tr)))
  :hints (("Goal" :in-theory
           (e/d (uf-kind r-block r-login r-expiry-view ul-lapse)
                (h-login r-sign-row h-pending r-fido-start r-fido-finish r-touch fi-slot)))))

(local (defthm uf-silent
         (and (not (uf-chunk nil row tr))
              (r-local-checks "fido2" nil tr))))

(defthm uf-filter
  (implies (uf-clean (uf-spine client xs))
           (and (equal (r-alpha "fido2" client :c1 nil xs)
                       (uf-sequence (uf-spine client xs)))
                (equal (r-coupled "fido2" client :c1 nil xs)
                       (uf-check (uf-spine client xs)))))
  :hints (("Goal" :induct (uf-spine client xs)
           :in-theory (disable r-block uf-kind uf-chunk r-local-checks)))
  :rule-classes nil)

(defthm uf-selected
  (implies (and (member-equal x xs) (uf-kind client x))
           (member-equal (cons (uf-kind client x) (cadr x)) (uf-spine client xs)))
  :hints (("Goal" :induct (uf-spine client xs) :in-theory (disable uf-kind)))
  :rule-classes nil)

(defthm uf-sign-kind
  (equal (eq (uf-kind client (list :rx row)) :sign)
         (r-accepted "fido2" client :c1 row))
  :hints (("Goal" :in-theory (enable uf-kind r-accepted sp-client sp-honest))))
