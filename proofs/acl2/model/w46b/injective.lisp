; W4.6b suite variant of response/injective.lisp at 71c830d. Reuses RA pending and history.
; W5.3 extension beyond the non-injective peer claim in GOALS.
(in-package "ACL2")
(include-book "origin")

(in-theory (disable rb-local-result rb-peer-result rb-origin rb-valid rb-step
                    rb-checked rb-eligible rb-emitted ra-before ra-at
                    ra-unique ra-latest ra-scope rb-safe rb-c2 ra-disposition))

(defthm rb-c2-earlier
  (implies (rb-c2 fix tr) (rb-c2 fix (ra-before j tr)))
  :hints (("Goal" :induct (ra-before j tr)
           :in-theory (enable rb-c2 ra-before))))

; A prior acceptance's original local entry still refers to its
; immutable ClientSend, independent of the current pending state.
(defthm rb-previous-entry
  (implies (and (rb-valid t cfg tr) (eq (car (ra-at j tr)) :accept))
           (let* ((e (ra-at j tr)) (s (ra-at (caddr e) tr)))
             (and (eq (car s) :send)
                  (equal (ra-scope (cadr s)) (ra-scope (cadddr e))))))
  :hints (("Goal" :use ((:instance rb-g4a-occurrence (fix t) (xs tr)
                                    (i j) (other nil))
                         (:instance ra-prior-at (i (caddr (ra-at j tr)))))
           :in-theory (enable rb-local-result)))
  :rule-classes nil)

(defthm rb-distinct-scope
  (implies (and (rb-valid t cfg tr) (rb-step t cfg e tr)
                (eq (car e) :accept) (eq (car (ra-at j tr)) :accept)
                (ra-unique (ra-scope (cadddr e)) tr))
           (not (equal (ra-scope (cadddr e))
                       (ra-scope (cadddr (ra-at j tr))))))
  :hints (("Goal" :use (rb-previous-entry
                         (:instance rb-g4a (fix t) (other nil))
                         (:instance ra-unique-send (i (caddr e))
                                    (k (ra-scope (cadddr e))))
                         (:instance ra-unique-send (i (caddr (ra-at j tr)))
                                    (k (ra-scope (cadddr e)))))
           :in-theory (enable rb-local-result)))
  :rule-classes nil)

(defun rb-earlier-origin (j tr)
  (rb-origin t (cadr (ra-at j tr)) (ra-before j tr)))

(defthm rb-previous-response
  (implies (and (rb-valid t cfg tr) (eq (car (ra-at j tr)) :accept)
                (rb-c2 t tr)
                (rb-safe (car (cadddr (ra-at j tr))) (ra-before j tr)))
           (let ((s (ra-at (rb-earlier-origin j tr) tr)))
             (and (equal (car s) :reply)
                  (equal (caddr s) (cadddr (ra-at j tr))))))
  :hints (("Goal" :use ((:instance rb-valid-occurrence (fix t) (i j))
                         (:instance rb-g4b-origin (e (ra-at j tr))
                                    (tr (ra-before j tr)))
                         (:instance ra-prior-at (i (rb-earlier-origin j tr))))
           :in-theory (enable rb-peer-result rb-emitted)))
  :rule-classes nil)

; Compare the selected earlier sends at their respective decision
; prefixes. This maps acceptance occurrences injectively to server
; send occurrences. It need not make all server responses unique.
(defthm rb-g4-injective
  (implies (and (rb-valid t cfg tr) (rb-step t cfg e tr)
                (eq (car e) :accept) (eq (car (ra-at j tr)) :accept)
                (rb-c2 t tr)
                (rb-safe (car (cadddr e)) tr)
                (rb-safe (car (cadddr (ra-at j tr))) (ra-before j tr))
                (ra-unique (ra-scope (cadddr e)) tr))
           (and (rb-peer-result cfg e tr)
                (not (equal (rb-origin t (cadr e) tr)
                            (rb-earlier-origin j tr)))))
  :hints (("Goal" :use (rb-distinct-scope rb-previous-response rb-g4b-origin)
           :in-theory (e/d (rb-peer-result) (rb-earlier-origin))))
  :rule-classes nil)
