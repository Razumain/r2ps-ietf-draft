; GOALS 706-714, 733. Newest first. The proof schedule pairs a
; source name with its actual local object. These pairs do not extend
; any event or wire format. The order of ties within a commit is fixed.
(in-package "ACL2")
(include-book "../sym-c/g3-roles")
(include-book "../sym-c/g3-cleanup")

(defun p4g-lane (kind xs)
  (if (atom xs) nil
    (if (eq kind (caar xs))
        (cons (cdar xs) (p4g-lane kind (cdr xs)))
      (p4g-lane kind (cdr xs)))))

; This recognizer restricts the schedule alphabet, never the contents
; of a publication. The projection below has no validity guard.
(defun p4g-schedule (xs)
  (if (atom xs) (null xs)
    (and (member-eq (caar xs) '(:service :response :device :effect))
         (p4g-schedule (cdr xs)))))

; At each cut, sp-view reanalyzes earlier traffic with the disclosure
; status AT THAT CUT. Mi-fi-view includes signatures and public tokens.
(defun p4g-row (s item tr)
  (let ((e (cdr item)))
    (case (car item)
      (:service (append (sp-view e tr) (mi-fi-view (list e))))
      (:response (if (eq (car e) :reply) (list (cadddr e)) nil))
      (:device (cp-view s e))
      (:effect (list e))
      (otherwise nil))))
(defun p4g-raw (s prior xs tr)
  (if (atom xs) (append (cp-initial s prior) (sp-views nil tr))
    (append (p4g-row s (car xs) tr) (p4g-raw s prior (cdr xs) tr))))
(defun p4g-view (s prior xs)
  (p4g-raw s prior xs (p4g-lane :service xs)))
(defun p4g-frame (s prior xs)
  (let ((tr (p4g-lane :service xs)))
    (g3-observer (p4g-lane :effect xs) s prior (p4g-lane :device xs)
                 (mi-public tr (p4g-lane :response xs)) tr)))

; Counts are by occurrence. Non-producing and duplicate observations
; retain their source positions, independently of term membership.
(defun p4g-skip (kind n xs)
  (if (or (zp n) (atom xs)) 0
    (+ (if (eq kind (caar xs)) 1 0)
       (p4g-skip kind (1- n) (cdr xs)))))
(defthm p4g-cut
  (equal (p4g-lane kind (nthcdr n xs))
         (nthcdr (p4g-skip kind n xs) (p4g-lane kind xs)))
  :hints (("Goal" :induct (p4g-skip kind n xs))))
(defthm p4g-position
  (implies (and (consp (nthcdr n xs)) (equal (caar (nthcdr n xs)) kind))
           (let ((tail (nthcdr (p4g-skip kind n xs) (p4g-lane kind xs))))
             (and (consp tail) (equal (car tail) (cdar (nthcdr n xs)))
                  (equal (cdr tail) (p4g-lane kind (cdr (nthcdr n xs)))))))
  :hints (("Goal" :use p4g-cut :expand (p4g-lane (caar (nthcdr n xs)) (nthcdr n xs))
           :in-theory (disable p4g-cut p4g-lane p4g-skip nthcdr)))
  :rule-classes nil)

(local (in-theory (disable sp-view sp-lost fi-authenticated dy-fi-token
                           dy-fi-signed cp-view cp-initial dy-proof ds-proof
                           sp-key sp-data derivable-p dy-derives ds-derives)))
(local
 (defthm p4g-mi
   (implies (syntaxp (not (equal tr ''nil)))
   (iff (member-equal x (mi-public tr replies))
        (or (member-equal x (mi-public nil replies))
            (member-equal x (mi-fi-view tr)))))
   :hints (("Goal" :induct (len replies) :in-theory (enable mi-public mi-fi-view)))))
(local
 (defthm p4g-raw-exact
   (iff (member-equal x (p4g-raw s prior xs tr))
        (or (member-equal x (p4g-lane :effect xs))
            (member-equal x (cp-frame s prior (p4g-lane :device xs)))
            (member-equal x (mi-public nil (p4g-lane :response xs)))
            (member-equal x (mi-fi-view (p4g-lane :service xs)))
            (member-equal x (sp-views (p4g-lane :service xs) tr))))
   :hints (("Goal" :induct (len xs)
            :in-theory (e/d (cp-frame sp-views mi-public mi-fi-view)
                            (p4g-mi))))))
(defthm p4g-exact
  (iff (member-equal x (p4g-view s prior xs))
       (member-equal x (p4g-frame s prior xs)))
  :hints (("Goal" :in-theory (e/d (sp-frame)
                                   (g3-observer mi-public mi-fi-view sp-views
                                    p4g-raw cp-frame p4g-lane))))
  :rule-classes nil)

; Publication order affects which prefix a term occurs in. Within each
; cut, arbitrary full DY proof trees (including DH) transfer unchanged.
(local (in-theory (disable p4g-view p4g-frame p4g-lane p4g-raw)))
(defthm p4g-reindex
  (equal (dy-proof x pf (p4g-view s prior xs))
         (dy-proof x pf (p4g-frame s prior xs)))
  :hints (("Goal" :induct (dy-proof x pf (p4g-view s prior xs))
           :in-theory (enable dy-proof))
          (and stable-under-simplificationp '(:use p4g-exact))))
(defthm p4g-deduction
  (let ((v (p4g-view s prior xs)) (f (p4g-frame s prior xs)))
    (and (iff (dy-derives x v) (derivable-p x v))
         (iff (derivable-p x v) (derivable-p x f))))
  :hints (("Goal"
           :use ((:instance dy-iff (frame (p4g-view s prior xs)))
                 (:instance dy-iff (frame (p4g-frame s prior xs)))
                 (:instance dy-derives (frame (p4g-view s prior xs)))
                 (:instance dy-derives (frame (p4g-frame s prior xs)))
                 (:instance dy-derives-suff (frame (p4g-view s prior xs))
                            (pf (dy-derives-witness x (p4g-frame s prior xs))))
                 (:instance dy-derives-suff (frame (p4g-frame s prior xs))
                            (pf (dy-derives-witness x (p4g-view s prior xs)))))))
  :rule-classes nil)
