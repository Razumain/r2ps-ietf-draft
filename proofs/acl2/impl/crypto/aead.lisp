;; C3 / dy-seal and the authenticated-encryption step of dy-wrap.
;; The same A256GCM profile serves 1FA and 2FA, regardless of curve.
(in-package "ACL2")
(include-book "../../attachments/pkg3/gcm-guards")

(defun ci-domain (key iv aad m)
  (declare (xargs :guard t))
  (and (equal (len iv) 12) (aes256-gcm-input-p key iv aad m)))

;; Returns (ciphertext . tag) or nil. Authenticated empty plaintext is
;; distinguishable from failure on opening, which releases no bytes.
(defund ci-seal-exec (key iv aad m)
  (declare (xargs :guard t))
  (and (ci-domain key iv aad m)
       (mv-let (ct tag) (aes256-gcm-encrypt key iv aad m)
         (cons ct tag))))

(defund ci-open-exec (key iv aad ct tag)
  (declare (xargs :guard t))
  (and (ci-domain key iv aad ct)
       (mv-let (ok m) (aes256-gcm-decrypt key iv aad ct tag)
         (and ok (cons :opened m)))))

(defthm ci-seal-profile-exec
  (let ((box (ci-seal-exec k iv aad m)))
    (if (ci-domain k iv aad m)
        (and (consp box) (equal (len (car box)) (len m))
             (equal (len (cdr box)) 16)
             (unsigned-byte-listp 8 (car box)) (unsigned-byte-listp 8 (cdr box)))
      (not box)))
  :hints (("Goal" :in-theory (enable ci-seal-exec aes256-gcm-encrypt)))
  :rule-classes nil)

(defthm ci-open-profile-exec
  (let ((out (ci-open-exec k iv aad ct tag)))
    (implies out
             (and (ci-domain k iv aad ct) (equal (len tag) 16)
                  (consp out) (equal (car out) :opened)
                  (unsigned-byte-listp 8 (cdr out))
                  (equal (len (cdr out)) (len ct)))))
  :hints (("Goal" :in-theory (enable ci-open-exec aes256-gcm-decrypt)))
  :rule-classes nil)

(defthm ci-open-own-exec
  (let ((box (ci-seal-exec k iv aad m)))
    (implies (ci-domain k iv aad m)
             (equal (ci-open-exec k iv aad (car box) tag)
                    (and (equal tag (cdr box)) (cons :opened m)))))
  :hints (("Goal" :in-theory (enable ci-seal-exec ci-open-exec
                                     aes256-gcm-encrypt aes256-gcm-decrypt
                                     aes256-gcm-input-p)))
  :rule-classes nil)

;; The concrete validator compares a recomputation under this AAD.
;; Unequal AAD alone cannot imply unequal tags for a finite tag space.
(defthm ci-tag-check-exec
  (iff (ci-open-exec k iv aad ct tag)
       (and (ci-domain k iv aad ct)
            (equal tag (aes256-gcm-expected-tag k iv aad ct))))
  :hints (("Goal" :in-theory (enable ci-open-exec)))
  :rule-classes nil)

(encapsulate
 (((ci-seal * * * *) => *)
  ((ci-open * * * * *) => *))
 (local (defun ci-seal (k iv aad m) (ci-seal-exec k iv aad m)))
 (local (defun ci-open (k iv aad ct tag) (ci-open-exec k iv aad ct tag)))

 (defthm ci-seal-profile
   (let ((box (ci-seal k iv aad m)))
     (if (ci-domain k iv aad m)
         (and (consp box) (equal (len (car box)) (len m))
              (equal (len (cdr box)) 16)
              (unsigned-byte-listp 8 (car box)) (unsigned-byte-listp 8 (cdr box)))
       (not box)))
   :hints (("Goal" :use ci-seal-profile-exec))
   :rule-classes nil)

 (defthm ci-open-profile
   (let ((out (ci-open k iv aad ct tag)))
     (implies out
              (and (ci-domain k iv aad ct) (equal (len tag) 16)
                   (consp out) (equal (car out) :opened)
                   (unsigned-byte-listp 8 (cdr out))
                   (equal (len (cdr out)) (len ct)))))
   :hints (("Goal" :use ci-open-profile-exec))
   :rule-classes nil)

 (defthm ci-open-own
   (let ((box (ci-seal k iv aad m)))
     (implies (ci-domain k iv aad m)
              (equal (ci-open k iv aad (car box) tag)
                     (and (equal tag (cdr box)) (cons :opened m)))))
   :hints (("Goal" :use ci-open-own-exec))
   :rule-classes nil))

(defthm ci-aead-round-trip
  (let ((box (ci-seal k iv aad m)))
    (implies (ci-domain k iv aad m)
             (and (equal (len (cdr box)) 16)
                  (equal (ci-open k iv aad (car box) (cdr box)) (cons :opened m))
                  (implies (not (equal tag (cdr box)))
                           (not (ci-open k iv aad (car box) tag))))))
  :hints (("Goal" :use (ci-seal-profile ci-open-own
                         (:instance ci-open-own (tag (cdr (ci-seal k iv aad m)))))))
  :rule-classes nil)

(defthm ci-aead-attached
  (let ((box (ci-seal-exec k iv aad m)))
    (implies (ci-domain k iv aad m)
             (and (equal (len (cdr box)) 16)
                  (equal (ci-open-exec k iv aad (car box) (cdr box)) (cons :opened m))
                  (implies (not (equal tag (cdr box)))
                           (not (ci-open-exec k iv aad (car box) tag))))))
  :hints (("Goal" :use ((:functional-instance ci-aead-round-trip
                                               (ci-seal ci-seal-exec)
                                               (ci-open ci-open-exec))))
          ("Subgoal 3" :use (ci-seal-profile-exec ci-open-profile-exec ci-open-own-exec))
          ("Subgoal 2" :use (ci-seal-profile-exec ci-open-profile-exec ci-open-own-exec))
          ("Subgoal 1" :use (ci-seal-profile-exec ci-open-profile-exec ci-open-own-exec)))
  :rule-classes nil)
