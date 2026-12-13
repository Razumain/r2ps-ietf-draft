; W3.2 slice only, GOALS 61b1cd6 G1/G2. Actual compact JWE strings.
; A verified-open result is an interface value for precisely this wire.
; It carries the verified signer, data, time/nonce and signed digest.
; No concrete AEAD, signature or inner JWS parser is assumed proved here.
(in-package "ACL2")
(include-book "../wire/pkg7/header")
(include-book "receiver")

; The slice uses a single header spelling per sid. Reject alternatives
; instead of silently identifying different signed hash inputs.
(defund sp-encoding (sid)
  (str::explode
   (r2ps-base64url-encode
    (concatenate 'string
     "{\"typ\":\"r2ps-2fa\",\"alg\":\"dir\",\"enc\":\"A256GCM\",\"kid\":\""
     sid "\",\"cty\":\"jose\"}"))))
(defund sp-wire-kid (wire)
  (let* ((open (r2ps-open-compact :jwe wire))
         (obj (cadar open))
         (kid (cdr (assoc-equal "kid" obj))))
    (and (stringp kid) (< 0 (length kid))
         (equal (cdr (assoc-equal "typ" obj)) "r2ps-2fa")
         (equal (cdr (assoc-equal "alg" obj)) "dir")
         (equal (cdr (assoc-equal "enc" obj)) "A256GCM")
         (equal (cdr (assoc-equal "cty" obj)) "jose")
         (equal (car (r2ps-compact-split wire)) (sp-encoding kid))
         kid)))
(defthm sp-wire-kid-exact
  (implies (sp-wire-kid wire)
           (equal (car (r2ps-compact-split wire))
                  (sp-encoding (sp-wire-kid wire))))
  :hints (("Goal" :in-theory (enable sp-wire-kid)))
  :rule-classes nil)
(defund sp-wire-iv (wire) (str::implode (caddr (r2ps-compact-split wire))))
(defund sp-wire-event (wire result tr)
  (let* ((c (nth 2 result)) (d (nth 3 result)) (n (nth 4 result))
         (claim (nth 5 result)))
    (and (stringp wire) (eq (car result) :verified-sign)
         (equal wire (cadr result))
         (r2ps-check-jwe-hash wire claim)
         (let* ((sid (sp-wire-kid wire)) (iv (sp-wire-iv wire))
                (packet (sp-box c sid d n iv)))
           (and sid (equal c (sp-owner sid tr))
                (sp-receive packet c sid d n iv tr)
                (list :accept c sid d n iv packet))))))

(defthm sp-wire-to-receiver
  (let ((e (sp-wire-event wire result tr)))
    (implies e
             (and (r2ps-direct-jwe-p wire)
                  (equal (len (r2ps-compact-split wire)) 5)
                  (equal (caddr e) (sp-wire-kid wire))
                  (equal (cadr e) (sp-owner (caddr e) tr))
                  (equal (nth 5 result) (r2ps-jwe-hash wire))
                  (sp-receive (nth 6 e) (cadr e) (caddr e)
                              (cadddr e) (nth 4 e) (nth 5 e) tr))))
  :hints (("Goal" :use ((:instance r2ps-direct-jwe-framing))
           :in-theory (e/d (sp-wire-event)
                           (sp-box sp-receive sp-owner r2ps-direct-jwe-p))))
  :rule-classes nil)

(defthm sp-received-prefix
  (implies (and (sp-wire-event wire result tr)
                (<= (len (r2ps-jwe-aad wire)) sha2::*sha-256-max-message-bytes*))
           (equal (nth 5 result)
                  (r2ps-base64-encode
                   (str::implode
                    (nats=>chars
                     (sha2::sha-256-bytes
                      (chars=>nats (mv-nth 1 (split-chars (str::explode wire) #\.)))))))))
  :hints (("Goal" :use ((:instance r2ps-direct-jwe-hash-check-iff
                                    (claimed (nth 5 result))))
           :in-theory (e/d (sp-wire-event)
                           (sp-box sp-receive sp-owner r2ps-direct-jwe-p
                            r2ps-jwe-aad r2ps-base64-encode sha2::sha-256-bytes))))
  :rule-classes nil)

; Public framing fixture. IV, ciphertext and tag stand in for opaque
; fields. The digest is independently computed over the first segment.
(defconst *sp-wire*
  "eyJ0eXAiOiJyMnBzLTJmYSIsImFsZyI6ImRpciIsImVuYyI6IkEyNTZHQ00iLCJraWQiOiJzaWQxIiwiY3R5Ijoiam9zZSJ9..AAAAAAAAAAAAAAAA.YQ.AAAAAAAAAAAAAAAAAAAAAA")
(defconst *sp-digest* "qQuh+WhzHBFKPHyDyiXnzN2hzNUO2wID5rI6XHrZETM=")
(assert-event (and (equal (sp-wire-kid *sp-wire*) "sid1")
                   (r2ps-check-jwe-hash *sp-wire* *sp-digest*)
                   (not (sp-wire-event "invalid" nil nil))))

(defthm sp-wire-single-header
  (let ((e (sp-wire-event wire result tr)))
    (implies e
             (equal (car (r2ps-compact-split wire)) (sp-encoding (caddr e)))))
  :hints (("Goal" :use sp-wire-kid-exact
           :in-theory (e/d (sp-wire-event)
                           (sp-box sp-receive sp-owner r2ps-check-jwe-hash))))
  :rule-classes nil)
