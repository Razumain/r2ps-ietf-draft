; G3f L212-214 and L724-729. Finite projections of effective Erase
; indices by binding and material at each endpoint. The adapter supplies
; distinct endpoint evidence, lossless alias accounting and matching.
; The transient shared-secret entry covers every derivation intermediate.
(in-package "ACL2")
(include-book "g3-observer")

(defun g3-cleared (b material erased exposure)
  (let ((i (cdr (assoc-equal (list b material) erased))))
    (and (natp i) (natp exposure) (< i exposure))))

(defun g3-endpoint (b erased exposure)
  (and (g3-cleared b :shared erased exposure)
       (g3-cleared b :cek erased exposure)))

(defun g3-clean (dir b client server exposure)
  (and (member-eq dir '(:request :response))
       (g3-endpoint b client exposure)
       (g3-endpoint b server exposure)
       (g3-cleared b :ephemeral (if (eq dir :request) client server)
                   exposure)))

; Both parties remove their own shared material and CEK. Only the
; sender must remove a fresh private key. The recipient retains the
; protected static key, which this branch never treats as erased.
(defthm g3-asymmetric
  (implies (g3-clean dir b client server exposure)
           (and (g3-endpoint b client exposure)
                (g3-endpoint b server exposure)
                (implies (eq dir :request)
                         (g3-cleared b :ephemeral client exposure))
                (implies (eq dir :response)
                         (g3-cleared b :ephemeral server exposure))))
  :rule-classes nil)

; A conservative envelope for the observer. Expose the sender signing
; authority, and even grant the entire CEK if transient cleanup fails.
; Only the sender signing exposure branch is claimed. In particular
; A6 cannot recover confidentiality of knowledge disclosed previously.
(defun g3-onefa-output (dir b key client server exposure)
  (cons (if (eq dir :request) (list :csk b) (list :ssk b))
        (if (g3-clean dir b client server exposure) nil (list key))))

(defun g3-onefa-view (dir b key client server exposure xs tr)
  (g3-frame (append (g3-onefa-output dir b key client server exposure) xs) tr))

(in-theory (disable g3-clean g3-endpoint g3-cleared g3-frame g3-extra
                    g3-outputs mi-frame sp-shapes sp-frame ds-check derivable-p))

(defthm g3-onefa-remnant
  (implies (not (g3-clean dir b client server exposure))
           (derivable-p key (g3-onefa-view dir b key client server exposure xs tr)))
  :hints (("Goal" :use ((:instance mi-observed (x key)
                          (f (g3-onefa-view dir b key client server exposure xs tr))))
           :in-theory (enable g3-frame)))
  :rule-classes nil)

(defthm g3-clean-output
  (implies (g3-clean dir b client server exposure)
           (g3-outputs (g3-onefa-output dir b key client server exposure)))
  :hints (("Goal" :in-theory (enable g3-outputs g3-output dy-old ds-op))))

(defthm g3-channel-atom
  (implies (and (g3-outputs xs) (sp-shapes tr)
                (member-eq (car x) '(:ecdh-es :opaque)))
           (not (derivable-p x (g3-frame xs tr))))
  :hints (("Goal" :use (g3-exact (:instance g3-hidden-wrap (k x)))
           :in-theory (enable mi-protected-key dy-old ds-op)))
  :rule-classes nil)

; The actual protected box and earlier traffic occur in the frame.
; The abstract key references, signer, service term and direction are
; supplied by honest matching at the ideal ECDH-ES and JWS interfaces.
; A public metadata slot is never used for a private term.
(defun g3-onefa-traffic (key iv header signer value xs)
  (cons (dy-seal key iv header (dy-sign signer value)) xs))

(defthm g3-onefa-published
  (implies (and (eq (car key) :ecdh-es)
                (member-eq (car signer) '(:csk :ssk))
                (eq (car value) :opaque) (g3-outputs xs))
           (g3-outputs (g3-onefa-traffic key iv header signer value xs)))
  :hints (("Goal" :in-theory (enable g3-outputs g3-output mi-entry
                                      mi-protected-key dy-old ds-op dy-seal dy-sign))))

(defthm g3-onefa
  (implies (and (eq (car key) :ecdh-es)
                (member-eq (car signer) '(:csk :ssk))
                (eq (car value) :opaque) (g3-outputs xs) (sp-shapes tr))
           (let ((f (g3-frame (g3-onefa-traffic key iv header signer value xs) tr)))
             (and (not (derivable-p key f)) (not (derivable-p value f)))))
  :hints (("Goal" :use ((:instance g3-channel-atom (x key)
                          (xs (g3-onefa-traffic key iv header signer value xs)))
                         (:instance g3-channel-atom (x value)
                          (xs (g3-onefa-traffic key iv header signer value xs))))
           :in-theory (disable g3-onefa-traffic)))
  :rule-classes nil)

(defthm g3-onefa-later
  (let ((signer (if (eq dir :request) (list :csk b) (list :ssk b))))
    (implies (and (g3-clean dir b client server exposure)
                  (eq (car key) :ecdh-es) (eq (car value) :opaque)
                  (g3-outputs xs) (sp-shapes tr))
             (let* ((traffic (g3-onefa-traffic key iv header signer value xs))
                    (obs (g3-onefa-view dir b key client server exposure traffic tr)))
               (and (member-equal signer obs)
                    (not (derivable-p key obs))
                    (not (derivable-p value obs))))))
  :hints (("Goal"
           :use ((:instance g3-channel-atom (x key)
                  (xs (append (g3-onefa-output dir b key client server exposure)
                              (g3-onefa-traffic key iv header
                                (if (eq dir :request) (list :csk b) (list :ssk b)) value xs))))
                 (:instance g3-channel-atom (x value)
                  (xs (append (g3-onefa-output dir b key client server exposure)
                              (g3-onefa-traffic key iv header
                                (if (eq dir :request) (list :csk b) (list :ssk b)) value xs))))
                 g3-clean-output)
           :in-theory (e/d (g3-frame g3-outputs g3-output dy-old ds-op)
                           (g3-onefa-traffic))))
  :rule-classes nil)
