;; KDF chain consistency. Reuse W2.5 public inputs. The assertion
;; signature and FIDO2 nonce below are test bytes, not a ceremony.
(in-package "ACL2")
(include-book "composition")
(include-book "derive-tests")

(assert-event
 (equal (ci-device :s256 #x1d *ci-d-example* *w66-s256-ctx* *w66-s256-cid*)
        (r2ps-hkdf-expand :sha256 *w66-s256-de-prk* *w66-s256-de-info* 32)))

(assert-event
 (equal (ci-device :s384 #x1d *ci-d-example* *w66-s384-ctx* *w66-s384-cid*)
        (r2ps-hkdf-expand :sha384 *w66-s384-de-prk* *w66-s384-de-info* 32)))

(assert-event
 (equal (ci-device :s521 #x1d *ci-d-example* *w66-s521-ctx* *w66-s521-cid*)
        (r2ps-hkdf-expand :sha512 *w66-s521-de-prk* *w66-s521-de-info* 32)))

(defun ci-session-test (suite)
  (let* ((a 43) (b 47) (nonce (repeat 16 7)) (sig '(48 1 2))
         (cp (ci-a-public suite a)) (sp (ci-a-public suite b))
         (k (ci-session suite :client a sp nonce '(99) '(100) '(101) :absent sig))
         (kr (ci-session suite :server b cp nonce '(99) '(100) '(101) :absent sig))
         (box (ci-seal-exec k (repeat 12 0) '(65) '(1 2 3))))
    (and (r2ps-hkdf-bytes-p k) (equal (len k) 32)
         (equal k kr)
         (equal (ci-open-exec kr (repeat 12 0) '(65) (car box) (cdr box))
                '(:opened 1 2 3))
         (not (equal k (ci-session suite :client a sp nonce '(99) '(100) '(101) nil sig))))))

(assert-event (ci-session-test :s256))
(assert-event (ci-session-test :s384))
(assert-event (ci-session-test :s521))
(assert-event
 (and (equal (ci-device :s384 0 *ci-d-example* '(99) '(100)) :invalid)
      (equal (ci-device :s521 1 '(255) '(99) '(100)) :invalid)
      (equal (ci-session :s384 :client 43 '(1 . 2) (repeat 16 7) '(99) '(100)
                         '(101) nil '(48 1 2)) :invalid)))
