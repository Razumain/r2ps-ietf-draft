;; Whole-history premise and result checks for the same measured rows.
;; Profile statements here are external fixtures. No responder supplies
;; an L1 step, authorized write, success flag or agreement conclusion.
(in-package "ACL2")
(include-book "safety")
(include-book "route-factor-tests")
(include-book "local-tests")
(include-book "fd")

(defun rt-fixture (row)
  (let* ((wire (h-get :wire row)) (now (h-get :now row)) (n (- now 41))
         (cfg (r9-factor-fixture (if (member-equal n '(37 39)) 38 n) wire))
         (roles (nth 3 cfg))
         (roles (cond ((equal n 10)
                       (update-nth 9 (list :opaque :s384 "opaque" *hr-gen*) roles))
                      ((equal n 39)
                       (update-nth 10 (list :direct :a256gcm *rs-sid*
                                  (list :session *ci-context* 1 *ci-client* *rs-sid*)) roles))
                      (t roles)))
         (evidence (list (cons :wire wire) (cons :now now)
                         (cons :provider (h-get :provider (h-get :obs row)))
                         (cons :device :de-pwd-s384)
                         (cons :opaque :opaque-3dh-p384-sha384-argon2id)
                         (cons :webauthn :validated-es384))))
    (list (cons :map (update-nth 3 roles cfg)) (cons :evidence evidence)
          (cons :g (if (member-equal n '(10 32)) 0 1)))))

(defun rt-table (xs table)
  (if (atom xs) table
    (rt-table (cdr xs) (cons (and (eq (caar xs) :rx) (rt-fixture (cadar xs))) table))))

(defun rt-trial (xs clock)
  (let ((table (rt-table xs nil)))
    (and (rt-good xs :c1 clock table)
         (not (rt-violation xs table)))))

(assert-event (rt-trial *r-hd* *r-clock*))
(assert-event (rt-trial *r-fd* *r-clock*))
(assert-event (rt-trial *r-reg* *r-clock*))
(assert-event (rt-trial *rs-signed* *rs-clock*))
