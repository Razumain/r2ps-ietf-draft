;; Negative controls over public examples only. Each change is checked at
;; a named stage. Re-encoding the parts preserves compact framing.
(in-package "ACL2")
(include-book "messages")

(defun ci-test-change (text)
  (let ((xs (ci-bytes text)))
    (ci-text (cons (logxor 1 (car xs)) (cdr xs)))))

(defun ci-test-flip (w n)
  (let ((xs (wp-read :jwe w)))
    (wp-print (update-nth n (ci-test-change (nth n xs)) xs))))

(defun ci-test-reject (w reason)
  (equal (ci-process :prior :test *ci-cfg1* :csk *ci-csk* #x13 w nil)
         (list :reject reason :prior)))

;; One-bit differences in the IV, ciphertext and tag.
(assert-event (ci-test-reject (ci-test-flip *ci-w1* 2) :opening))
(assert-event (ci-test-reject (ci-test-flip *ci-w1* 3) :opening))
(assert-event (ci-test-reject (ci-test-flip *ci-w1* 4) :opening))
(assert-event
 (equal (ci-process :prior :test *ci-cfg2* :csk *ci-csk* *ci-k2*
                    (ci-test-flip *ci-w2* 4) nil)
        '(:reject :opening :prior)))

;; Same decoded JWE header and CEK. Different protected AAD.
(defconst *ci-spaced* (concatenate 'string " " *ci-h1*))
(assert-event
 (let ((other (wp-print (update-nth 0 *ci-spaced* (wp-read :jwe *ci-w1*)))))
   (and (equal (r2ps-read-json *ci-h1*) (r2ps-read-json *ci-spaced*))
        (equal (ci-resolve *ci-cfg1* #x13 other) *ci-k1*)
        (not (equal (r2ps-jwe-aad other) (r2ps-jwe-aad *ci-w1*)))
        (ci-test-reject other :opening))))

;; Supply independently authenticated negative examples so a JWS or B5
;; failure cannot be hidden behind the outer rejection. Distinct test IVs.
(assert-event
 (let* ((xs (wp-read :jws *ci-j1*))
        (changed (wp-print (update-nth 2 (ci-test-change (nth 2 xs)) xs)))
        (w (ci-wrap-exec *ci-k1* '(1 1 1 1 1 1 1 1 1 1 1 1) *ci-h1* changed)))
   (and (equal (ci-decrypt-exec *ci-k1* w) changed)
        (not (wp-signature-error *ci-cfg1* changed))
        (ci-test-reject w :signature))))

(assert-event
 (let* ((alt (concatenate 'string " " *ci-b1*))
        (changed (wp-print (update-nth 1 alt (wp-read :jws *ci-j1*))))
        (w (ci-wrap-exec *ci-k1* '(2 2 2 2 2 2 2 2 2 2 2 2) *ci-h1* changed)))
   (and (equal (r2ps-read-json alt) (r2ps-read-json *ci-b1*))
        (equal (ci-decrypt-exec *ci-k1* w) changed)
        (ci-test-reject w :signature))))

(assert-event
 (let ((w (ci-wrap-exec *ci-k1* '(3 3 3 3 3 3 3 3 3 3 3 3) *ci-spaced* *ci-j1*)))
   (and (equal (ci-decrypt-exec *ci-k1* w) *ci-j1*)
        (ci-verify-inner *ci-cfg1* :csk *ci-csk* *ci-j1*)
        (ci-test-reject w :header-digest))))

(assert-event
 (and (equal (ci-process :prior :test *ci-cfg1* :csk *ci-ssk* #x13 *ci-w1* nil)
             '(:reject :signature :prior))
      (equal (ci-process :prior :test *ci-cfgr* :csk *ci-ssk* #x1d *ci-wr* nil)
             '(:reject :signature :prior))
      (equal (ci-process :prior :test *ci-cfg2* :csk *ci-csk* 1 *ci-w2* nil)
             '(:reject :key :prior))
      (not (ci-seal-exec *ci-k1* '(1 2 3) nil nil))
      (not (ci-open-exec *ci-k1* *ci-iv1* nil nil nil))))
