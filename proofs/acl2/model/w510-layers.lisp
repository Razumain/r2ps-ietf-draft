; W5.10. Compare actual translated ACL2 formulas with constraint-info.
; These are the interface obligations exported by the three encapsulates.
; The finite witnesses do not by themselves discharge the prose specification.
(in-package "ACL2")
(include-book "../spike/policy")
(include-book "../policy/pkg10/challenge")

(defthm w510-nk-admit-boolean
  (booleanp (nk-admit e s p))
  :hints (("Goal" :in-theory (enable nk-admit)))
  :rule-classes nil)
(defthm w510-sp-allow-boolean
  (booleanp (sp-allow e tr p))
  :rule-classes nil)
(defthm w510-pf-open-boolean
  (booleanp (pf-open e st))
  :rule-classes nil)
(defthm w510-pf-select-boolean
  (booleanp (pf-select e st))
  :rule-classes nil)

; Fail on missing, reordered or additional constraints, on an incomplete
; substitution, or if even one translated theorem differs from its instance.
(defun w510-formulas (names wrld)
  (declare (xargs :mode :program))
  (if (endp names) nil
    (cons (getpropc (car names) 'theorem nil wrld)
          (w510-formulas (cdr names) wrld))))

(defun w510-check (fn origins subst proofs wrld)
  (declare (xargs :mode :program))
  (mv-let (key terms tokens) (constraint-info fn wrld)
    (and key (equal tokens origins)
         (equal (len terms) (len proofs))
         (not (intersection-eq (strip-cars subst)
                               (all-fnnames-lst (w510-formulas proofs wrld))))
         (equal (sublis-fn-lst-simple subst terms)
                (w510-formulas proofs wrld)))))

(defun w510-interface-check (wrld)
  (declare (xargs :mode :program))
  (and
   (w510-check 'po-b
               '((theorem po-b-nat) (theorem po-admit-bool)
                 (theorem po-initial-aux) (theorem po-preserve-aux)
                 (theorem po-admission))
               '((po-b . nk-b) (po-admit . nk-admit)
                 (po-update . nk-update) (po-aux-ok . nk-aux-ok))
               '(nk-budget-natural w510-nk-admit-boolean
                 nk-initial nk-preserves nk-permits) wrld)
   (w510-check 'sp-filter '((theorem sp-filter-bool))
               '((sp-filter . sp-allow)) '(w510-sp-allow-boolean) wrld)
   (w510-check 'pf-filter '((theorem pf-filter-boolean))
               '((pf-filter . pf-select)) '(w510-pf-select-boolean) wrld)
   (w510-check 'pf-filter '((theorem pf-filter-boolean))
               '((pf-filter . pf-open)) '(w510-pf-open-boolean) wrld)))

(make-event
 (if (w510-interface-check (w state))
     (value '(value-triple :w510-constraints-covered))
   (er soft 'w510-interface-check "Constraint or translated theorem mismatch.")))

; For a joint load, place a fresh zero-argument function before including
; the aggregate book. Pass its symbol to stop at the pre-include world.
; Local proofs are handled separately using their certification summaries.
(defun w510-world-rows (tail boundary wrld)
  (declare (xargs :mode :program))
  (cond ((endp tail) :boundary-missing)
        ((eq (caar tail) boundary) :done)
        ((and (symbolp (caar tail)) (member-eq (cadar tail) '(formals theorem)))
         (let* ((name (caar tail))
                (th (eq (cadar tail) 'theorem))
                (term (getpropc name (if th 'theorem 'unnormalized-body) nil wrld)))
           (prog2$ (cw "~%ZBEGIN ~x0 ~x1 ~x2 ZEND~%"
                       name (if th 'th 'fn) (all-fnnames term))
                   (w510-world-rows (cdr tail) boundary wrld))))
        (t (w510-world-rows (cdr tail) boundary wrld))))
