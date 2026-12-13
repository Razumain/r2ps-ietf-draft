; W5.7 / G6a. Ideal scoped outputs only. All references are abstract.
; The device and arguments below are private proof observations.
(in-package "ACL2")
(include-book "../../spike/observations")

; s = (context client generation canonical-key aliases profile).
; The generation selects the record. It is intentionally absent from
; derivations: changing records need not invalidate old information.
(defun cp-scope (s) (list (car s) (cadr s) (nth 5 s)))
(defun cp-alias (s a)
  (or (equal a (nth 3 s)) (member-equal a (nth 4 s))))
(defun cp-key (s a)
  (if (cp-alias s a) (list :cak (nth 3 s)) (list :unrelated a)))

; Same CAK and even the same point may be used. Internal DH is an
; opaque operand with no constructor or export operation. Public KDF
; labels must be disjoint for all permitted configurations.
(defun cp-raw (s alias point)
  (list :device-shared (cp-key s alias) point))
(defun cp-effective-at (s alias ref)
  (list :kdf (cp-raw s alias (list :h2c ref))
        (sp-pub (list :de-pwd (cp-scope s)))))
(defun cp-channel-at (s alias point)
  (list :kdf (cp-raw s alias point)
        (sp-pub (list :ecdh-es-1fa (cp-scope s)))))
(defun cp-effective (s ref)
  (cp-effective-at s (nth 3 s) ref))
(defun cp-channel (s point)
  (cp-channel-at s (nth 3 s) point))

(defthm cp-domain-separation
  (not (equal (cp-effective-at s a ref) (cp-channel-at v b point))))

(defthm cp-effective-identity
  (equal (equal (cp-effective s ref) (cp-effective-at s a r))
         (and (if (cp-alias s a) t nil) (equal ref r))))

(defthm cp-channel-identity
  (equal (equal (cp-channel s point) (cp-channel-at s a p))
         (and (if (cp-alias s a) t nil) (equal point p))))

; A passive snapshot discloses the scoped seed and record collection.
; C5 treats these as opaque values, with no extraction of device terms.
(defun cp-snapshot (ctx generation)
  (list (list :oprf-material ctx) (list :records ctx generation)
        (sp-pub (list :record-labels ctx generation))))
(defun cp-traffic (s alias point label)
  (list :aead (cp-channel-at s alias point) (sp-pub label)
        :iv-label (list :1fa point)))

; A successful release is different from internal use or refusal.
; The agreement-output branch is an explicit separate entitlement,
; stronger than a deployment exposing only protected 1FA traffic.
(defun cp-view (s e)
  (let ((a (cadr e)) (x (caddr e)) (kind (cadddr e)))
    (case (car e)
      (:db-leak (cp-snapshot a x))
      (:depwd-op (and (eq kind :released) (list (cp-effective-at s a x))))
      (:agreement-op (and (eq kind :released) (list (cp-channel-at s a x))))
      (:traffic (list (cp-traffic s a x kind)))
      (:sign-access (list (sp-cap a)))
      (:login (list (sp-pub (list :ideal-completion a x))))
      (otherwise nil))))

(defun cp-initial (s prior)
  (if (atom prior) nil
    (cons (cp-effective s (car prior)) (cp-initial s (cdr prior)))))
(defun cp-frame (s prior tr)
  (if (atom tr) (cp-initial s prior)
    (append (cp-view s (car tr)) (cp-frame s prior (cdr tr)))))

; Independent charge ledger. A repeated output uses another operation
; but contributes no additional distinct reference. The external key
; inventory must include every equivalent alias and previous release.
(defun cp-calls (s method tr)
  (if (atom tr) nil
    (let ((e (car tr)))
      (if (and (eq (car e) method) (cp-alias s (cadr e))
               (eq (cadddr e) :released))
          (cons (caddr e) (cp-calls s method (cdr tr)))
        (cp-calls s method (cdr tr))))))

(defun cp-admitted (tr)
  (if (atom tr) (null tr)
    (and (member-eq (caar tr)
                    '(:install :db-leak :depwd-op :agreement-op
                      :traffic :sign-access :login :revoke))
         (cp-admitted (cdr tr)))))

(defun cp-leak (s)
  (list :db-leak (car s) (caddr s)))

(defthm cp-discloses-snapshot
  (implies (member-equal (cp-leak s) tr)
           (and (member-equal (list :oprf-material (car s)) (cp-frame s prior tr))
                (member-equal (list :records (car s) (caddr s))
                              (cp-frame s prior tr))))
  :hints (("Goal" :induct (cp-frame s prior tr)))
  :rule-classes nil)
