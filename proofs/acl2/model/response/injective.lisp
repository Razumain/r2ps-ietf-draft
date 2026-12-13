; W5.3 extension beyond the non-injective peer claim in GOALS.
(in-package "ACL2")
(include-book "origin")

(in-theory (disable ra-local-result ra-peer-result ra-origin ra-valid ra-step
                    ra-checked ra-eligible ra-emitted ra-before ra-at
                    ra-unique ra-latest ra-scope ra-safe ra-c2 ra-disposition))

(defthm ra-c2-earlier
  (implies (ra-c2 fix tr) (ra-c2 fix (ra-before j tr)))
  :hints (("Goal" :induct (ra-before j tr)
           :in-theory (enable ra-c2 ra-before))))

; A prior acceptance's original local entry still refers to its
; immutable ClientSend, independent of the current pending state.
(defthm ra-previous-entry
  (implies (and (ra-valid t cfg tr) (eq (car (ra-at j tr)) :accept))
           (let* ((e (ra-at j tr)) (s (ra-at (caddr e) tr)))
             (and (eq (car s) :send)
                  (equal (ra-scope (cadr s)) (ra-scope (cadddr e))))))
  :hints (("Goal" :use ((:instance ra-g4a-occurrence (fix t) (xs tr)
                                    (i j) (other nil))
                         (:instance ra-prior-at (i (caddr (ra-at j tr)))))
           :in-theory (enable ra-local-result)))
  :rule-classes nil)

(defthm ra-distinct-scope
  (implies (and (ra-valid t cfg tr) (ra-step t cfg e tr)
                (eq (car e) :accept) (eq (car (ra-at j tr)) :accept)
                (ra-unique (ra-scope (cadddr e)) tr))
           (not (equal (ra-scope (cadddr e))
                       (ra-scope (cadddr (ra-at j tr))))))
  :hints (("Goal" :use (ra-previous-entry
                         (:instance ra-g4a (fix t) (other nil))
                         (:instance ra-unique-send (i (caddr e))
                                    (k (ra-scope (cadddr e))))
                         (:instance ra-unique-send (i (caddr (ra-at j tr)))
                                    (k (ra-scope (cadddr e)))))
           :in-theory (enable ra-local-result)))
  :rule-classes nil)

(defun ra-earlier-origin (j tr)
  (ra-origin t (cadr (ra-at j tr)) (ra-before j tr)))

(defthm ra-previous-response
  (implies (and (ra-valid t cfg tr) (eq (car (ra-at j tr)) :accept)
                (ra-c2 t tr)
                (ra-safe (car (cadddr (ra-at j tr))) (ra-before j tr)))
           (let ((s (ra-at (ra-earlier-origin j tr) tr)))
             (and (equal (car s) :reply)
                  (equal (caddr s) (cadddr (ra-at j tr))))))
  :hints (("Goal" :use ((:instance ra-valid-occurrence (fix t) (i j))
                         (:instance ra-g4b-origin (e (ra-at j tr))
                                    (tr (ra-before j tr)))
                         (:instance ra-prior-at (i (ra-earlier-origin j tr))))
           :in-theory (enable ra-peer-result ra-emitted)))
  :rule-classes nil)

; Compare the selected earlier sends at their respective decision
; prefixes. This maps acceptance occurrences injectively to server
; send occurrences. It need not make all server responses unique.
(defthm ra-g4-injective
  (implies (and (ra-valid t cfg tr) (ra-step t cfg e tr)
                (eq (car e) :accept) (eq (car (ra-at j tr)) :accept)
                (ra-c2 t tr)
                (ra-safe (car (cadddr e)) tr)
                (ra-safe (car (cadddr (ra-at j tr))) (ra-before j tr))
                (ra-unique (ra-scope (cadddr e)) tr))
           (and (ra-peer-result cfg e tr)
                (not (equal (ra-origin t (cadr e) tr)
                            (ra-earlier-origin j tr)))))
  :hints (("Goal" :use (ra-distinct-scope ra-previous-response ra-g4b-origin)
           :in-theory (e/d (ra-peer-result) (ra-earlier-origin))))
  :rule-classes nil)
