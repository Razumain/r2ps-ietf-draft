; Exercise the typed G9 receiver on public conformance fixtures.
; The actual provider rows are fixture inputs independent of g9-prepare.
(in-package "ACL2")
(include-book "../g9-history")
(defun w17-packet (id service)
  (list id :v1 :1fa :request service :none :none))
(defun w17-rows (id)
  (let ((ep (g9-sample-point :s384)))
    (list
     (list '(:transport-ka :sak) id :v1 "ctx" "client" :s384 :server-agree
           "sak" :ec "P-384"
           (list :ecdh-es ep :point-validated :finite 48 :concat-kdf :sha256
                 :ordered-party-octets :a256gcm 32))
     (list '(:transport-ka :request-epk) id :v1 "ctx" "client" :s384 ep
           "req" :ec "P-384"
           '(:ecdh-es :server-agree :point-validated :finite 48 :concat-kdf
             :sha256 :ordered-party-octets :a256gcm 32))
     (list '(:open :sak) id :v1 "ctx" "client" :s384 :server-agree
           "sak" :ec "P-384" '(:ecdh-es :a256gcm 32 :protected-aad))
     (list '(:verify :csk) id :v1 "ctx" "client" :s384 :client-sign
           "csk" :ec "P-384" '(:jws "ES384" :jwe-hash-sha256)))))
(defun w17-decision (p alg)
  (g9-receipt p *g9-primary* *g9-first* (g9-sign-fixture alg t)
              (w17-rows (car p))))
(defun w17-public-input (p rec)
  (and (g9-map-ok (cadr rec)) (equal (car rec) p)
       (g9-outer-ok (caddr rec) p (cadr rec))
       (r2ps-open-compact :jws (cadddr rec))
       (equal (caddr (car rec)) :1fa)
       (equal (nth 4 rec) (w17-rows (car p)))))
(defun w17-mode-control (id service)
  (let* ((p (w17-packet id service)) (rec (w17-decision p "ES384")))
    (and (w17-public-input p rec) (g9-inner-ok (cadddr rec) p (cadr rec))
         (not (g9-route p (cadr rec)))
         (not (nth 5 rec)) (not (nth 6 rec)))))
(defthm w17-g2one
  (let* ((p (w17-packet :public0 :public)) (rec (w17-decision p "ES384")))
    (and (w17-public-input p rec) (g9-route p (cadr rec))
         (g9-inner-ok (cadddr rec) p (cadr rec))
         (equal (nth 5 rec) (nth 4 rec))
         (equal (nth 6 rec) '(:dispatch :public0 :v1 :public))))
  :rule-classes nil)
(defthm w17-g2unknown
  (w17-mode-control :absent0 :unset)
  :rule-classes nil)
(defthm w17-g2forbidden
  (w17-mode-control :private0 :sign)
  :rule-classes nil)
(defthm w17-g9reject
  (let* ((p (w17-packet :suite0 :public)) (rec (w17-decision p "ES256"))
         (hdr (r2ps-open-compact :jws (cadddr rec))))
    (and (w17-public-input p rec) (g9-route p (cadr rec))
         (equal (g9-selected :csk (cadr rec)) :s384)
         (equal (g9-field "alg" (cadar hdr)) "ES256")
         (not (g9-inner-ok (cadddr rec) p (cadr rec)))
         (equal (nth 5 rec) (take 3 (nth 4 rec)))
         (not (nth 6 rec))))
  :rule-classes nil)
