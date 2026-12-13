;; W7.4b. Recompute real W7.3 send, service and client steps for
;; every successful stage. Also take the two independent FIDO2 refusal
;; continuations from the state just after the login challenge.
(in-package "ACL2")
(include-book "transfer")
(include-book "legacy")
(include-book "../../handlers/development")
(include-book "../../handlers/fido-development")

(defund rx-test-local (x)
  (declare (xargs :guard t))
  (let ((tr (ec-call (rx-local-history x))) (e (ec-call (rx-accept x nil)))
        (cfg (r4-config (r4-sid x))))
    (and (ec-call (rx-valid t cfg tr))
         (ec-call (rx-step t cfg e tr))
         (ec-call (rx-local-result t cfg e tr))
         (ec-call (ra-closed 0 (cons e tr)))
         (not (h-get :pending (h-get :next x))))))

(defund rx-test-origin (row x)
  (declare (xargs :guard t))
  (let ((tr (ec-call (rx-linked row x)))
        (e (ec-call (rx-accept x (r4-iv (h-get :reply row)))))
        (cfg (r4-config (r4-sid x))))
    (and (ec-call (rx-valid t cfg tr))
         (ec-call (rx-step t cfg e tr))
         (ec-call (rx-local-result t cfg e tr))
         (ec-call (ra-closed 0 (cons e tr)))
         (ec-call (rx-peer-result cfg e tr))
         (ec-call (ra-same-request e tr))
         (equal (ec-call (rx-server-answer row)) (ec-call (rx-delivered x)))
         (equal (r4-data (h-get :inner x))
                (r2ps-read-json (h-get :body (h-get :plan row)))))))

;; Check the extension on exact data. Replacing a successful login's
;; task or dropping the payload must not satisfy the grammar.
(defund rx-test-data (x)
  (let* ((a (rx-delivered x)) (q (rx-extension-sent x)) (cfg (r4-cfg x))
         (d (r4-data (h-get :inner x))))
    (and (not (rx-old q))
         (not (ra-request-p q))
         (equal (rx-body (nth 4 a)) d)
         (equal (nth 5 q) (h-get :send x))
         (equal (cadr a) (wp-echo cfg))
         (not (rx-schema q (rx-data '(:object (("success" . :true))))))
         (implies (and (not (equal d *wp-failure*))
                       (rx-confirming (wp-svc cfg) (wp-phase cfg)))
                  (not (rx-schema (update-nth 13 "wrong-task" q) (nth 4 a)))))))

(defund rx-test-check (row x)
  (declare (xargs :guard t))
  (cond ((not x) :delivery)
        ((not (r4-server row)) :server)
        ((not (r4-scope row x)) :scope)
        ((not (r4-c2 row x)) :segments)
        ((not (r4-c1 row x)) :binding)
        ((not (ec-call (rx-request-binding row x))) :request-binding)
        ((not (ec-call (rx-test-data x))) :data)
        ((not (rx-test-local x)) :local)
        ((not (rx-test-origin row x)) :origin)
        ((equal (r4-data (h-get :inner x)) *wp-failure*) :refusal)
        (t :success)))

(defund rx-test-step (kind n st prior)
  (declare (xargs :guard t :guard-hints (("Goal" :in-theory (enable hc-time)))))
  (let* ((now (hc-time n)) (limit (+ 30 now))
         (wire (wp-at 1 (if (eq kind :registration) (ec-call (rx-reg-send n prior limit))
                          (r4-send (eq kind :fido2) n prior))))
         (obs (case kind
                (:registration (hr-obs n wire))
                (:fido2 (h-observe *ci-client* (if (hfc-direct n) :2fa :1fa)
                                   (and (hfc-direct n) (h-get :sid prior))
                                   (hc-iv (+ 20 (nfix n)))
                                   (and (not (hfc-direct n)) (+ 200 (nfix n)))
                                   (hfd-provider n wire)))
                (otherwise (hd-observe n wire))))
         (row (r-step st wire now obs)) (reply (h-get :reply row))
         (x (ec-call (rx-delivery kind n prior limit reply now))))
    (list (rx-test-check row x) (h-get :post row) (h-get :next x))))

(defun rx-test-path (kind stages st prior)
  (declare (xargs :guard t))
  (if (atom stages) nil
    (let* ((n (car stages)) (out (rx-test-step kind n st prior))
           (post (wp-at 1 out)) (next (wp-at 2 out)))
      (cons (wp-at 0 out)
            (append (if (and (eq kind :fido2) (equal n 33))
                        (list (wp-at 0 (rx-test-step kind 35 post next))
                              (wp-at 0 (rx-test-step kind 36 post next)))
                      nil)
                    (rx-test-path kind (cdr stages) post next))))))

(assert-event
 (let ((results (rx-test-path :opaque '(1 2 3) (hd-init) nil)))
   (prog2$ (cw "Extended G4a/b OPAQUE login and private 1 2 3 ~x0~%" results)
           (equal results '(:success :success :success)))))

(assert-event
 (let ((results (rx-test-path :opaque '(5 6 7 8) (hd-init) nil)))
   (prog2$ (cw "Extended G4a/b OPAQUE login and update 5 6 7 8 ~x0~%" results)
           (equal results '(:success :success :success :success)))))

(assert-event
 (let ((results (rx-test-path :registration '(9 10) (hr-start) nil)))
   (prog2$ (cw "Extended G4a/b OPAQUE enrollment 9 10 ~x0~%" results)
           (equal results '(:success :success)))))

(assert-event
 (let ((results (rx-test-path :fido2 '(31 32 33 34 37 38) (hfd-init) nil)))
   (prog2$ (cw "Extended G4a/b FIDO2 31 32 33 [35 36] 34 37 38 ~x0~%" results)
           (equal results '(:success :success :success :refusal :refusal
                            :success :success :success)))))
