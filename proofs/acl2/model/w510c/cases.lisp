(in-package "ACL2")
(include-book "transport")

(defconst *wc-transport* '(
    "G1a/opq"
    "G1a/platform"
    "G1a/managed"
    "G1b/opq"
    "G1b/platform"
    "G1b/managed"
    "G1effect/opq"
    "G2one/one"
    "G2two/opq"
    "G2two/platform"
    "G2two/managed"
    "G4a/one/success"
    "G4a/one/error"
    "G4a/opq/success"
    "G4a/opq/error"
    "G4a/platform/success"
    "G4a/platform/error"
    "G4a/managed/success"
    "G4a/managed/error"
    "G4b/one/success"
    "G4b/one/error"
    "G4b/opq/success"
    "G4b/opq/error"
    "G4b/platform/success"
    "G4b/platform/error"
    "G4b/managed/success"
    "G4b/managed/error"
    "G4update/opq"
    "G4update/platform"
    "G4update/managed"
    "G8a/one/success"
    "G8a/one/error"
    "G8a/opq/success"
    "G8a/opq/error"
    "G8a/platform/success"
    "G8a/platform/error"
    "G8a/managed/success"
    "G8a/managed/error"
    "G8b/opq"
    "G8b/platform"
    "G8b/managed"
    "G8revoke/opq"
    "G8revoke/platform"
    "G8revoke/managed"
    "G8displace/opq"
    "G8displace/platform"
    "G8displace/managed"
))
(defthm wc-all-exchanges
  (wc-exchanges *wc-transport*)
  :rule-classes nil)

;; Separate client reducer. Install the session only after consuming an
;; open reply. On an update, keep the old local session through validation
;; of the last response, then close it, even though server teardown came first.
(defun wc-device-step (r device)
  (let* ((open (cadddr (nth 11 r))) (reply (caddr open))
         (q (caddr r)) (old (car device)) (n (cadr open)))
    (cond ((not open) device)
          ((member-eq (car reply) '(:open :f-open))
           (list (j-old q (nth 6 r)) nil))
          ((and (eq (car reply) :install) old
                (equal (cadddr (nth 8 r)) old)
                (eq (car open) :2fa))
           (list nil (list :erased (j-sid old) n)))
          (t device))))

(defun wc-device (rows device)
  (if (atom rows) device
    (wc-device (cdr rows) (wc-device-step (car rows) device))))

(defun wc-final (key)
  (let* ((rows (wb-by-key key)) (r (cadddr rows))
         (previous (wc-device (take 3 rows) nil))
         (after (wc-device rows nil)))
    (and (equal (len rows) 4)
         (car previous) (equal (car previous) (j-old (caddr r) (nth 5 r)))
         (not (j-old (caddr r) (nth 6 r)))
         (not (car after))
         (equal (cadr after)
                (list :erased (j-sid (car previous)) (nth 5 (nth 8 r)))))))

(defthm wc-final-disposition
  (and (wc-final "G4update/opq") (wc-final "G4update/platform")
       (wc-final "G4update/managed"))
  :rule-classes nil)

(defthm wc-opaque-origin
  (let* ((rows (wb-by-key "G1b/opq")) (r (caddr rows)) (q (caddr r))
         (db (nth 5 r)) (a (j-old q db)) (x (cadddr r)))
    (and (equal (wb-tags rows) '(:reserve :open :private))
         (equal (car a) :ordinary) (equal (cadr a) q)
         (equal (caddr a) (j-gen q db)) (equal (nth 5 a) 140)
         (j-eligible a 100 (j-row q (j-reg (car q) db)))
         (j-replay q x 100 db)
         (not (j-replay q x 100 (nth 6 r)))
         (equal (cadr (caddr (car (nth 8 r)))) (cx-ref "c0" :csk "client0"))))
  :rule-classes nil)
