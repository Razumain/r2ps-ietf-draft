;; Relate the exact JWS signing input in an observed managed call to
;; the authenticated bytes used by the changed private dispatch. Equal
;; labels alone would not ensure that the compact inputs parsed.
(in-package "ACL2")
(include-book "bytes")
(include-book "main")

(local (defthm um-segments
  (let* ((inner (h-get :inner (h-get :req row)))
         (parts (nth 13 (r-label row))))
    (implies (r2ps-compact-parse :jws inner)
             (equal (um-byte-input row)
                    (append (chars=>nats (car parts)) (cons 46 (chars=>nats (cadr parts)))))))
  :hints (("Goal" :in-theory (e/d (um-byte-input r-label r2ps-jws-signing-input
                                      r2ps-compact-parse)
                       (h-registered wp-get wp-payload r2ps-compact-split))))
  :rule-classes nil))

(local (defthm um-dispatched
  (implies (and (r-real row) (r9-changed row))
           (r2ps-compact-parse :jws (h-get :inner (h-get :req row))))
  :hints (("Goal" :use r9-g2-dispatch
           :in-theory (e/d (r9-verified r9-inner-bytes ci-verify-inner wp-signature-error)
                     (r-real h-session-ok r9-changed h-t-profile h-t-open-key
                      ci-decrypt-exec ci-j-verify-exec wp-payload wp-get ci-bind-exec))))
  :rule-classes nil))

(local (defthm um-emitted
  (implies (um-byte-complete i op row observation)
           (r2ps-compact-parse :jws (h-get :inner (h-get :req row))))
  :hints (("Goal" :use um-byte-checked
           :in-theory (e/d (r2ps-jws-signing-input)
                     (r2ps-compact-parse ci-j-verify-exec ci-j-raw-p h-registered))))
  :rule-classes nil))

(defthm um-dispatch-input
  (implies (and (uf-main initial client xs first final send row)
                (um-bytes first final send observations))
           (and (equal (um-byte-input row) (um-byte-input send))
                (equal (nth 8 (car observations)) (um-byte-input row))
                (equal (nth 3 (nth 9 (car observations))) (um-byte-input row))
                (r9-verified row)))
  :hints (("Goal" :use (uf-main-fields uf-dispatch um-bytes-checked r9-g2-dispatch
                   um-segments (:instance um-segments (row send)) um-dispatched
                   (:instance um-emitted (row send) (i 2) (op :private)
                              (observation (car observations)))
                   (:instance um-byte-checked (row send) (i 2) (op :private)
                              (observation (car observations))))
           :in-theory (e/d (um-byte-input uf-main)
                     (r-label r2ps-jws-signing-input r2ps-compact-parse
                      r-real h-session-ok r9-changed h-registered
                      ci-j-verify-exec ci-j-raw-p ul-session rh-session
                      r-accepted uf-fields uf-spine uf-front ul-packet
                      r-alpha r-concrete r-sign-row uf-inputs ul-deadline))))
  :rule-classes nil)
