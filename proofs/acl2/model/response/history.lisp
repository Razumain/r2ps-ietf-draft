; W5.3. Extra premises for injection and exact historical identity.
; Scope these assumptions to a particular peer/nonce, through acceptance.
(in-package "ACL2")
(include-book "pending")

; No second ClientSend for this key, even following local abandonment.
(defun ra-unique (k tr)
  (if (atom tr) t
    (and (implies (and (eq (caar tr) :send)
                       (equal (ra-scope (cadar tr)) k))
                  (not (ra-latest k (cdr tr))))
         (ra-unique k (cdr tr)))))

(defthm ra-unique-send
  (implies (and (ra-unique k tr) (equal (car (ra-at i tr)) :send)
                (equal (ra-scope (cadr (ra-at i tr))) k))
           (equal (ra-latest k tr) i))
  :hints (("Goal" :induct (ra-at i tr)
           :in-theory (disable ra-at-preserved ra-scope)))
  :rule-classes nil)

; C2 in the request direction, for a protected CSK and authenticated
; request header. A server-verified request has an earlier signing input
; in the client's send history. Repeated deliveries are allowed.
(defun ra-sent (q tr)
  (if (atom tr) nil
    (or (and (eq (caar tr) :send) (equal (cadar tr) q))
        (ra-sent q (cdr tr)))))
(defun ra-request-auth (k tr)
  (if (atom tr) t
    (and (implies (and (eq (caar tr) :request)
                       (equal (ra-scope (cadar tr)) k))
                  (ra-sent (cadar tr) (cdr tr)))
         (ra-request-auth k (cdr tr)))))

(defthm ra-authenticated-request
  (implies (and (ra-request-auth k tr) (equal (car (ra-at i tr)) :request)
                (equal (ra-scope (cadr (ra-at i tr))) k))
           (ra-sent (cadr (ra-at i tr)) tr))
  :hints (("Goal" :induct (ra-at i tr)
           :in-theory (disable ra-at-preserved ra-scope)))
  :rule-classes nil)

(defthm ra-latest-index
  (implies (ra-latest k tr) (< (ra-latest k tr) (len tr)))
  :rule-classes :linear)

(defthm ra-sent-at-latest
  (implies (and (ra-sent q tr) (equal (ra-scope q) k) (ra-unique k tr))
           (and (ra-latest k tr)
                (equal (cadr (ra-at (ra-latest k tr) tr)) q)))
  :hints (("Goal" :induct (ra-sent q tr)
           :in-theory (disable ra-scope)))
  :rule-classes nil)

(defthm ra-exact-history
  (implies (and (ra-unique k tr) (ra-request-auth k tr)
                (equal (car (ra-at i tr)) :send)
                (equal (ra-scope (cadr (ra-at i tr))) k)
                (equal (car (ra-at j tr)) :request)
                (equal (ra-scope (cadr (ra-at j tr))) k))
           (equal (cadr (ra-at j tr)) (cadr (ra-at i tr))))
  :hints (("Goal" :use (ra-unique-send
                         (:instance ra-authenticated-request (i j))
                         (:instance ra-sent-at-latest (q (cadr (ra-at j tr)))))
           :in-theory (disable ra-request-auth ra-at ra-scope ra-unique ra-latest ra-sent)))
  :rule-classes nil)

(defthm ra-unique-prefix
  (implies (ra-unique k tr) (ra-unique k (ra-before j tr)))
  :hints (("Goal" :induct (ra-before j tr))))

(defthm ra-authenticated-before
  (implies (and (ra-request-auth k tr) (eq (car (ra-at j tr)) :request)
                (equal (ra-scope (cadr (ra-at j tr))) k))
           (ra-sent (cadr (ra-at j tr)) (ra-before j tr)))
  :hints (("Goal" :induct (ra-at j tr)
           :in-theory (disable ra-at-preserved ra-scope)))
  :rule-classes nil)

(defthm ra-earlier-send
  (implies (and (ra-sent q tr) (equal (ra-scope q) k) (ra-unique k tr))
           (equal (car (ra-at (ra-latest k tr) tr)) :send))
  :hints (("Goal" :induct (ra-sent q tr)
           :in-theory (disable ra-scope)))
  :rule-classes nil)

(defthm ra-exact-order
  (implies (and (ra-unique k tr) (ra-request-auth k tr)
                (equal (car (ra-at i tr)) :send)
                (equal (ra-scope (cadr (ra-at i tr))) k)
                (equal (car (ra-at j tr)) :request)
                (equal (ra-scope (cadr (ra-at j tr))) k))
           (< i j))
  :hints (("Goal"
           :use (ra-unique-send ra-authenticated-before ra-unique-prefix
                 (:instance ra-at-index (i j))
                 (:instance ra-unique-send (i (ra-latest k (ra-before j tr))))
                 (:instance ra-prior-at (i (ra-latest k (ra-before j tr))))
                 (:instance ra-earlier-send (q (cadr (ra-at j tr)))
                            (tr (ra-before j tr)))
                 (:instance ra-sent-at-latest (q (cadr (ra-at j tr)))
                            (tr (ra-before j tr))))
           :in-theory (disable ra-request-auth ra-at ra-before ra-scope
                               ra-unique ra-latest ra-sent ra-unique-prefix)))
  :rule-classes nil)
