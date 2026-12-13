;; Locate the concrete suffixes used in a one-dispatch projection.
(in-package "ACL2")
(include-book "activation")

(defun rx-older (x xs)
  (if (atom xs) nil
    (if (equal x (car xs)) (cdr xs) (rx-older x (cdr xs)))))

(defthm rx-suffix
  (implies (and (r-concrete initial xs) (member-equal x xs))
           (and (r-concrete initial (cons x (rx-older x xs)))
                (< (len (rx-older x xs)) (len xs))))
  :hints (("Goal" :induct (rx-older x xs) :in-theory (disable r-last-state)))
  :rule-classes nil)

(defun rx-sid (row) (h-get :sid (h-get :req row)))
(defun rx-completion (row xs)
  (rh-source (rx-sid row) (rh-session row) xs))
(defun rx-previous (row xs)
  (rx-older (list :rx (rx-completion row xs)) xs))
(defun rx-issue (row xs)
  (rx-begin (rx-completion row xs) (rx-previous row xs)))

(defthm rx-real-chain
  (let* ((final (rx-completion row xs)) (first (rx-issue row xs))
         (run (rx-run final)) (previous (rx-previous row xs)))
    (implies (and (r-concrete initial (cons (list :rx row) xs)) (r9-changed row))
             (and (member-equal (list :rx final) xs)
                  (member-equal (list :rx first) previous)
                  (< (len previous) (len xs))
                  (r-real final) (r-real first)
                  (rx-first (h-run-key (h-get :req final)) run first)
                  (rh-completed final)
                  (rh-admitted (rx-sid row) (rh-session row) final))))
  :hints (("Goal" :use (rh-byte-g1b
                    (:instance rx-suffix (x (list :rx (rx-completion row xs))))
                    (:instance rx-opening (row (rx-completion row xs))
                              (xs (rx-previous row xs))))
           :in-theory (disable rx-run rx-older rh-admitted rh-source
                               r-last-state rx-begin rx-first)))
  :rule-classes nil)

(defun rx-emission (mech client row xs)
  (if (atom xs) nil
    (if (and (eq (caar xs) :emit) (r-sign-row mech client (cadar xs))
             (equal (r-label (cadar xs)) (r-label row)))
        (cadar xs)
      (rx-emission mech client row (cdr xs)))))

(defthm rx-earlier
  (let ((sender (rx-emission mech client row xs)))
    (implies (and (r-concrete initial xs) (r-earlier mech client row xs))
             (and (member-equal (list :emit sender) xs)
                  (r-real sender) (r-sign-row mech client sender)
                  (equal (r-label sender) (r-label row)))))
  :hints (("Goal" :induct (rx-emission mech client row xs)
           :in-theory (disable r-last-state r-sign-row)))
  :rule-classes nil)

(defun rx-actor (row) (h-get :client (h-get :req row)))
(defun rx-mech (row) (h-get :mech (rh-session row)))
(defun rx-sender (row xs)
  (rx-emission (rx-mech row) (rx-actor row) row xs))

(defun rx-crypto (row xs c clock)
  (let ((tr (r-accept-prefix (rx-mech row) (rx-actor row) c clock row xs)))
    (and (sp-protected c tr) (r-envelope (r-request :accept c row clock) tr))))

(defthm rx-real-sender
  (let ((sender (rx-sender row xs)))
    (implies (and (r-concrete initial (cons (list :rx row) xs))
                  (r9-changed row) (rx-crypto row xs c clock))
             (and (member-equal (list :emit sender) xs)
                  (r-real sender) (r-sign-row (rx-mech row) (rx-actor row) sender)
                  (equal (r-label sender) (r-label row)))))
  :hints (("Goal" :use (r-dispatch-agreement
                    (:instance rx-earlier (mech (rx-mech row)) (client (rx-actor row))))
           :in-theory (e/d (rh-session)
              (r-sign-row rx-emission r-earlier r-last-state sp-protected r-envelope
               r-accept-prefix))))
  :rule-classes nil)
