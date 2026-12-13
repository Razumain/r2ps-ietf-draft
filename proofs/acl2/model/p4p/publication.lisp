; Chronological input. Interleave handler inputs, joint policy commands,
; actual device operations and SP / RA events. No raw effect input.
; Grouped projection is newest first. The same schedule advances the
; two states independently. Correlation between lanes is not automatic.
(in-package "ACL2")
(include-book "producer")
(include-book "projection-onefa")
(include-book "application")

(defun pp-effects (terms)
  (if (atom terms) nil (cons (cons :effect (car terms)) (pp-effects (cdr terms)))))
(defun pp-status (e)
  (let ((op (car e)))
    (cons (sp-pub (list op (and (member-eq op '(:tick :timeout :lost :transport)) (cadr e))))
          (and (eq op :ssk-exposure) (list (cadr e))))))
(defun pp-terms (c st db d a dedicated)
  (let ((e (cdr c)))
    (case (car c)
      (:handler (ps-output st (car e) (cadr e) (caddr e) (cadddr e)))
      (:policy (list (pv-policy (car e) (cadr e) (caddr e) db)))
      (:role (let ((out (if dedicated (sc6b-observe d a e) (sc6-observe d a e))))
               (cons (sp-pub (list :role-outputs (len out))) out)))
      (:response (pp-status e))
      (otherwise nil))))
(defun pp-row (c st db d a dedicated)
  (let ((labels (pp-effects (pp-terms c st db d a dedicated))))
    (if (member-eq (car c) '(:response :service)) (cons c labels) labels)))
(defun pp-st (c st)
  (if (eq (car c) :handler)
      (car (h-handle-as st (cadr c) (caddr c) (cadddr c) (nth 4 c))) st))
(defun pp-db (c db)
  (if (eq (car c) :policy) (j-next (cadr c) (caddr c) (cadddr c) db) db))
(defun pp-project (xs st db d a dedicated)
  (if (atom xs) nil
    (append (pp-project (cdr xs) (pp-st (car xs) st) (pp-db (car xs) db) d a dedicated)
            (pp-row (car xs) st db d a dedicated))))
; RA permits arbitrary terms as exposure identifiers. Use its actual
; signing references. A server takeover needs a separate state disclosure.
(defun pp-allowed (c)
  (and (member-eq (car c) '(:policy :handler :role :service :response))
       (implies (eq (car c) :response)
                (and (not (eq (cadr c) :server-control))
                     (implies (eq (cadr c) :ssk-exposure)
                              (and (true-listp (caddr c)) (equal (len (caddr c)) 3)
                                   (eq (car (caddr c)) :ssk)))))))
(defun pp-inputs (xs)
  (if (atom xs) (null xs) (and (pp-allowed (car xs)) (pp-inputs (cdr xs)))))
(local (in-theory (disable ps-output pv-policy cp-view sc6b-output sc6-observe
                           pp-st pp-db g3-output g3-outputs p4g-checked sp-pub)))
(defthm pp-g6
  (and (g3-outputs (sc6b-observe d a e)) (g3-outputs (sc6-observe d a e)))
  :hints (("Goal" :in-theory (enable sc6b-observe sc6-observe sc6b-output cp-raw
                                    g3-outputs g3-output dy-old ds-op sp-pub))))
(local
 (defthm pp-releases
   (implies (pp-allowed (cons :response e)) (g3-outputs (pp-status e)))
   :hints (("Goal" :in-theory (enable g3-outputs g3-output dy-old ds-op sp-pub)))))
(defthm pp-producer
  (implies (pp-allowed c) (g3-outputs (pp-terms c st db d a dedicated)))
  :hints (("Goal" :use ((:instance pp-releases (e (cdr c))))
           :in-theory (e/d (g3-outputs pv-policy) (pp-status sc6b-observe)))))
(defthm pp-cat
  (equal (p4g-lane kind (append xs ys))
         (append (p4g-lane kind xs) (p4g-lane kind ys)))
  :hints (("Goal" :induct (len xs) :in-theory (enable p4g-lane))))
(defthm pp-effect
  (equal (p4g-lane :effect (pp-effects terms)) (true-list-fix terms))
  :hints (("Goal" :induct (len terms) :in-theory (enable p4g-lane true-list-fix))))
(defthm pp-output-list
  (equal (g3-outputs (true-list-fix terms)) (g3-outputs terms))
  :hints (("Goal" :induct (len terms) :in-theory (enable g3-outputs true-list-fix))))
(local (in-theory (disable pp-terms pp-effects pp-allowed)))
(defthm pp-closed
  (implies (pp-inputs xs)
           (g3-outputs (p4g-lane :effect (pp-project xs st db d a dedicated))))
  :hints (("Goal" :induct (pp-project xs st db d a dedicated)
           :in-theory (enable p4g-lane))))

; A separate list of effects from the chronological producer scan.
; At ties retain each producer's own order. Keep duplicates.
(defun pp-log (xs st db d a dedicated)
  (if (atom xs) nil
    (append (pp-log (cdr xs) (pp-st (car xs) st) (pp-db (car xs) db) d a dedicated)
            (true-list-fix (pp-terms (car xs) st db d a dedicated)))))
(defthm pp-order
  (equal (p4g-lane :effect (pp-project xs st db d a dedicated))
         (pp-log xs st db d a dedicated))
  :hints (("Goal" :induct (pp-project xs st db d a dedicated)
           :in-theory (enable p4g-lane)))
  :rule-classes nil)
(defthm pp-sources
  (iff (member-equal x (pp-log xs st db d a dedicated))
       (member-equal x (p4g-lane :effect (pp-project xs st db d a dedicated))))
  :hints (("Goal" :use pp-order :in-theory (disable pp-log pp-project)))
  :rule-classes nil)
(defthm pp-observed
  (let ((ys (pp-project xs st db d a dedicated)))
    (implies (member-equal x (pp-log xs st db d a dedicated))
             (member-equal x (p4g-view d prior ys))))
  :hints (("Goal" :use (pp-sources (:instance p4g-exact (s d)
                                         (xs (pp-project xs st db d a dedicated))))
           :in-theory (e/d (p4g-frame g3-frame g3-observer g3-extra)
                           (pp-project pp-log p4g-view p4g-lane cp-frame mi-public))))
  :rule-classes nil)
