; W4.1 V1 non-vacuity. Both opaque and FIDO2 run for the same client.
; All values are symbolic labels. No cryptographic bytes are involved.
(in-package "ACL2")
(include-book "server")
(include-book "../opa-parallel")
(include-book "../../spike/end-to-end")

(defun fi-start-example (c ch i n)
  (list :fi-issue c ch i i (fi-token c ch i) n
        (fi-outer c :challenge :fido n)))
(defun fi-finish-example (c ch i n sid auth)
  (let* ((tok (fi-token c ch i)) (a (fi-assertion c ch auth))
         (proof (fi-outer c :finalize (list tok a) n)))
    (list (if sid :establish :fi-decline) c sid
          (and sid :sign) (and sid 100)
          (list :fido ch i i tok a (and sid (fi-ka c ch i sid)) n proof))))

(defconst *fi-open*
  (reverse
   (list '(:request :c1 :ep1 (0 :opa))
         (fi-start-example :c1 :ch1 1 '(1 :begin))
         '(:account :c1 (:evaluate-request 0 1 t))
         '(:account :c1 (:release 0 1 t))
         (fi-finish-example :c1 :ch1 1 '(4 :finish) "fid" (fi-uv :c1 :ch1))
         '(:response :c1 :ep2 (0 :opa))
         '(:confirm :c1 1 (0 :opa) :ke3-ok)
         '(:establish :c1 "opa" :sign 100 (:success 0 1 t)))))
(defconst *fi-box* (sp-box :c1 "fid" :doc '(8 :service) :iv1))
(defconst *fi-receipt*
  (list* (list :received *fi-box*)
         '(:send :c1 "fid" :doc (8 :service) :iv1) *fi-open*))
(defconst *fi-accept*
  (list :accept :c1 "fid" :doc '(8 :service) :iv1 *fi-box*))
(defconst *fi-run* (cons *fi-accept* *fi-receipt*))

(defthm fi-honest-nonvacuity
  (and (fi-nk-valid *fi-run* '(2 . 4))
       (fi-valid *fi-receipt*) (fi-step *fi-accept* *fi-receipt*)
       (equal (car *fi-accept*) :accept)
       (fi-created (car (sp-record "fid" *fi-receipt*)))
       (fi-chain :c1 "fid" *fi-receipt*)
       (sp-live :c1 "opa" *fi-receipt*)
       (equal (car (nth 5 (car (sp-record "opa" *fi-receipt*)))) :success)
       (equal (fi-auth-count :ch1 *fi-run*) 1)
       (equal (fi-session-count :ch1 *fi-run*) 1)
       (equal (fi-state :ch1 (fi-log *fi-run*)) :consumed)
       (equal (sp-hits (sp-rid :c1 '(8 :service)) 10 (fi-cache *fi-run*)) 1))
  :rule-classes nil)

; A declined admission still consumes. The next run uses a distinct
; fresh name and the separate scoped local-authorization contract.
(defconst *fi-denied*
  (list (fi-finish-example :c2 :ch2 0 '(1 :n2) nil (fi-uv :c2 :ch2))
        (fi-start-example :c2 :ch2 0 '(0 :n1))))
(defconst *fi-next*
  (list* (fi-finish-example :c2 :ch3 2 '(3 :n4) "other"
                            (fi-scoped :c2 :ch3 100 101 105))
         (fi-start-example :c2 :ch3 2 '(2 :n3)) *fi-denied*))
(defthm fi-declined-and-scoped
  (and (fi-valid *fi-next*)
       (fi-authenticated (car *fi-next*))
       (sp-occurs *fi-denied* (cdr *fi-next*))
       (fi-authenticated (car *fi-denied*))
       (equal (fi-state :ch2 (fi-log *fi-next*)) :consumed)
       (equal (fi-auth-count :ch2 *fi-next*) 1)
       (equal (fi-session-count :ch2 *fi-next*) 0)
       (equal (fi-session-count :ch3 *fi-next*) 1)
       (not (fi-slot :c2 *fi-next*)))
  :rule-classes nil)

(defconst *fi-active* (list (fi-start-example :c1 :ch4 0 '(0 :n1))))
(defconst *fi-failed*
  (cons (list :fi-fail :c1 :ch4 0 (fi-token :c1 :ch4 0) '(1 :n2)
              (fi-outer :c1 :finalize (list (fi-token :c1 :ch4 0) nil) '(1 :n2))
              nil) *fi-active*))
(defconst *fi-cancelled* (cons '(:fi-cancel :c1 :ch4 0) *fi-active*))
(defconst *fi-expired*
  (cons '(:fi-expire :c1 :ch4 0)
        (append (make-list 9 :initial-element '(:received :idle)) *fi-active*)))
(defthm fi-terminal-controls
  (and (fi-valid *fi-failed*) (fi-valid *fi-cancelled*) (fi-valid *fi-expired*)
       (equal (fi-state :ch4 (fi-log *fi-failed*)) :invalid)
       (equal (fi-state :ch4 (fi-log *fi-cancelled*)) :cancelled)
       (equal (fi-state :ch4 (fi-log *fi-expired*)) :expired)
       (not (fi-slot :c1 *fi-expired*))
       (equal (fi-auth-count :ch4 *fi-failed*) 0))
  :rule-classes nil)

(defthm fi-opaque-compatibility
  (and (fi-nk-valid *sp-twice* *sp-params*)
       (fi-nk-valid *sp-insider* *sp-params*))
  :rule-classes nil)
