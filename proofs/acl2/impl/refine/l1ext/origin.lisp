;; W7.4b. W5.3 peer and same-request proofs (model/response/origin)
;; lifted to mixed traces. Reuse routing and signed-origin lemmas.
(in-package "ACL2")
(include-book "local")

(local (in-theory (disable rx-eligible rx-local-result)))

; Recover the server request from an actual :reply, using its local
; reference. The server sees a different occurrence than the client.
(defun rx-emitted (cfg j tr)
  (let* ((e (ra-at j tr)) (r (cadr e)) (req (ra-at r tr))
         (a (caddr e)) (wire (cadddr e)))
    (and (equal (car e) :reply)
         (natp r) (< r j) (equal (car req) :request)
         (rx-match (cadr req) a)
         (ra-profile a) (ra-configured cfg a)
         (ra-iv wire) (equal wire (ra-wire t a (ra-iv wire))))))

(defthm rx-emission-record
  (implies (and (rx-valid t cfg tr) (equal (car (ra-at j tr)) :reply))
           (rx-emitted cfg j tr))
  :hints (("Goal" :use ((:instance rx-valid-occurrence (fix t) (i j))
                         (:instance rx-server-step (fix t) (e (ra-at j tr))
                                    (tr (ra-before j tr)))
                         (:instance ra-prior-at (i (cadr (ra-at j tr))))
                         (:instance ra-at-index (i j))
                         (:instance ra-at-index (i (cadr (ra-at j tr)))
                                    (tr (ra-before j tr))))
           :in-theory (enable rx-extension-emission)))
  :rule-classes nil)

(defun rx-peer-result (cfg e tr)
  (let* ((rx (cadr e)) (j (ra-origin t rx tr)) (s (ra-at j tr))
         (req (cadr (ra-at (cadr s) tr))) (a (cadddr e)) (b (caddr s)))
    (and (natp j) (< j rx) (< rx (len tr))
         (rx-emitted cfg j tr)
         (equal (ra-input t b) (ra-input t a)) (equal b a)
         (equal (nth 6 b) (nth 6 a))
         (equal (ra-class (nth 4 b)) (ra-class (nth 4 a)))
         (equal (ra-scope req) (ra-scope a))
         (equal (nth 2 req) (nth 2 a)) (equal (nth 3 req) (nth 3 a)))))

(defthm rx-g4b-origin
  (implies (and (rx-valid t cfg tr) (rx-step t cfg e tr)
                (equal (car e) :accept)
                (ra-c2 t tr) (ra-safe (car (cadddr e)) tr))
           (and (rx-local-result t cfg e tr)
                (rx-peer-result cfg e tr)))
  :hints (("Goal"
           :use ((:instance rx-g4a (fix t) (other nil) (j nil))
                 ra-signed-origin
                 (:instance rx-emission-record (j (ra-origin t (cadr e) tr)))
                 (:instance ra-addressed (a (cadddr e))
                            (b (caddr (ra-at (ra-origin t (cadr e) tr) tr)))))
           :in-theory (enable rx-local-result ra-checked rx-match)))
  :rule-classes nil)

(defthm rx-g4b-full
  (implies (and (rx-valid t cfg tr) (rx-step t cfg e tr)
                (equal (car e) :accept)
                (ra-c2 t tr) (ra-safe (car (cadddr e)) tr)
                (ra-unique (ra-scope (cadddr e)) tr)
                (ra-request-auth (ra-scope (cadddr e)) tr))
           (and (rx-local-result t cfg e tr) (rx-peer-result cfg e tr)
                (ra-same-request e tr)))
  :hints (("Goal" :use (rx-g4b-origin
                         (:instance ra-exact-order (k (ra-scope (cadddr e)))
                                    (i (caddr e))
                                    (j (cadr (ra-at (ra-origin t (cadr e) tr) tr))))
                         (:instance ra-exact-history (k (ra-scope (cadddr e)))
                                    (i (caddr e))
                                    (j (cadr (ra-at (ra-origin t (cadr e) tr) tr)))))
           :in-theory (enable rx-local-result)))
  :rule-classes nil)
