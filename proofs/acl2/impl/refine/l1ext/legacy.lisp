;; W7.4b. W5.3 legacy constructors and witness statements, evaluated
;; again with rx-* predicates. Keep the original examples, fixtures
;; and comparison with V1 intact. Universal restriction already holds
;; in conservative.lisp, independent of these executable witnesses.
(in-package "ACL2")
(include-book "conservative")

(defthm rx-create-request-valid
  (implies (and (ra-peer-p peer) (ra-label-p nonce) (ra-label-p ke3))
           (rx-request-p (ra-request peer nonce :create-session nil ke3)))
  :hints (("Goal" :in-theory (disable ra-request)
           :use ((:instance rx-request-restriction
                            (q (ra-request peer nonce :create-session nil ke3)))))))

(defthm rx-sign-request-valid
  (implies (and (ra-peer-p peer) (ra-label-p nonce)
                (stringp sid) (ra-label-p document))
           (rx-request-p (ra-request peer nonce :sign sid document)))
  :hints (("Goal" :in-theory (disable ra-request)
           :use ((:instance rx-request-restriction
                            (q (ra-request peer nonce :sign sid document)))))))

(defthm rx-created-success
  (implies (and (rx-request-p q) (equal (nth 4 q) :create-session)
                (stringp sid) (natp expiry))
           (and (rx-schema q (ra-created-data sid expiry))
                (equal (ra-class (ra-created-data sid expiry)) :success)))
  :hints (("Goal" :in-theory (enable rx-old)
           :use (ra-created-success rx-request-restriction
                 (:instance rx-schema-restriction (data (ra-created-data sid expiry))))))
  :rule-classes nil)

(defthm rx-signed-success
  (implies (and (rx-request-p q) (equal (nth 4 q) :sign)
                (ra-label-p result))
           (and (rx-schema q (ra-signed-data result))
                (equal (ra-class (ra-signed-data result)) :success)))
  :hints (("Goal" :in-theory (enable rx-old)
           :use (ra-signed-success rx-request-restriction
                 (:instance rx-schema-restriction (data (ra-signed-data result))))))
  :rule-classes nil)


(defthm rx-schema-examples
  (let* ((peer '(:s :ctx :c1 :reg))
         (q1 (ra-request peer :n1 :create-session nil :ke3))
         (q2 (ra-request peer :n2 :sign "sid" :document))
         (created (ra-created-data "sid" 200))
         (signed (ra-signed-data :signature))
         (failure '(:success nil)))
    (and (rx-request-p q1) (equal (nth 2 q1) :1fa)
         (rx-request-p q2) (equal (nth 2 q2) :2fa)
         (rx-schema q1 created) (equal (ra-class created) :success)
         (rx-schema q2 signed) (equal (ra-class signed) :success)
         (rx-schema q1 failure) (rx-schema q2 failure)
         (equal (ra-class failure) :error)))
  :rule-classes nil)

(defun rx-example (i id j a)
  (let* ((e (ra-at i *ra-run*)) (tr (ra-before i *ra-run*))
         (k (ra-scope a)))
    (and (equal (car e) :accept) (equal (cadddr e) a) (equal (caddr e) id)
         (rx-valid t *ra-cfg* tr) (rx-step t *ra-cfg* e tr)
         (ra-c2 t tr) (ra-safe (car a) tr)
         (ra-unique k tr) (ra-request-auth k tr)
         (rx-local-result t *ra-cfg* e tr)
         (rx-peer-result *ra-cfg* e tr)
         (equal (ra-origin t (cadr e) tr) j)
         (ra-same-request e tr) (ra-closed id *ra-run*))))

(defthm rx-positive-exchanges
  (and (rx-valid t *ra-cfg* *ra-run*) (ra-c2 t *ra-run*)
       (rx-example 4 0 2 *ra-a1*) (rx-example 10 5 7 *ra-a2*)
       (eq (nth 2 *ra-a1*) :1fa) (eq (nth 2 *ra-a2*) :2fa)
       (equal (nth 3 (nth 4 *ra-a1*)) (nth 3 *ra-q2*))
       (equal (ra-class (nth 4 *ra-a1*)) :success)
       (equal (ra-class (nth 4 *ra-a2*)) :success))
  :rule-classes nil)

(defthm rx-protected-failures
  (and (rx-example 18 12 16 *ra-a4*) (rx-example 20 11 15 *ra-a3*)
       (ra-pending 11 (ra-before 20 *ra-run*))
       (ra-closed 12 (ra-before 20 *ra-run*))
       (equal (ra-class (nth 4 *ra-a3*)) :error)
       (equal (ra-class (nth 4 *ra-a4*)) :error)
       (equal (nth 4 *ra-a3*) '(:success nil))
       (equal (nth 4 *ra-a4*) '(:success nil))
       (not (rx-schema *ra-q3* '(:success nil :session-id "sid1"))))
  :rule-classes nil)


(defthm rx-local-controls
  (and (rx-valid t *ra-cfg* *ra-late*) (ra-c2 t *ra-late*)
       (not (rx-eligible 0 *ra-a1* 2 (cons '(:tick 2) *ra-wait*)))
       (not (rx-step t *ra-cfg* (list :accept 5 0 *ra-a1* 2) *ra-late*))
       (rx-valid t *ra-cfg* *ra-transport*) (ra-closed 0 *ra-transport*)
       (not (rx-step t *ra-cfg* (list :accept 3 0 *ra-a1* 0) *ra-transport*))
       (rx-valid t *ra-cfg* *ra-lost*) (ra-c2 t *ra-lost*)
       (not (rx-step t *ra-cfg* (list :accept 4 0 *ra-a1* 0) *ra-lost*)))
  :rule-classes nil)


(defthm rx-repeat-delivery
  (and (rx-valid t *ra-cfg* *ra-duplicate*) (ra-c2 t *ra-duplicate*)
       (equal (car (ra-at 5 *ra-duplicate*)) :deliver)
       (equal (car (ra-at 4 *ra-duplicate*)) :accept)
       (not (rx-step t *ra-cfg* (list :accept 5 0 *ra-a1* 0) *ra-duplicate*)))
  :rule-classes nil)

(defthm rx-v1-example
  (let* ((created (car *sp-starts*)) (confirmed (cadr *sp-starts*))
         (accepted (car *sp-once*))
         (final-q (cadr (ra-at 1 *ra-run*)))
         (session-data (nth 4 (cadddr (ra-at 4 *ra-run*))))
         (sign-q (cadr (ra-at 6 *ra-run*))))
    (and (sp-nk-valid *sp-once* *sp-params*)
         (rx-valid t *ra-cfg* *ra-run*) (ra-c2 t *ra-run*)
         (rx-example 4 0 2 *ra-a1*) (rx-example 10 5 7 *ra-a2*)
         (equal (car confirmed) :confirm) (equal (nth 4 confirmed) :ke3-ok)
         (equal (car created) :establish)
         (equal (cadr created) (caddr (car final-q)))
         (equal (nth 4 final-q) :create-session)
         (equal (nth 5 final-q) :ke3)
         (equal (caddr created) (nth 3 session-data))
         (equal (cadddr created) (nth 7 session-data))
         (equal (nth 4 created) (nth 9 session-data))
         (equal (car accepted) :accept)
         (equal (nth 4 sign-q) :sign)
         (equal (cadr accepted) (caddr (car sign-q)))
         (equal (caddr accepted) (nth 3 sign-q))
         (equal (cadddr accepted) (nth 5 sign-q))
         (equal (nth 4 accepted) (list (nth 7 sign-q) (cadr sign-q)))))
  :rule-classes nil)
