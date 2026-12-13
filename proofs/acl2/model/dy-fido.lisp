; W4.7 interface for the FIDO2 contract shapes at 02818ae.
; No dependency on an unmerged book. The local authorization in field
; nine never enters the public assertion, even when it is scoped.
(in-package "ACL2")
(include-book "dy-rules")
(defun dy-fi-token (token)
  (dy-seal (dy-opaque :server-key (cadr token)) :ideal :challenge-state
           (dy-row (dy-public-label (car (caddr token)))
                   (dy-opaque :protected-state (cdr (caddr token))))))
(defun dy-fi-signed (sig)
  (dy-sign (dy-opaque :credential-sign (cadr sig))
           (dy-row (dy-public-label (caddr sig))
                   (dy-hash :sha256 (dy-public-label (cdr (cadddr sig)))))))
(defun dy-fi-assertion (a)
  (dy-row (dy-public-label (list (nth 1 a) (nth 2 a) (nth 3 a) (nth 4 a)
                                 (nth 5 a) (nth 6 a) (nth 7 a)))
          (dy-fi-signed (nth 8 a))))
(defun dy-fi-points (ka)
  (dy-row (dy-public-label (nth 6 ka)) (dy-public-label (nth 7 ka))))
(defun dy-fi-cek (ka suite nonce info)
  (dy-hkdf suite :fido-session (dy-opaque :agreement-result ka) nonce info))
(defthm dy-fi-private-field
  (equal (dy-fi-assertion (update-nth 9 evidence a)) (dy-fi-assertion a))
  :hints (("Goal" :in-theory (disable dy-fi-signed))))
(defthm dy-fi-read
  (implies (derivable-p (dy-fi-assertion a) f)
           (derivable-p (caddr (dy-fi-signed (nth 8 a))) f))
  :hints (("Goal" :use ((:instance dy-destructors (y (dy-fi-assertion a)))
                        (:instance dy-destructors (y (dy-fi-signed (nth 8 a)))))
           :in-theory (disable derivable-p)))
  :rule-classes nil)
(defthm dy-fi-token-guard
  (equal (dy-unseal (dy-fi-token tok) k :ideal :challenge-state)
         (and (equal k (dy-opaque :server-key (cadr tok)))
              (list :ok (caddr (dy-fi-token tok))))))
(defthm dy-fi-points-visible
  (derivable-p (dy-fi-points ka) f)
  :hints (("Goal" :use ((:instance dy-compose-rule (x (dy-fi-points ka)))
                        (:instance dy-metadata (x (nth 6 ka)))
                        (:instance dy-metadata (x (nth 7 ka))))
           :in-theory (e/d (ds-op) (derivable-p dy-compose-rule dy-metadata)))))
