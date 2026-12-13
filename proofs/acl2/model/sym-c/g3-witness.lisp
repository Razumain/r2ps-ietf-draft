; Non-vacuity and negative controls for the projected G3 obligations.
; These are finite component histories, not a byte-level joint run.
(in-package "ACL2")
(include-book "g3-roles")
(include-book "g3-cleanup")
(include-book "../compromise/witness")

(defconst *g3-policy* (list (sp-pub :accepted) (sp-pub :later-error)))
(defconst *g3-replies* (mi-public *sp-once* *ra-run*))
(defconst *g3-known*
  (g3-observer *g3-policy* *cp-s* '(:old) *cp-login* *g3-replies* *sp-once*))

(defthm g3-visible-example
  (and (sp-nk-valid *sp-once* *sp-params*)
       (sp-ordinary "sid1" *sp-once*)
       (ra-valid t *ra-cfg* *ra-run*)
       (g3-outputs *g3-policy*)
       (mi-frame *g3-replies*)
       (member-equal *sp-packet* *g3-known*)
       (member-equal *ra-w1* *g3-known*)
       (member-equal *ra-w2* *g3-known*)
       (member-equal '(:records :ctx :registration) *g3-known*)
       (member-equal '(:oprf-material :ctx) *g3-known*)
       (member-equal (cp-effective *cp-s* :old) *g3-known*)
       (member-equal (sp-pub :later-error) *g3-known*)
       (not (derivable-p (sp-key "sid1") *g3-known*))
       (not (derivable-p (sp-cek "sid1") *g3-known*))
       (not (derivable-p (sp-data "sid1" :d1) *g3-known*))
       (not (derivable-p (ra-input t *ra-a2*) *g3-known*)))
  :rule-classes nil)

; A direct export remains in the view. It breaks the interface
; obligation instead of being silently dropped by the projection.
(defthm g3-export-example
  (let* ((key (sp-key "sid1"))
         (effects (cons key *g3-policy*)))
    (and (not (g3-outputs effects))
         (derivable-p key (g3-observer effects *cp-s* '(:old)
                                       *cp-login* *g3-replies* *sp-once*))))
  :rule-classes nil)

(defthm g3-opaque-example
  (let ((obs (g3-later *g3-policy* *cp-s* '(:old) nil *g3-replies*
                      *sp-once* *cp-b* t *cp-post*)))
    (and (cp-matched *cp-b* *sp-once*)
         (cp-tail-ok *cp-b* *cp-post*)
         (cp-full-disclosure *cp-b* *cp-post*)
         (cp-disclosed *cp-b* obs)
         (member-equal (cp-effective *cp-s* :old) obs)
         (member-equal *sp-packet* obs)
         (member-equal *ra-w2* obs)
         (not (derivable-p (sp-key "sid1") obs))
         (not (derivable-p (sp-cek "sid1") obs))
         (not (derivable-p (sp-data "sid1" :d1) obs))))
  :rule-classes nil)

(defconst *g3-send-erasures*
  '(((:envelope :shared) . 1) ((:envelope :cek) . 2) ((:envelope :ephemeral) . 2)))
(defconst *g3-recv-erasures*
  '(((:envelope :shared) . 3) ((:envelope :cek) . 4)))

(defthm g3-endpoint-example
  (let* ((sender *g3-send-erasures*)
         (recipient *g3-recv-erasures*)
         (key (mi-rkey *ra-a1*))
         (value (dy-opaque :service-data :private))
         (xs (g3-onefa-traffic key :iv :protected '(:ssk :envelope) value nil))
         (obs (g3-onefa-view :response :envelope key recipient sender 5 xs nil)))
    (and (g3-clean :request :envelope sender recipient 5)
         (g3-clean :response :envelope recipient sender 5)
         (not (g3-clean :response :envelope sender recipient 5))
         (not (g3-clean :request :envelope sender nil 5))
         (not (g3-clean :response :envelope recipient sender 4))
         (member-equal '(:ssk :envelope) obs)
         (not (derivable-p key obs))
         (not (derivable-p value obs))
         (derivable-p key
           (g3-onefa-view :response :envelope key recipient sender 4 xs nil))))
  :rule-classes nil)
