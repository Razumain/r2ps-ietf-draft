; P4 P, GOALS 741-752. Use the existing single-flight S384 clients
; including the W7.4b registration adapter. F retains local arguments
; (stage family, stage, prior state, local limit, local send position).
; This immutable descriptor reproduces the exact send and pending state.
; Its creation precedes delivery. No route, reply or verdict occurs in it.
(in-package "ACL2")
(include-book "../../impl/refine/l1ext/client")
(include-book "../sym-c/g4")

(defund cp-pair (f)
  (let ((n (cadr f)) (prior (caddr f)))
    (case (car f)
      (:registration (rx-reg-send n prior (cadddr f)))
      (:opaque (hc-send n prior))
      (:fido2 (hfc-send n prior)))))
(defund cp-native (f reply now)
  (let ((p (wp-at 0 (cp-pair f))))
    (case (car f)
      (:registration (rx-reg-receive p reply now))
      (:opaque (hc-receive p reply now))
      (:fido2 (hfc-receive p reply now)))))
(defund cp-delivery (f reply now)
  (rx-delivery (car f) (cadr f) (caddr f) (cadddr f) reply now))
(defund cp-out (f)
  (list (cons :send (wp-at 1 (cp-pair f)))
        (cons :pending (wp-at 0 (cp-pair f)))))
(defund cp-query (f) (rx-extension-sent (cp-out f)))
(defund cp-until (f) (r4-end (cp-out f)))
(defun cp-pos (f) (nth 4 f))
(defun cp-entry (f) (list :send (cp-query f) (cp-until f)))
(defund cp-resolves (cfg q)
  (implies (eq (nth 2 q) :2fa)
           (equal (cdr (assoc-equal (list (ra-ssk (car q)) (nth 3 q)) cfg))
                  (car q))))
(defthm cp-concrete
  (let ((x (cp-delivery f reply now)) (pair (cp-pair f)))
    (and (iff x (cp-native f reply now))
         (implies x
                  (and (equal (h-get :next x) (cp-native f reply now))
                       (equal (h-get :pending x) (wp-at 0 pair))
                       (equal (h-get :send x) (wp-at 1 pair))
                       (equal (r4-end x) (cp-until f))
                       (equal (rx-extension-sent x) (cp-query f))))))
  :hints (("Goal"
           :in-theory (enable cp-delivery cp-pair cp-native cp-until cp-query cp-out
                              rx-delivery r4-delivery rx-reg-delivery r4-receive r4-send
                              h-get h-map r4-cfg r4-end rx-extension-sent r4-issued r4-sid)))
  :rule-classes nil)

(local (defthm cp-config-transport
  (implies (and (rx-match q a) (cp-resolves cfg q))
           (ra-configured cfg a))
  :hints (("Goal" :in-theory (enable ra-configured rx-match ra-scope cp-resolves)))
  :rule-classes nil))

; Lift from the per-exchange config to a single owner configuration.
; No consistency or validity premise on the delivered response itself.
(defthm cp-native-accept
  (let* ((x (cp-delivery f reply now)) (a (rx-delivered x)) (q (cp-query f)))
    (implies (and x (cp-resolves cfg q))
             (and (rx-match q a) (ra-profile a) (ra-configured cfg a)
                  (equal (car q) *r4-peer*) (rx-request-p q)
                  (equal (nth 5 q) (wp-at 1 (cp-pair f)))
                  (equal (h-get :pending (h-get :pending x)) (cadr f))
                  (not (h-get :pending (cp-native f reply now)))
                  (natp now) (< now (cp-until f)) (r4-iv reply))))
  :hints (("Goal"
           :use (cp-concrete
                 (:instance cp-config-transport (q (cp-query f))
                            (a (rx-delivered (cp-delivery f reply now))))
                 (:instance rx-evidence (kind (car f)) (n (cadr f))
                            (prior (caddr f)) (limit (cadddr f)))
                 (:instance rx-delivery-sent (kind (car f)) (n (cadr f))
                            (prior (caddr f)) (limit (cadddr f)))
                 (:instance rx-accepted-shape (kind (car f)) (n (cadr f))
                            (prior (caddr f)) (limit (cadddr f))))
           :in-theory (enable cp-delivery)))
  :rule-classes nil)
