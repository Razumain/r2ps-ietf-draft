(in-package "ACL2")

(include-book "ecdsa-raw")

(local (include-book "kestrel/arithmetic-light/mod" :dir :system))

; FIPS 186-5, Sections 6.4 and 6.5. Digest is the hash value after the
; standard's leftmost-bit conversion. Signature is an affine pair (r . s).

(defund r2ps-ecdsa-verify-integers (digest public-key signature curve)
  (declare (xargs :guard t
                  :guard-hints (("Goal"
                                 :in-theory (e/d (pfield::fep)
                                                 (r2ps-ec-finite-p
                                                  r2ps-ec-member-p
                                                  r2ps-ec-mul
                                                  r2ps-ec-add
                                                  r2ps-ec-generator))))))
  (and (r2ps-ec-curve-p curve)
       (natp digest)
       (r2ps-ec-finite-p public-key curve)
       (r2ps-ecdsa-signature-p signature curve)
       (let* ((order (r2ps-ec-order curve))
              (r (car signature))
              (s-inverse (pfield::inv (cdr signature) order))
              (u1 (mod (* digest s-inverse) order))
              (u2 (mod (* r s-inverse) order))
              (sum (r2ps-ec-add (r2ps-ec-mul u1 (r2ps-ec-generator curve) curve)
                                (r2ps-ec-mul u2 public-key curve)
                                curve)))
         (and (r2ps-ec-finite-p sum curve)
              (equal (mod (car sum) order) r)))))

(defund r2ps-ecdsa-sign-with-k (digest private-key nonce curve)
  (declare (xargs :guard t
                  :guard-hints (("Goal"
                                 :in-theory (e/d (pfield::fep)
                                                 (r2ps-ec-finite-p
                                                  r2ps-ec-member-p
                                                  r2ps-ec-mul
                                                  r2ps-ec-generator))))))
  (and (r2ps-ec-curve-p curve)
       (natp digest)
       (r2ps-ec-private-scalar-p private-key curve)
       (r2ps-ec-private-scalar-p nonce curve)
       (let ((point (r2ps-ec-mul nonce (r2ps-ec-generator curve) curve)))
         (and (r2ps-ec-finite-p point curve)
              (let* ((order (r2ps-ec-order curve))
                     (r (mod (car point) order))
                     (s (mod (* (pfield::inv nonce order)
                                (+ digest (* r private-key)))
                             order)))
                (and (posp r) (posp s) (cons r s)))))))

(defthm r2ps-ecdsa-sign-with-k-valid-signature
  (implies (r2ps-ecdsa-sign-with-k digest private-key nonce curve)
           (r2ps-ecdsa-signature-p
            (r2ps-ecdsa-sign-with-k digest private-key nonce curve)
            curve))
  :hints (("Goal" :in-theory (enable r2ps-ecdsa-sign-with-k))))
