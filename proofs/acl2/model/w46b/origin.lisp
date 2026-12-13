; W4.6b suite variant of response/origin.lisp at 71c830d. Reuses RA pending and history.
; G4b with authenticated protected header (proposal 4ef7081).
(in-package "ACL2")
(include-book "local")
(include-book "../response/history")

(in-theory (disable rb-checked rb-eligible rb-local-result ra-at ra-before
                    rb-profile rb-input rb-configured rb-wire-input rb-wire-peer
                    rb-emission rb-origin rb-c2 rb-safe rb-valid rb-step rb-ssk
                    ra-scope rb-iv rb-class rb-match rb-schema ra-unique
                    ra-request-auth ra-latest))

; 1FA gets its recipient and registration from the CAK reference.
; In 2FA resolve the signed sid under the configured signing authority.
(defthm rb-addressed
  (implies (and (rb-profile a) (rb-profile b)
                (rb-configured cfg a) (rb-configured cfg b)
                (equal (rb-input t a) (rb-input t b)))
           (equal a b))
  :hints (("Goal" :use (rb-signed-routing rb-signed-binding)
           :in-theory (enable rb-configured)))
  :rule-classes nil)

; Recover the server request from an actual :reply, using its local
; reference. The server sees a different occurrence than the client.
(defun rb-emitted (cfg j tr)
  (let* ((e (ra-at j tr)) (r (cadr e)) (req (ra-at r tr))
         (a (caddr e)) (wire (cadddr e)))
    (and (equal (car e) :reply)
         (natp r) (< r j) (equal (car req) :request)
         (rb-match (cadr req) a)
         (rb-profile a) (rb-configured cfg a)
         (rb-iv wire) (equal wire (rb-wire t a (rb-iv wire))))))

(defthm rb-emission-record
  (implies (and (rb-valid t cfg tr) (equal (car (ra-at j tr)) :reply))
           (rb-emitted cfg j tr))
  :hints (("Goal" :use ((:instance rb-valid-occurrence (fix t) (i j))
                         (:instance rb-server-step (fix t) (e (ra-at j tr))
                                    (tr (ra-before j tr)))
                         (:instance ra-prior-at (i (cadr (ra-at j tr))))
                         (:instance ra-at-index (i j))
                         (:instance ra-at-index (i (cadr (ra-at j tr)))
                                    (tr (ra-before j tr))))
           :in-theory (enable rb-emission)))
  :rule-classes nil)

(defthm rb-signed-origin
  (implies (and (rb-checked t cfg e tr) (rb-c2 t tr)
                (rb-safe (car (cadddr e)) tr))
           (let* ((rx (cadr e)) (j (rb-origin t rx tr)) (s (ra-at j tr)))
             (and (natp j) (< j rx) (< rx (len tr))
                  (equal (car s) :reply)
                  (equal (rb-input t (caddr s)) (rb-input t (cadddr e))))))
  :hints (("Goal" :use ((:instance rb-source-before-receipt
                         (fix t) (rx (cadr e)) (wire (cadddr (ra-at (cadr e) tr)))))
           :in-theory (enable rb-checked)))
  :rule-classes nil)

(defun rb-peer-result (cfg e tr)
  (let* ((rx (cadr e)) (j (rb-origin t rx tr)) (s (ra-at j tr))
         (req (cadr (ra-at (cadr s) tr))) (a (cadddr e)) (b (caddr s)))
    (and (natp j) (< j rx) (< rx (len tr))
         (rb-emitted cfg j tr)
         (equal (rb-input t b) (rb-input t a)) (equal b a)
         (equal (nth 6 b) (nth 6 a))
         (equal (rb-class (nth 4 b)) (rb-class (nth 4 a)))
         (equal (ra-scope req) (ra-scope a))
         (equal (nth 2 req) (nth 2 a)) (equal (nth 3 req) (nth 3 a)))))

(defthm rb-g4b-origin
  (implies (and (rb-valid t cfg tr) (rb-step t cfg e tr)
                (equal (car e) :accept)
                (rb-c2 t tr) (rb-safe (car (cadddr e)) tr))
           (and (rb-local-result t cfg e tr)
                (rb-peer-result cfg e tr)))
  :hints (("Goal"
           :use ((:instance rb-g4a (fix t) (other nil) (j nil))
                 rb-signed-origin
                 (:instance rb-emission-record (j (rb-origin t (cadr e) tr)))
                 (:instance rb-addressed (a (cadddr e))
                            (b (caddr (ra-at (rb-origin t (cadr e) tr) tr)))))
           :in-theory (enable rb-local-result rb-checked rb-match)))
  :rule-classes nil)

; Extra historical binding. Equal request records include the request
; header, service and payload. No request-only field is added to the JWS.
(defun rb-same-request (e tr)
  (let* ((s (ra-at (rb-origin t (cadr e) tr) tr))
         (r (ra-at (cadr s) tr)) (p (ra-at (caddr e) tr)))
    (and (eq (car r) :request) (eq (car p) :send)
         (< (caddr e) (cadr s))
         (equal (cadr r) (cadr p))
         (equal (nth 9 (cadr r)) (nth 9 (cadr p)))
         (equal (nth 6 (cadr r)) (nth 6 (cadr p))))))

(defthm rb-g4b-full
  (implies (and (rb-valid t cfg tr) (rb-step t cfg e tr)
                (equal (car e) :accept)
                (rb-c2 t tr) (rb-safe (car (cadddr e)) tr)
                (ra-unique (ra-scope (cadddr e)) tr)
                (ra-request-auth (ra-scope (cadddr e)) tr))
           (and (rb-local-result t cfg e tr) (rb-peer-result cfg e tr)
                (rb-same-request e tr)))
  :hints (("Goal" :use (rb-g4b-origin
                         (:instance ra-exact-order (k (ra-scope (cadddr e)))
                                    (i (caddr e))
                                    (j (cadr (ra-at (rb-origin t (cadr e) tr) tr))))
                         (:instance ra-exact-history (k (ra-scope (cadddr e)))
                                    (i (caddr e))
                                    (j (cadr (ra-at (rb-origin t (cadr e) tr) tr)))))
           :in-theory (enable rb-local-result)))
  :rule-classes nil)
