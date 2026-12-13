; G6 and G3f. Independent non-vacuity theorems with concrete exposures.
(in-package "ACL2")
(include-book "joint")
(include-book "exposure")
(include-book "../response/joint")

; The installation and snapshot precede this V1 login. Internal
; device use by the client releases no device output to the observer.
(defconst *cp-s* '(:ctx :c1 :registration :cak1 (:device-slot) :profile1))
(defconst *cp-b* (cp-binding "sid1" *sp-once*))
(defconst *cp-login*
  (reverse
   (list (list :install *cp-s*)
         (cp-leak *cp-s*)
         '(:depwd-op :device-slot :local :internal)
         '(:traffic :cak1 :ep3 :protected-response)
         (list :login :c1 "sid1" *sp-once*))))

; A service-level link to V1. Only a scoped completion label is public.
; Provisioning, the effective-input interface and C5 are contracts.
(defun cp-login-ok (s e)
  (let* ((c (cadr e)) (sid (caddr e)) (xs (cadddr e))
         (b (cp-binding sid xs)))
    (and (eq (car e) :login) (eq (car s) :ctx)
         (equal c (cadr s)) (equal (cadr b) c)
         (equal (nth 3 b) (caddr s))
         (sp-nk-valid xs *sp-params*) (cp-matched b xs))))

(defthm cp-later-login-example
  (let ((f (cp-joined *cp-s* nil *cp-login* *sp-once*)))
    (and (cp-passive *cp-s* 1 *cp-login* *sp-once*)
         (equal (car (last *cp-login*)) (list :install *cp-s*))
         (cp-snapshot-at *cp-s* 1 (cdr *cp-login*))
         (cp-snapshot-at *cp-s* 1 *cp-login*)
         (cp-login-ok *cp-s* (car *cp-login*))
         (ds-all-ready f f)
         (member-equal (sp-response :c1 :ep3 '(0 :n1)) f)
         (member-equal *sp-packet* f)
         (member-equal '(:oprf-material :ctx) f)
         (member-equal '(:records :ctx :registration) f)
         (not (cp-entitled *cp-s* nil *cp-login*))
         (not (ds-check (cp-effective *cp-s* :local) f))
         (not (ds-check (cp-channel *cp-s* :ep3) f))))
  :rule-classes nil)

; Count obligations by reference, preserving information from before
; disclosure, even after the corresponding permission has ended.
(defconst *cp-ledger*
  (reverse
   (list (list :install *cp-s*)
         '(:depwd-op :device-slot :a :released)
         '(:revoke :device-slot)
         (cp-leak *cp-s*)
         '(:depwd-op :cak1 :a :released)
         '(:depwd-op :cak1 :b :released)
         '(:depwd-op :cak1 :c :denied)
         '(:depwd-op :other :c :released)
         '(:sign-access :c1))))
(defthm cp-ledger-example
  (let* ((prior '(:a :old :old)) (known '(:b :old :a :b))
         (f (cp-frame *cp-s* prior *cp-ledger*)))
    (and (cp-passive *cp-s* 3 *cp-ledger* *sp-once*)
         (cp-joined-supported *cp-s* prior *cp-ledger* *sp-once* known)
         (cp-admitted *cp-ledger*) (cp-snapshot-at *cp-s* 3 *cp-ledger*)
         (cp-supported *cp-s* prior *cp-ledger* known)
         (equal (cp-calls *cp-s* :depwd-op *cp-ledger*) '(:b :a :a))
         (equal (len (cp-entitled *cp-s* prior *cp-ledger*)) 3)
         (not (ds-check (cp-effective *cp-s* :c) f))
         (not (ds-check (cp-channel *cp-s* '(:h2c :a)) f))))
  :rule-classes nil)

; Equal symbolic point and same hardware key across the two interfaces.
(defthm cp-equal-point-example
  (let* ((ops '((:agreement-op :device-slot (:h2c :a) :released)))
         (f (cp-frame *cp-s* nil ops)))
    (and (ds-check (cp-channel *cp-s* '(:h2c :a)) f)
         (not (ds-check (cp-effective *cp-s* :a) f))))
  :rule-classes nil)

; A different experiment from the early passive snapshot above.
(defconst *cp-post*
  (let ((b *cp-b*))
    (reverse
     (list (list :match b) (list :complete b)
           (list :server-final b :constructed) (list :erase-server b)
           (list :client-final b :processed) (list :erase-client b)
           (list :long-term b :client) (list :long-term b :server)
           (list :db-leak b)))))

(defthm cp-later-exposure-example
  (let ((f (cp-extended *sp-once* *cp-b* t *cp-post*)))
    (and (sp-nk-valid *sp-once* *sp-params*)
         (cp-matched *cp-b* *sp-once*)
         (cp-tail-ok *cp-b* *cp-post*)
         (cp-full-disclosure *cp-b* *cp-post*)
         (cp-disclosed *cp-b* f)
         (cp-erasure-chain :client *cp-b* *cp-post*)
         (cp-erasure-chain :server *cp-b* *cp-post*)
         (ds-all-ready f f)
         (not (ds-check (sp-key "sid1") f))
         (not (ds-check (cp-message-key "sid1" :request) f))
         (not (ds-check (cp-message-key "sid1" :response) f))
         (not (ds-check (sp-data "sid1" :d1) f))))
  :rule-classes nil)
