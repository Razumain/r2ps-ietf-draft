; W1.9 G4 (GOALS 741-752). Reuse W5.3's service trace. The history
; argument is newest first. Indices count from the oldest observation.
; There are no new protocol fields. Each owner's local entry number is
; the send position in its continuous history (A7b).
(in-package "ACL2")
(include-book "../response/witness")

(in-theory (disable ra-valid ra-step ra-at ra-before ra-c2 ra-safe
                    ra-profile ra-eligible ra-local-result ra-peer-result
                    ra-checked ra-closed ra-scope ra-same-request
                    ra-request-auth ra-unique ra-latest ra-origin))

; Local consumption needs neither the peer-origin contract nor uniqueness
; of a historical nonce. Even a repeated delivery has its own receipt.
(defthm sc4-new-entry
  (implies (and (ra-valid fix cfg tr) (ra-step fix cfg e tr)
                (equal (car e) :accept)
                (equal (car (ra-at j tr)) :accept))
           (not (equal (caddr e) (caddr (ra-at j tr)))))
  :hints (("Goal" :use ((:instance ra-g4a (other nil)))))
  :rule-classes nil)

(defthm sc4-consumed-once
  (implies (and (ra-valid fix cfg tr)
                (equal (car (ra-at i tr)) :accept)
                (equal (car (ra-at j tr)) :accept)
                (equal (caddr (ra-at i tr)) (caddr (ra-at j tr))))
           (equal i j))
  :hints (("Goal" :induct (ra-valid fix cfg tr)
           :in-theory (e/d (ra-valid ra-at) (ra-at-preserved)))
          (and stable-under-simplificationp
               '(:use ((:instance sc4-new-entry (tr (cdr tr)) (e (car tr)))
                       (:instance sc4-new-entry (tr (cdr tr)) (e (car tr)) (j i)))
                 :in-theory (disable ra-valid ra-at))))
  :rule-classes nil)

; Logs project each independent owner to its one logical W5.3 history.
; Owner is the authenticated local namespace, never the incoming route.
; Pairing applies to both send positions and acceptance positions.
(defun sc4-id (owner pos) (cons owner pos))

(defun sc4-log (owner logs)
  (cdr (assoc-equal owner logs)))

(defthm sc4-owner-injective
  (equal (equal (sc4-id owner i) (sc4-id other j))
         (and (equal owner other) (equal i j))))

(defthm sc4-global-consumption
  (let* ((a (sc4-log owner logs))
         (b (sc4-log other logs))
         (x (ra-at i a)) (y (ra-at j b)))
    (implies (and (ra-valid fix cfg a) (ra-valid fix cfg b)
                  (equal (car x) :accept) (equal (car y) :accept)
                  (equal (sc4-id owner (caddr x)) (sc4-id other (caddr y))))
             (equal (sc4-id owner i) (sc4-id other j))))
  :hints (("Goal"
           :use ((:instance sc4-consumed-once (tr (sc4-log owner logs))))
           :in-theory (disable sc4-id sc4-log)))
  :rule-classes nil)

; All three results range over observed acceptances in a larger history.
; Local evidence includes signature check, eligibility and closure. The
; entry's owner peer comes from the actual earlier send. The slot is not
; supplied as a witness premise.
(defthm sc4-local
  (let* ((e (ra-at i xs)) (tr (ra-before i xs))
         (id (caddr e)) (s (ra-at id xs)))
    (implies (and (ra-valid t cfg xs) (equal (car e) :accept))
             (and (ra-local-result t cfg e tr)
                  (implies (ra-eligible other (cadddr e) (nth 4 e) tr)
                           (equal other id))
                  (equal (car s) :send)
                  (equal (car (cadr s)) (car (cadddr e)))
                  (ra-closed id xs))))
  :hints (("Goal" :use ((:instance ra-g4a-occurrence (fix t))
                         (:instance ra-previous-entry (tr xs) (j i)))
           :in-theory (enable ra-scope)))
  :rule-classes nil)

; Signature authority and C2 are required through this decision only.
; Equal signed content and class do not identify the historical request.
(defthm sc4-signed-origin
  (let* ((e (ra-at i xs)) (tr (ra-before i xs)))
    (implies (and (ra-valid t cfg xs) (equal (car e) :accept)
                  (ra-c2 t tr) (ra-safe (car (cadddr e)) tr))
             (ra-peer-result cfg e tr)))
  :hints (("Goal" :use ((:instance ra-valid-occurrence (fix t) (tr xs))
                         (:instance ra-g4b-origin (e (ra-at i xs))
                                    (tr (ra-before i xs))))))
  :rule-classes nil)

; Quantify over any server-side receipt j in the decision prefix, not
; only the one used in the response. A repeated request delivery still
; identifies the very same earlier send under the extra two premises.
(defthm sc4-delayed-binding
  (let* ((e (ra-at i xs)) (tr (ra-before i xs))
         (k (ra-scope (cadddr e))) (id (caddr e))
         (s (ra-at id tr)) (req (ra-at j tr)))
    (implies (and (ra-valid t cfg xs) (equal (car e) :accept)
                  (ra-unique k tr) (ra-request-auth k tr)
                  (equal (car req) :request)
                  (equal (ra-scope (cadr req)) k))
             (and (equal (car s) :send) (< id j)
                  (equal (cadr req) (cadr s))
                  (equal (ra-latest k tr) id))))
  :hints (("Goal"
           :use ((:instance ra-g4a-occurrence (fix t) (other nil))
                 (:instance ra-exact-history (k (ra-scope (cadddr (ra-at i xs))))
                            (i (caddr (ra-at i xs))) (tr (ra-before i xs)))
                 (:instance ra-exact-order (k (ra-scope (cadddr (ra-at i xs))))
                            (i (caddr (ra-at i xs))) (tr (ra-before i xs)))
                 (:instance ra-unique-send (k (ra-scope (cadddr (ra-at i xs))))
                            (i (caddr (ra-at i xs))) (tr (ra-before i xs))))
           :in-theory (enable ra-local-result)))
  :rule-classes nil)

(defthm sc4-historical-origin
  (let* ((e (ra-at i xs)) (tr (ra-before i xs)) (k (ra-scope (cadddr e))))
    (implies (and (ra-valid t cfg xs) (equal (car e) :accept)
                  (ra-c2 t tr) (ra-safe (car (cadddr e)) tr)
                  (ra-unique k tr) (ra-request-auth k tr))
             (and (ra-peer-result cfg e tr) (ra-same-request e tr))))
  :hints (("Goal"
           :use ((:instance ra-valid-occurrence (fix t) (tr xs))
                 (:instance ra-g4b-full (e (ra-at i xs))
                            (tr (ra-before i xs))))))
  :rule-classes nil)

; Two request receipts, one server response, two deliveries at different
; routes and an unrelated pending operation. The later receipt is used.
; A further delivery is allowed after consumption. Later loss of signing
; authority leaves the earlier decision prefix intact.
(defconst *sc4-history*
  (reverse
   (list (list :send *ra-q1* 4)
         (list :request *ra-q1*)
         (list :send *ra-q3* 5)
         (list :request *ra-q1*)
         (list :reply 3 *ra-a1* *ra-w1*)
         (list :deliver :c1 :first *ra-w1*)
         '(:tick 2)
         (list :deliver :c1 :second *ra-w1*)
         (list :accept 7 0 *ra-a1* 2)
         (list :deliver :c1 :third *ra-w1*)
         (list :ssk-exposure (ra-ssk *ra-peer*)))))

(defthm sc4-delay-example
  (let* ((xs *sc4-history*) (tr (ra-before 8 xs))
         (e (ra-at 8 xs)) (k (ra-scope *ra-q1*)))
    (and (ra-valid t *ra-cfg* xs)
         (equal (car e) :accept)
         (ra-c2 t tr) (ra-safe *ra-peer* tr) (not (ra-safe *ra-peer* xs))
         (ra-unique k tr) (ra-request-auth k tr)
         (equal (ra-at 1 tr) (list :request *ra-q1*))
         (equal (ra-at 3 tr) (ra-at 1 tr))
         (equal (ra-latest k tr) 0)
         (ra-local-result t *ra-cfg* e tr)
         (ra-peer-result *ra-cfg* e tr)
         (ra-same-request e tr)
         (ra-closed 0 xs) (ra-pending 2 xs)
         (not (ra-step t *ra-cfg* (list :accept 9 0 *ra-a1* 2)
                       (ra-before 10 xs)))
         (not (equal (sc4-id :client1 0) (sc4-id :client2 0)))))
  :rule-classes nil)

; L747. Isolate the provenance premise in the abstract G4 service model.
; The two request projections share a scope, but differ in their signed
; timestamp. G4a and signed origin still hold. This finite control is
; deliberately outside the request-authenticated branch.
(defthm sc4-origin-without-provenance
  (let* ((other (ra-request-at *ra-peer* :n3 :sign "sid1" :d1 13))
         (xs (reverse (list (list :send *ra-q2* 3)
                            (list :request other)
                            (list :reply 1 *ra-a2* *ra-w2*)
                            (list :deliver :c1 :route *ra-w2*)
                            (list :accept 3 0 *ra-a2* 0))))
         (e (ra-at 4 xs)) (tr (ra-before 4 xs))
         (k (ra-scope (cadddr e))))
    (and (ra-valid t *ra-cfg* xs)
         (equal (car e) :accept)
         (ra-c2 t tr) (ra-safe (car (cadddr e)) tr)
         (ra-local-result t *ra-cfg* e tr)
         (ra-peer-result *ra-cfg* e tr)
         (equal (ra-origin t (cadr e) tr) 2)
         (equal (ra-scope other) k) (ra-unique k tr)
         (not (ra-request-auth k tr))
         (not (equal (nth 9 other) (nth 9 *ra-q2*)))
         (not (ra-same-request e tr))))
  :rule-classes nil)
