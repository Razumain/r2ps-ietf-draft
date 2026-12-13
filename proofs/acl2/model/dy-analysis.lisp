; W4.7. Analyze observations until every applicable destructor result
; is available. Tests for keys use structural synthesis on the latest frame.
(in-package "ACL2")
(include-book "dy-synthesis")
; Each candidate carries its source and chosen rule. The target might
; itself be NIL, so absence is represented only by absence of a candidate.
(defun dy-fire (x f)
  (cond ((and (eq (car x) :pair) (not (dy-synth (cadr x) f))) (list :first x))
        ((and (member-eq (car x) '(:pair :sig)) (not (dy-synth (caddr x) f)))
         (list :read x))
        ((and (member-eq (car x) '(:aenc :aead))
              (dy-synth (ds-key x) f) (not (dy-synth (caddr x) f)))
         (list :open x))
        (t nil)))
(defun dy-result (a)
  (if (eq (car a) :first) (cadr (cadr a)) (caddr (cadr a))))
(defun dy-pick (xs f)
  (if (atom xs) nil
    (or (dy-fire (car xs) f) (dy-pick (cdr xs) f))))
(in-theory (disable dy-synth ds-key dy-proof dy-derives dy-derives-suff))
(defthm dy-picked
  (implies (dy-pick xs f)
           (let* ((a (dy-pick xs f)) (x (cadr a)))
             (and (member-equal x xs) (equal (dy-fire x f) a))))
  :hints (("Goal" :induct (dy-pick xs f))))
(defthm dy-finished
  (implies (and (not (dy-pick xs f)) (member-equal x xs))
           (not (dy-fire x f)))
  :hints (("Goal" :induct (dy-pick xs f) :in-theory (disable dy-fire))))
(defthm dy-member-synth
  (implies (member-equal x f) (dy-synth x f))
  :hints (("Goal" :expand (dy-synth x f))))
(defthm dy-fresh
  (implies (dy-fire x f)
           (not (member-equal (dy-result (dy-fire x f)) f)))
  :hints (("Goal" :use ((:instance dy-member-synth (x (cadr x)))
                        (:instance dy-member-synth (x (caddr x)))))))
; Recover a finite proof of each newly exposed observation.
(defthm dy-rule-first
  (implies (and (dy-derives x raw) (eq (car x) :pair))
           (dy-derives (cadr x) raw))
  :hints (("Goal" :use ((:instance dy-derives-suff (frame raw) (x (cadr x))
                                  (pf (list :first x (dy-derives-witness x raw)))))
           :expand (dy-proof (cadr x) (list :first x (dy-derives-witness x raw)) raw))))
(defthm dy-rule-read
  (implies (and (dy-derives x raw) (member-eq (car x) '(:pair :sig)))
           (dy-derives (caddr x) raw))
  :hints (("Goal" :use ((:instance dy-derives-suff (frame raw) (x (caddr x))
                                  (pf (list :read x (dy-derives-witness x raw)))))
           :expand (dy-proof (caddr x) (list :read x (dy-derives-witness x raw)) raw))))
(defthm dy-rule-open
  (implies (and (dy-derives x raw) (member-eq (car x) '(:aenc :aead))
                (dy-derives (ds-key x) raw))
           (dy-derives (caddr x) raw))
  :hints (("Goal" :use ((:instance dy-derives-suff (frame raw) (x (caddr x))
                       (pf (list :open x (dy-derives-witness x raw)
                                      (dy-derives-witness (ds-key x) raw)))))
           :expand (dy-proof (caddr x)
                    (list :open x (dy-derives-witness x raw)
                          (dy-derives-witness (ds-key x) raw)) raw))))
(defthm dy-fire-sound
  (implies (and (dy-backed f raw) (dy-derives x raw) (dy-fire x f))
           (dy-derives (dy-result (dy-fire x f)) raw))
  :hints (("Goal" :use ((:instance dy-synth-sound (x (ds-key x)))))))
(in-theory (disable dy-fire dy-result dy-pick))
(defthm dy-pick-sound
  (implies (and (dy-backed f raw) (dy-pick f f))
           (dy-backed (cons (dy-result (dy-pick f f)) f) raw))
  :hints (("Goal" :use ((:instance dy-picked (xs f))
                        (:instance dy-fire-sound (x (cadr (dy-pick f f)))))
           :expand (dy-backed (cons (dy-result (dy-pick f f)) f) raw)
           :in-theory (disable dy-fire-sound dy-picked))))
