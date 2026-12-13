;; A second, order-preserving causal projection for one protected
;; dispatch. Rename this honest principal to :c1. Drop unrelated traffic,
;; compress logical time and retain the actual nonces, sid, signing input,
;; challenge and IV. No enabledness or trace predicates in the inputs.
(in-package "ACL2")
(include-book "cut")

(defun rx-opaque (sid n ep reply)
  (list (list :establish :c1 sid :sign 10 '(:success 0 1 t))
        (list :confirm :c1 1 (list 0 n) :ke3-ok)
        (list :response :c1 (list :response reply) (list 0 n))
        '(:account :c1 (:release 0 1 t))
        '(:account :c1 (:evaluate-request 0 1 t))
        (list :request :c1 (list :request ep) (list 0 n))))

(defun rx-fido (sid n m ch)
  (list (fi-finish-example :c1 ch 0 (list 1 m) sid (fi-uv :c1 ch))
        (fi-start-example :c1 ch 0 (list 0 n))))

(defun rx-arrive (sid d nonce iv)
  (list :accept :c1 sid d (list 2 nonce) iv
        (sp-box :c1 sid d (list 2 nonce) iv)))

(defun rx-sent (sid d nonce iv tr)
  (list* (list :received (sp-box :c1 sid d (list 2 nonce) iv))
         (list :send :c1 sid d (list 2 nonce) iv) tr))

(defun rx-ids (sid n m nonce)
  (and (stringp sid) (not (equal sid ""))
       n m nonce (not (equal n m)) (not (equal n nonce)) (not (equal m nonce))))

(local (in-theory (disable sp-box sp-data sp-input sp-sig sp-key sp-rsig
                           sp-first sp-response sp-hash sp-cap sp-cak sp-cek)))

(defthm rx-opaque-prefix
  (implies (and (stringp sid) (not (equal sid "")) n)
           (sp-trace-p (rx-opaque sid n ep reply)))
  :hints (("Goal" :in-theory (enable sp-trace-p sp-step-p sp-create-ok sp-phase
                sp-current sp-new sp-hits sp-rid sp-record sp-unused-epk sp-shape
                sp-dispatch sp-handler sp-required sp-account-step sp-insertion)))
  :rule-classes nil)

(defthm rx-fido-prefix
  (implies (and (stringp sid) (not (equal sid "")) n m ch (not (equal n m)))
           (fi-valid (rx-fido sid n m ch)))
  :hints (("Goal" :in-theory (e/d
             (fi-valid fi-step fi-issue-ok fi-bound fi-finish-ok fi-matches fi-created
              fi-authenticated fi-ch fi-run fi-outer-ok sp-dispatch sp-required
              sp-handler fi-token-ok fi-ka-ok sp-new sp-current sp-hits sp-rid
              sp-insertion sp-record fi-cache fi-cache-event fi-slot fi-log fi-state
              fi-deadline fi-op fi-start-example fi-finish-example)
             (fi-assertion fi-uv fi-ka fi-token fi-outer))))
  :rule-classes nil)

(local
 (defthm rx-box-visible
   (ds-check (sp-box :c1 sid d (list 2 nonce) iv)
             (sp-frame (rx-sent sid d nonce iv tr)))
   :hints (("Goal" :expand ((ds-check (sp-box :c1 sid d (list 2 nonce) iv)
                                      (sp-frame (rx-sent sid d nonce iv tr))))
            :in-theory (e/d (sp-frame sp-view sp-views ds-check) (sp-lost))))))

(local
 (defthm rx-available
   (implies (and (sp-live :c1 sid (rx-sent sid d nonce iv tr))
                 (sp-new :c1 (list 2 nonce) (rx-sent sid d nonce iv tr)))
            (sp-accept-ok (rx-arrive sid d nonce iv) (rx-sent sid d nonce iv tr)))
   :hints (("Goal" :use rx-box-visible :in-theory (e/d (sp-accept-ok sp-verify sp-receive sp-dispatch
                                     sp-required sp-handler)
                                     (rx-box-visible sp-frame sp-live sp-new ds-check))))))

(local (in-theory (enable sp-live sp-new sp-hits sp-current sp-rid sp-record
                          sp-insertion sp-unused-iv sp-shape sp-protected sp-target)))
(local (in-theory (disable sp-frame ds-check sp-accept-ok)))

(defthm rx-opaque-receipt
  (let* ((e (rx-arrive sid d nonce iv))
         (prior (rx-opaque sid n ep reply))
         (tr (rx-sent sid d nonce iv prior)))
    (implies (rx-ids sid n m nonce)
             (and (sp-step-p e tr) (sp-trace-p tr) (sp-target e tr))))
  :hints (("Goal" :use (rx-opaque-prefix
                  (:instance rx-available (tr (rx-opaque sid n ep reply))))
           :in-theory (e/d (sp-step-p) (rx-available sp-trace-p))
           :expand ((:free (a b) (sp-trace-p (cons a b))))))
  :rule-classes nil)

(defthm rx-fido-receipt
  (let* ((e (rx-arrive sid d nonce iv))
         (prior (rx-fido sid n m ch))
         (tr (rx-sent sid d nonce iv prior)))
    (implies (and (rx-ids sid n m nonce) ch)
             (and (fi-step e tr) (fi-valid tr) (sp-target e tr)
                  (fi-created (car (sp-record sid tr))))))
  :hints (("Goal" :use (rx-fido-prefix
                        (:instance rx-available (tr (rx-fido sid n m ch))))
           :in-theory (e/d (fi-step fi-spike-step sp-step-p fi-created fi-authenticated
                               fi-start-example fi-finish-example fi-cache fi-cache-event)
                            (fi-valid rx-available fi-assertion fi-uv fi-ka fi-token fi-outer))
           :expand ((:free (a b) (fi-valid (cons a b))))))
  :rule-classes nil)
