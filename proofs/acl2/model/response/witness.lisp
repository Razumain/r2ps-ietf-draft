; G4 client examples. Indices grow from zero. Honest OPAQUE final
; response followed by sign, plus simultaneous errors in both modes.
(in-package "ACL2")
(include-book "injective")

(defconst *ra-peer* '(:s :ctx :c1 :reg))
(defconst *ra-cfg*
  (list (cons (list (ra-ssk *ra-peer*) "sid1") *ra-peer*)))
(defconst *ra-q1* (ra-request-at *ra-peer* :final :create-session nil :ke3 10))
(defconst *ra-q2* (ra-request-at *ra-peer* :n3 :sign "sid1" :d1 12))
(defconst *ra-q3* (ra-request-at *ra-peer* :f3 :create-session nil :ke3-other 20))
(defconst *ra-q4* (ra-request-at *ra-peer* :n4 :sign "sid1" :d2 21))

(defun ra-answer (q data stamp ephemeral)
  (let ((p (car q)) (m (nth 2 q)) (sid (nth 3 q)))
    (list p (cadr q) m sid data stamp (ra-header p m sid ephemeral))))
(defconst *ra-a1* (ra-answer *ra-q1* (ra-created-data "sid1" 100) 11 :ep1))
(defconst *ra-a2* (ra-answer *ra-q2* (ra-signed-data :signature) 15 nil))
(defconst *ra-a3* (ra-answer *ra-q3* '(:success nil) 22 :ep3))
(defconst *ra-a4* (ra-answer *ra-q4* '(:success nil) 23 nil))
(defconst *ra-w1* (ra-wire t *ra-a1* :iv1))
(defconst *ra-w2* (ra-wire t *ra-a2* :iv2))
(defconst *ra-w3* (ra-wire t *ra-a3* :iv3))
(defconst *ra-w4* (ra-wire t *ra-a4* :iv4))

(defconst *ra-run*
  (reverse
   (list (list :send *ra-q1* 2)
         (list :request *ra-q1*)
         (list :reply 1 *ra-a1* *ra-w1*)
         (list :deliver :c1 :route1 *ra-w1*)
         (list :accept 3 0 *ra-a1* 0)
         (list :send *ra-q2* 3)
         (list :request *ra-q2*)
         (list :reply 6 *ra-a2* *ra-w2*)
         '(:tick 1)
         (list :deliver :c1 :route2 *ra-w2*)
         (list :accept 9 5 *ra-a2* 1)
         (list :send *ra-q3* 5)
         (list :send *ra-q4* 5)
         (list :request *ra-q3*)
         (list :request *ra-q4*)
         (list :reply 13 *ra-a3* *ra-w3*)
         (list :reply 14 *ra-a4* *ra-w4*)
         (list :deliver :c1 :route3 *ra-w4*)
         (list :accept 17 12 *ra-a4* 1)
         (list :deliver :c1 :route4 *ra-w3*)
         (list :accept 19 11 *ra-a3* 1))))

; Check hypotheses, server send, pending entry and conclusions separately.
(defun ra-example (i id j a)
  (let* ((e (ra-at i *ra-run*)) (tr (ra-before i *ra-run*))
         (k (ra-scope a)))
    (and (equal (car e) :accept) (equal (cadddr e) a) (equal (caddr e) id)
         (ra-valid t *ra-cfg* tr) (ra-step t *ra-cfg* e tr)
         (ra-c2 t tr) (ra-safe (car a) tr)
         (ra-unique k tr) (ra-request-auth k tr)
         (ra-local-result t *ra-cfg* e tr)
         (ra-peer-result *ra-cfg* e tr)
         (equal (ra-origin t (cadr e) tr) j)
         (ra-same-request e tr) (ra-closed id *ra-run*))))

(defthm ra-positive-exchanges
  (and (ra-valid t *ra-cfg* *ra-run*) (ra-c2 t *ra-run*)
       (ra-example 4 0 2 *ra-a1*) (ra-example 10 5 7 *ra-a2*)
       (eq (nth 2 *ra-a1*) :1fa) (eq (nth 2 *ra-a2*) :2fa)
       (equal (nth 3 (nth 4 *ra-a1*)) (nth 3 *ra-q2*))
       (equal (ra-class (nth 4 *ra-a1*)) :success)
       (equal (ra-class (nth 4 *ra-a2*)) :success))
  :rule-classes nil)

(defthm ra-protected-failures
  (and (ra-example 18 12 16 *ra-a4*) (ra-example 20 11 15 *ra-a3*)
       (ra-pending 11 (ra-before 20 *ra-run*))
       (ra-closed 12 (ra-before 20 *ra-run*))
       (equal (ra-class (nth 4 *ra-a3*)) :error)
       (equal (ra-class (nth 4 *ra-a4*)) :error)
       (equal (nth 4 *ra-a3*) '(:success nil))
       (equal (nth 4 *ra-a4*) '(:success nil))
       (not (ra-schema *ra-q3* '(:success nil :session-id "sid1"))))
  :rule-classes nil)

; Two local units of delay. Server already sent, client times out,
; then receives an actual delivery. Transport and loss are separate.
(defconst *ra-wait* (ra-before 3 *ra-run*))
(defconst *ra-late*
  (list* (list :deliver :c1 :route *ra-w1*) '(:timeout 2 0)
         '(:tick 2) *ra-wait*))
(defconst *ra-transport* (cons '(:transport 0 0) *ra-wait*))
(defconst *ra-lost*
  (list* (list :deliver :c1 :route *ra-w1*) '(:lost 0 0) *ra-wait*))
(defthm ra-local-controls
  (and (ra-valid t *ra-cfg* *ra-late*) (ra-c2 t *ra-late*)
       (not (ra-eligible 0 *ra-a1* 2 (cons '(:tick 2) *ra-wait*)))
       (not (ra-step t *ra-cfg* (list :accept 5 0 *ra-a1* 2) *ra-late*))
       (ra-valid t *ra-cfg* *ra-transport*) (ra-closed 0 *ra-transport*)
       (not (ra-step t *ra-cfg* (list :accept 3 0 *ra-a1* 0) *ra-transport*))
       (ra-valid t *ra-cfg* *ra-lost*) (ra-c2 t *ra-lost*)
       (not (ra-step t *ra-cfg* (list :accept 4 0 *ra-a1* 0) *ra-lost*)))
  :rule-classes nil)

; A repeated delivery remains observable after consumption.
(defconst *ra-duplicate*
  (cons (list :deliver :c1 :new-route *ra-w1*) (ra-before 5 *ra-run*)))
(defthm ra-repeat-delivery
  (and (ra-valid t *ra-cfg* *ra-duplicate*) (ra-c2 t *ra-duplicate*)
       (equal (car (ra-at 5 *ra-duplicate*)) :deliver)
       (equal (car (ra-at 4 *ra-duplicate*)) :accept)
       (not (ra-step t *ra-cfg* (list :accept 5 0 *ra-a1* 0) *ra-duplicate*)))
  :rule-classes nil)
