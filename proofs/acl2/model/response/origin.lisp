; G4b with authenticated protected header (proposal 4ef7081).
(in-package "ACL2")
(include-book "local")
(include-book "history")

(in-theory (disable ra-checked ra-eligible ra-local-result ra-at ra-before
                    ra-profile ra-input ra-configured ra-wire-input ra-wire-peer
                    ra-emission ra-origin ra-c2 ra-safe ra-valid ra-step ra-ssk
                    ra-scope ra-iv ra-class ra-match ra-schema ra-unique
                    ra-request-auth ra-latest))

; 1FA gets its recipient and registration from the CAK reference.
; In 2FA resolve the signed sid under the configured signing authority.
(defthm ra-addressed
  (implies (and (ra-profile a) (ra-profile b)
                (ra-configured cfg a) (ra-configured cfg b)
                (equal (ra-input t a) (ra-input t b)))
           (equal a b))
  :hints (("Goal" :use (ra-signed-routing ra-signed-binding)
           :in-theory (enable ra-configured)))
  :rule-classes nil)

; Recover the server request from an actual :reply, using its local
; reference. The server sees a different occurrence than the client.
(defun ra-emitted (cfg j tr)
  (let* ((e (ra-at j tr)) (r (cadr e)) (req (ra-at r tr))
         (a (caddr e)) (wire (cadddr e)))
    (and (equal (car e) :reply)
         (natp r) (< r j) (equal (car req) :request)
         (ra-match (cadr req) a)
         (ra-profile a) (ra-configured cfg a)
         (ra-iv wire) (equal wire (ra-wire t a (ra-iv wire))))))

(defthm ra-emission-record
  (implies (and (ra-valid t cfg tr) (equal (car (ra-at j tr)) :reply))
           (ra-emitted cfg j tr))
  :hints (("Goal" :use ((:instance ra-valid-occurrence (fix t) (i j))
                         (:instance ra-server-step (fix t) (e (ra-at j tr))
                                    (tr (ra-before j tr)))
                         (:instance ra-prior-at (i (cadr (ra-at j tr))))
                         (:instance ra-at-index (i j))
                         (:instance ra-at-index (i (cadr (ra-at j tr)))
                                    (tr (ra-before j tr))))
           :in-theory (enable ra-emission)))
  :rule-classes nil)

(defthm ra-signed-origin
  (implies (and (ra-checked t cfg e tr) (ra-c2 t tr)
                (ra-safe (car (cadddr e)) tr))
           (let* ((rx (cadr e)) (j (ra-origin t rx tr)) (s (ra-at j tr)))
             (and (natp j) (< j rx) (< rx (len tr))
                  (equal (car s) :reply)
                  (equal (ra-input t (caddr s)) (ra-input t (cadddr e))))))
  :hints (("Goal" :use ((:instance ra-source-before-receipt
                         (fix t) (rx (cadr e)) (wire (cadddr (ra-at (cadr e) tr)))))
           :in-theory (enable ra-checked)))
  :rule-classes nil)

(defun ra-peer-result (cfg e tr)
  (let* ((rx (cadr e)) (j (ra-origin t rx tr)) (s (ra-at j tr))
         (req (cadr (ra-at (cadr s) tr))) (a (cadddr e)) (b (caddr s)))
    (and (natp j) (< j rx) (< rx (len tr))
         (ra-emitted cfg j tr)
         (equal (ra-input t b) (ra-input t a)) (equal b a)
         (equal (nth 6 b) (nth 6 a))
         (equal (ra-class (nth 4 b)) (ra-class (nth 4 a)))
         (equal (ra-scope req) (ra-scope a))
         (equal (nth 2 req) (nth 2 a)) (equal (nth 3 req) (nth 3 a)))))

(defthm ra-g4b-origin
  (implies (and (ra-valid t cfg tr) (ra-step t cfg e tr)
                (equal (car e) :accept)
                (ra-c2 t tr) (ra-safe (car (cadddr e)) tr))
           (and (ra-local-result t cfg e tr)
                (ra-peer-result cfg e tr)))
  :hints (("Goal"
           :use ((:instance ra-g4a (fix t) (other nil) (j nil))
                 ra-signed-origin
                 (:instance ra-emission-record (j (ra-origin t (cadr e) tr)))
                 (:instance ra-addressed (a (cadddr e))
                            (b (caddr (ra-at (ra-origin t (cadr e) tr) tr)))))
           :in-theory (enable ra-local-result ra-checked ra-match)))
  :rule-classes nil)

; Extra historical binding. Equal request records include the request
; header, service and payload. No request-only field is added to the JWS.
(defun ra-same-request (e tr)
  (let* ((s (ra-at (ra-origin t (cadr e) tr) tr))
         (r (ra-at (cadr s) tr)) (p (ra-at (caddr e) tr)))
    (and (eq (car r) :request) (eq (car p) :send)
         (< (caddr e) (cadr s))
         (equal (cadr r) (cadr p))
         (equal (nth 9 (cadr r)) (nth 9 (cadr p)))
         (equal (nth 6 (cadr r)) (nth 6 (cadr p))))))

(defthm ra-g4b-full
  (implies (and (ra-valid t cfg tr) (ra-step t cfg e tr)
                (equal (car e) :accept)
                (ra-c2 t tr) (ra-safe (car (cadddr e)) tr)
                (ra-unique (ra-scope (cadddr e)) tr)
                (ra-request-auth (ra-scope (cadddr e)) tr))
           (and (ra-local-result t cfg e tr) (ra-peer-result cfg e tr)
                (ra-same-request e tr)))
  :hints (("Goal" :use (ra-g4b-origin
                         (:instance ra-exact-order (k (ra-scope (cadddr e)))
                                    (i (caddr e))
                                    (j (cadr (ra-at (ra-origin t (cadr e) tr) tr))))
                         (:instance ra-exact-history (k (ra-scope (cadddr e)))
                                    (i (caddr e))
                                    (j (cadr (ra-at (ra-origin t (cadr e) tr) tr)))))
           :in-theory (enable ra-local-result)))
  :rule-classes nil)
