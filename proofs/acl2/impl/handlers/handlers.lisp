;; The four-input byte interface. Diagnostics are internal. A protected
;; refusal and a transmission failure are distinct from an early rejection.
(in-package "ACL2")
(include-book "install")

;; Lazy expiry on authenticated access, also callable by a trusted timer.
;; Select the expired task from the run, never from a fresh request's sid.
(defund h-expire (st req now)
  (declare (xargs :guard t))
  (let* ((run (h-pending st req)) (end (h-get :expires run))
         (charged (and (h-login req) (h-opaque req))))
    (if (and run (natp now) (natp end) (<= end now))
        (let ((ledger (and charged (h-account :expire (h-ledger st req) (h-get :params st)))))
          (if (and charged (not ledger)) st
            (h-finish st (h-put :sid (h-get :authority run) req)
                      (list (cons :ledger ledger)
                            (cons :terminal (and (not (h-opaque req)) :expired))))))
      st)))

(defund h-exchange (st req now obs)
  (declare (xargs :guard t))
  (cond ((equal (h-get :svc req) "private") (h-sign st req now obs))
        ((not (h-final req)) (h-start st req now obs))
        ((not (h-login req)) (h-installation st req now obs))
        ((h-opaque req) (h-ke3 st req now obs))
        (t (h-assertion st req now obs))))

(defund h-allowed (st req obs)
  (declare (xargs :guard t))
  (h-policy-commit t t (h-get :svc req) (h-get :mech req) (h-get :phase req)
                   (h-policy-slot st req) obs))

(defund h-decide (st req now obs expected)
  (declare (xargs :guard t))
  (let ((why (h-authority-error st req now (if (eq expected :error) nil expected))))
    (cond (why (h-deny why))
          ((or (eq expected :error) (not (h-allowed st req obs))) (h-refuse))
          (t (h-exchange st req now obs)))))

(defund h-reply-schema (st req body)
  (declare (xargs :guard t))
  (let ((run (h-pending st req)))
    (and (stringp body)
         (not (wp-service-error :response (h-get :mode req) (h-get :svc req)
                                (h-get :mech req) (h-get :phase req) "P-384"
                                (h-get :sid run) (h-get :task run)
                                (r2ps-read-json body))))))

(defund h-reply (st req now obs plan)
  (declare (xargs :guard t))
  (let ((body (h-get :body plan)))
    (cond ((keywordp body) body)
          ((h-reply-schema st req body) (or (h-send st req now obs body) :transmit))
          (t :response))))

(defund h-stage (st req now)
  (declare (xargs :guard t))
  (h-expire (h-insert st req now) req now))

(defund h-process (st req now obs expected)
  (declare (xargs :guard t))
  (let* ((before (h-stage st req now))
         (plan (h-decide before req now obs expected))
         (after (h-commit before req plan)))
    (list after (h-reply st req now obs plan))))

(defund h-handle-as (st wire now obs expected)
  (declare (xargs :guard t))
  (if (not (and (h-state-p st) (natp now))) (list st :input)
    (let ((req (h-read st wire now obs)))
      (if (not (consp req)) (list st req)
        (let ((why (h-replay-error st req now)))
          (if why (list st why)
            (h-process st req now obs expected)))))))

(defund h-handle (st wire now obs)
  (declare (xargs :guard t))
  (h-handle-as st wire now obs nil))

(defund h-opaque-create-evaluate (st wire now obs)
  (declare (xargs :guard t))
  (h-handle-as st wire now obs :ke1))

(defund h-opaque-create-finalize (st wire now obs)
  (declare (xargs :guard t))
  (h-handle-as st wire now obs :ke3))

(defund h-fido-create-challenge (st wire now obs)
  (declare (xargs :guard t))
  (h-handle-as st wire now obs :login-challenge))

(defund h-fido-create-finalize (st wire now obs)
  (declare (xargs :guard t))
  (h-handle-as st wire now obs :assertion))

(defund h-opaque-registration-evaluate (st wire now obs)
  (declare (xargs :guard t))
  (h-handle-as st wire now obs :enroll-offer))

(defund h-opaque-registration-finalize (st wire now obs)
  (declare (xargs :guard t))
  (h-handle-as st wire now obs :enroll-record))

(defund h-fido-registration-challenge (st wire now obs)
  (declare (xargs :guard t))
  (h-handle-as st wire now obs :enroll-challenge))

(defund h-fido-registration-finalize (st wire now obs)
  (declare (xargs :guard t))
  (h-handle-as st wire now obs :enroll-create))

(defund h-opaque-update-evaluate (st wire now obs)
  (declare (xargs :guard t))
  (h-handle-as st wire now obs :update-offer))

(defund h-opaque-update-finalize (st wire now obs)
  (declare (xargs :guard t))
  (h-handle-as st wire now obs :update-record))

(defund h-fido-update-challenge (st wire now obs)
  (declare (xargs :guard t))
  (h-handle-as st wire now obs :update-challenge))

(defund h-fido-update-finalize (st wire now obs)
  (declare (xargs :guard t))
  (h-handle-as st wire now obs :update-create))

(defund h-sign-service (st wire now obs)
  (declare (xargs :guard t))
  (h-handle-as st wire now obs :sign))

(defund h-error-response (st wire now obs)
  (declare (xargs :guard t))
  (h-handle-as st wire now obs :error))
