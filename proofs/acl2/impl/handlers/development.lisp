;; W7.3. End-to-end development run, including the policy attachments.
;; Run once in assert-event. Only the server post-state and the client's
;; validated next state feed the next exchange.
(in-package "ACL2")
(include-book "development-state")
(include-book "handlers")

;; During a login the replay must be rejected before another charge.
;; A closed sign/update session has no CEK with which to open a replay.
(defund hd-retry (n post wire now obs)
  (declare (xargs :guard t))
  (if (member-equal n '(1 3 8))
      (equal (h-handle post wire now obs)
             (list post (if (equal n 1) :replay :session-binding)))
    t))

;; E4. In a separate branch the final request is exactly the same.
;; With no usable reply IV, the credential write survives. A repeat
;; cannot recover a concluding reply or cause a second installation.
(defund hd-lost (st post wire pending now obs)
  (declare (xargs :guard t))
  (let* ((out (h-handle st wire now (h-put :iv nil obs)))
         (after (wp-at 0 out)) (reply (wp-at 1 out)))
    (and (eq reply :transmit) (equal post after) (hd-installed after)
         (not (hc-receive pending reply now))
         (hd-retry 8 after wire now obs))))

;; A live local pending record, not a server event, supplies the
;; expected response. Even an authentic packet has no effect after
;; the deadline, or after the pending record has been consumed.
(defund hd-accepted (pending client reply now)
  (declare (xargs :guard t))
  (and (stringp reply) client
       (not (hc-receive pending reply (h-get :deadline pending)))
       (not (hc-receive client reply now))))

(defund hd-step (n st prior)
  (declare (xargs :guard t))
  (let* ((send (hc-send n prior)) (pending (wp-at 0 send)) (wire (wp-at 1 send))
         (now (hc-time n)) (obs (hd-observe n wire))
         (out (h-handle st wire now obs)) (post (wp-at 0 out)) (reply (wp-at 1 out))
         (client (hc-receive pending reply now)))
    (cond
     ((not (and (stringp wire) (equal (h-get :pending pending) n))) (list :send n))
     ((equal n 4)
      (if (and (eq reply :mode) (not client) (hd-post 4 post nil)
               (equal (h-drop :replay post) (h-drop :replay st)))
          (list :ok post nil)
        (list :wrong-mode n (and (keywordp reply) reply))))
     ((not (hd-accepted pending client reply now)) (list :reply n (and (keywordp reply) reply)))
     ((not (hd-post n post client)) (list :post n))
     ;; A valid W7.1 reply for a different nonce is not this pending reply.
     ((and (equal n 1) (hc-receive pending *ci-wr* now)) (list :crossed n))
     ((not (hd-retry n post wire now obs)) (list :repeat n))
     ((and (equal n 8) (not (hd-lost st post wire pending now obs))) (list :lost n))
     (t (list :ok post client)))))

(defun hd-run (script st prior)
  (declare (xargs :guard t))
  (if (atom script) :done
    (let* ((n (car script)) (out (hd-step n st (if (equal n 4) nil prior))))
      (if (eq (wp-at 0 out) :ok)
          (hd-run (cdr script) (wp-at 1 out) (wp-at 2 out))
        out))))

(defund hd-check ()
  (declare (xargs :guard t))
  (hd-run '(1 2 3 4 5 6 7 8) (hd-init) nil))

(assert-event
 (let ((result (hd-check)))
   (prog2$ (cw "W7.3 development run ~x0~%" result) (eq result :done))))
