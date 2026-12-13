;; W7.3. Local draws and OPAQUE / service provider observations for one
;; reproducible script. The receiver obtains the request from bytes.
(in-package "ACL2")
(include-book "client")
(include-book "commit")

(defconst *hd-gen0* (repeat 32 35))
(defconst *hd-gen1* (repeat 32 36))
(defconst *hd-continuation* "continuation-1")
(defconst *hd-slot* (list *ci-client* "opaque"))

(defund hd-init ()
  (declare (xargs :guard t))
  (h-init *ci-context* "sek" #x13 "ssk" 41 *ci-client* "csk" *ci-csk*
          "cak" (ci-a-public :s384 #x1d) "credential0" *hd-gen0* (cons 3 6)))

(defund hd-id (n)
  (declare (xargs :guard t))
  (if (member-equal n '(1 2 3)) "sid-sign" "sid-update"))

(defund hd-provider (n wire)
  (declare (xargs :guard t))
  (let* ((now (hc-time n))
         (run (if (member-equal n '(1 2)) "login-1" "login-2")))
    (case n
      ((1 5) (h-evidence wire now :ke2 run
               (list (cons :sid (hd-id n)) (cons :ke2 (if (equal n 1) '(2) '(6))))))
      ((2 6) (h-evidence wire now :ke3 run
               (list (cons :valid t)
                     (cons :secret (if (equal n 2) *hc-secret1* *hc-secret2*)))))
      (3 (h-evidence wire now :sign (hd-id n)
           (list (cons :result *hc-result*))))
      (7 (h-evidence wire now :offer "change-1"
           (list (cons :independent t) (cons :new-gen *hd-gen1*)
                 (cons :response *hc-offer*) (cons :continuation *hd-continuation*))))
      (8 (h-evidence wire now :record "change-1"
           (list (cons :valid t) (cons :record *hc-record*)
                 (cons :continuation *hd-continuation*))))
      (otherwise nil))))

(defund hd-observe (n wire)
  (declare (xargs :guard t))
  (h-observe *ci-client* (hc-mode n) (and (eq (hc-mode n) :2fa) (hd-id n))
             (hc-iv (+ 20 (nfix n))) (+ 200 (nfix n)) (hd-provider n wire)))

;; Static separation in this run only. Does not claim any entropy.
(defun hd-draws (ns)
  (declare (xargs :guard t))
  (if (atom ns) nil
    (let ((n (car ns)))
      (list* (hc-nonce n) (hc-iv n) (hc-iv (+ 20 (nfix n)))
             (+ 100 (nfix n)) (+ 200 (nfix n)) (hd-draws (cdr ns))))))

(assert-event
 (and (no-duplicatesp-equal (hd-draws '(1 2 3 4 5 6 7 8)))
      (not (equal *hd-gen0* *hd-gen1*))
      (not (equal *hc-secret1* *hc-secret2*))
      (not (equal (hd-id 1) (hd-id 5)))))
