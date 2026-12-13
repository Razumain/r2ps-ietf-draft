;; Re-run the W7.3 scripts and retain the independent send and receive
;; records. Test values only. A replay has no second honest emission.
(in-package "ACL2")
(include-book "simulation")
(include-book "../handlers/development")
(include-book "../handlers/fido-development")
(include-book "../handlers/registration-tests")

(defun r-append-step (row xs)
  (list* (list :rx row) (list :emit row) xs))

(defun r-hd-loop (ns st prior xs)
  (if (atom ns) xs
    (let* ((n (car ns)) (send (hc-send n (if (equal n 4) nil prior)))
           (wire (wp-at 1 send)) (now (hc-time n)) (obs (hd-observe n wire))
           (row (r-step st wire now obs)) (post (h-get :post row))
           (client (hc-receive (wp-at 0 send) (h-get :reply row) now))
           (acc (r-append-step row xs))
           (acc (if (member-equal n '(1 3 8))
                    (cons (list :rx (r-step post wire now obs)) acc)
                  acc)))
      (r-hd-loop (cdr ns) post client acc))))

(defun r-hd ()
  (r-hd-loop '(1 2 3 4 5 6 7 8) (hd-init) nil nil))

(defun r-fd-obs (n client wire)
  (h-observe *ci-client* (if (hfc-direct n) :2fa :1fa)
             (and (hfc-direct n) (h-get :sid client))
             (hc-iv (+ 20 (nfix n))) (and (not (hfc-direct n)) (+ 200 (nfix n)))
             (hfd-provider n wire)))

(defun r-fd-loop (ns st prior xs)
  (if (atom ns) xs
    (let* ((n (car ns)) (send (hfc-send n prior)) (wire (wp-at 1 send))
           (row (r-step st wire (hc-time n) (r-fd-obs n prior wire)))
           (next (hfc-receive (wp-at 0 send) (h-get :reply row) (hc-time n))))
      (r-fd-loop (cdr ns) (h-get :post row) next (r-append-step row xs)))))

(defun r-fd ()
  (r-fd-loop '(31 32 33 34 37 38) (hfd-init) nil nil))

(defun r-reg ()
  (let* ((one (r-step (hr-start) *hr-first* (hc-time 9) (hr-obs 9 *hr-first*)))
         (cont (wp-get "continuation" (hr-response 9 (h-get :reply one))))
         (wire (hr-wire 10 cont))
         (two (r-step (h-get :post one) wire (hc-time 10) (hr-obs 10 wire))))
    (r-append-step two (r-append-step one nil))))

;; Separate the executable run of the attached functions from the logic
;; of the fixed, computed observations. No constraint is made definitional.
(defmacro r-freeze (name expr)
  `(make-event
    (value (list 'defconst ',name (list 'quote ,expr)))))

(defconst *r-clock* '((42 . 0) (43 . 4) (44 . 6) (46 . 9) (47 . 13)
                       (74 . 0) (75 . 1) (76 . 1) (77 . 1)))
(defun r-view (mech xs)
  (r-alpha mech *ci-client* :c1 *r-clock* xs))

(defun r-check (mech xs)
  (r-coupled mech *ci-client* :c1 *r-clock* xs))
