;; W7.4b. Lift W5.3's optional injective correspondence as well.
(in-package "ACL2")
(include-book "origin")

(local (in-theory (disable rx-local-result rx-peer-result rx-emitted rx-eligible)))

; A prior acceptance's original local entry still refers to its
; immutable ClientSend, independent of the current pending state.
(defthm rx-previous-entry
  (implies (and (rx-valid t cfg tr) (eq (car (ra-at j tr)) :accept))
           (let* ((e (ra-at j tr)) (s (ra-at (caddr e) tr)))
             (and (eq (car s) :send)
                  (equal (ra-scope (cadr s)) (ra-scope (cadddr e))))))
  :hints (("Goal" :use ((:instance rx-g4a-occurrence (fix t) (xs tr)
                                    (i j) (other nil))
                         (:instance ra-prior-at (i (caddr (ra-at j tr)))))
           :in-theory (enable rx-local-result)))
  :rule-classes nil)

(defthm rx-distinct-scope
  (implies (and (rx-valid t cfg tr) (rx-step t cfg e tr)
                (eq (car e) :accept) (eq (car (ra-at j tr)) :accept)
                (ra-unique (ra-scope (cadddr e)) tr))
           (not (equal (ra-scope (cadddr e))
                       (ra-scope (cadddr (ra-at j tr))))))
  :hints (("Goal" :use (rx-previous-entry
                         (:instance rx-g4a (fix t) (other nil))
                         (:instance ra-unique-send (i (caddr e))
                                    (k (ra-scope (cadddr e))))
                         (:instance ra-unique-send (i (caddr (ra-at j tr)))
                                    (k (ra-scope (cadddr e)))))
           :in-theory (enable rx-local-result)))
  :rule-classes nil)

(defthm rx-previous-response
  (implies (and (rx-valid t cfg tr) (eq (car (ra-at j tr)) :accept)
                (ra-c2 t tr)
                (ra-safe (car (cadddr (ra-at j tr))) (ra-before j tr)))
           (let ((s (ra-at (ra-earlier-origin j tr) tr)))
             (and (equal (car s) :reply)
                  (equal (caddr s) (cadddr (ra-at j tr))))))
  :hints (("Goal" :use ((:instance rx-valid-occurrence (fix t) (i j))
                         (:instance rx-g4b-origin (e (ra-at j tr))
                                    (tr (ra-before j tr)))
                         (:instance ra-prior-at (i (ra-earlier-origin j tr))))
           :in-theory (enable rx-peer-result rx-emitted)))
  :rule-classes nil)

; Compare the selected earlier sends at their respective decision
; prefixes. This maps acceptance occurrences injectively to server
; send occurrences. It need not make all server responses unique.
(defthm rx-g4-injective
  (implies (and (rx-valid t cfg tr) (rx-step t cfg e tr)
                (eq (car e) :accept) (eq (car (ra-at j tr)) :accept)
                (ra-c2 t tr)
                (ra-safe (car (cadddr e)) tr)
                (ra-safe (car (cadddr (ra-at j tr))) (ra-before j tr))
                (ra-unique (ra-scope (cadddr e)) tr))
           (and (rx-peer-result cfg e tr)
                (not (equal (ra-origin t (cadr e) tr)
                            (ra-earlier-origin j tr)))))
  :hints (("Goal" :use (rx-distinct-scope rx-previous-response rx-g4b-origin)
           :in-theory (e/d (rx-peer-result) (ra-earlier-origin))))
  :rule-classes nil)
