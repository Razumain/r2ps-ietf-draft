; Local public fixtures, not provisioned credentials. e30.e30 is the
; two-segment encoding of {} and {}. This tests the signing-input layer
; only. Full application schemas and protected header checks are separate.
(in-package "ACL2")
(include-book "jws")

(defconst *ci-j-sample* '(101 51 48 46 101 51 48))

(assert-event
 (let* ((msg *ci-j-sample*)
        (sig (ci-j-sign-exec :csk "ES384" msg 1))
        (pk (ci-j-public-exec :csk "ES384" 1)))
   (and (equal msg (r2ps-jws-signing-input "e30.e30."))
        (equal (len sig) 96)
        (equal sig (es384-sign-direct msg 1))
        (ci-j-verify-exec :csk "ES384" msg pk sig))))

(assert-event
 (let* ((msg *ci-j-sample*)
        (sig (ci-j-sign-exec :ssk "ES512" msg 1))
        (pk (ci-j-public-exec :ssk "ES512" 1)))
   (and (equal (len sig) 132)
        (equal sig (es512-sign-direct msg 1))
        (ci-j-verify-exec :ssk "ES512" msg pk sig))))

; Fixed ES256 reply, using G as public key. For this arithmetic example
; alone, r = x(G) and s = (SHA256("e30.e30") + r) mod n, computed
; independently with Python hashlib and integer arithmetic.
(defconst *ci-j-reply*
  (list :device-supplied *ci-j-g*
        (append (unpackbv 32 8 (car *ci-j-g*))
                (unpackbv 32 8
                  #x5276010fb2adf3f7dbe707dff743807d3d3685390ae5707a22db27035f2b321b))))

(assert-event
 (let* ((msg *ci-j-sample*)
        (sig (ci-j-sign-exec :device "ES256" msg *ci-j-reply*))
        (pk (ci-j-public-exec :device "ES256" *ci-j-reply*)))
   (and (equal (len sig) 64)
        (equal sig (caddr *ci-j-reply*))
        (ci-j-verify-exec :device "ES256" msg pk sig)
        (not (ci-j-sign-exec :ssk "ES256" msg *ci-j-reply*))
        (not (ci-j-sign-exec :csk "ES256" msg *ci-j-reply*))
        (not (ci-j-sign-exec :device "ES256" '(101 51 48 46 87 49 48)
                             *ci-j-reply*))
        (not (ci-j-verify-exec :device "ES256" msg pk (cdr sig))))))

(assert-event
 (and (not (ci-j-input-p "ES384" nil))
      (not (ci-j-input-p "ES384" '(101 51 48 46)))
      (not (ci-j-input-p "ES384" '(101 51 48 61 46 101 51 48)))
      (not (ci-j-raw-p "ES384" (repeat 96 0)))
      (not (ci-j-raw-p "ES512" (repeat 132 255)))
      (not (ci-j-raw-p "ES256" (repeat 64 0)))))
