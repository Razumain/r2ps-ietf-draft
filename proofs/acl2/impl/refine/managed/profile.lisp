;; Connect the complete extension call sequence to the selected byte rows.
(in-package "ACL2")
(include-book "extension")

(defthm um-contract-iff
  (iff (fp-contract :managed tr rows)
       (equal rows (r-calls :managed tr)))
  :hints (("Goal" :induct (fp-contract :managed tr rows)
           :in-theory (e/d (fp-contract r-calls) (fp-row))))
  :rule-classes nil)

(local (in-theory (disable r-alpha uf-spine uf-main uf-fields uf-sequence
                  r-calls um-operations r-accept-prefix r-label ul-sid r-n
                  r-request fp-input sp-input sp-box r-iv sp-target
                  r-trace r-sign-row ul-deadline uf-inputs r-concrete
                  r9-changed ul-packet)))

(defthm um-front
  (implies (uf-main initial client xs first final send row)
           (equal (r-alpha "fido2" client :c1 nil xs)
                  (uf-sequence (uf-front first final send))))
  :hints (("Goal" :use (uf-filter) :in-theory (enable uf-main)))
  :rule-classes nil)

(local
 (defthm um-after-send
   (let ((tr (list* (list :close sid) (r-request :accept :c1 row nil)
                    (list :received packet) front)))
     (equal (r-calls :managed tr) (list* nil nil nil (r-calls :managed front))))
   :hints (("Goal" :in-theory (enable r-calls fp-row fp-input r-request
                                      fi-authenticated fi-created)))))

(local
 (defthm um-received
   (equal (r-calls :managed (cons (list :received packet) front))
          (cons nil (r-calls :managed front)))
   :hints (("Goal" :in-theory (enable r-calls fp-row fp-input
                                      fi-authenticated fi-created)))))

(defthm um-prefix-calls
  (let* ((e (r-request :accept :c1 row nil))
         (pre (r-accept-prefix "fido2" client :c1 nil row xs))
         (tr (list* (list :close (ul-sid row)) e pre))
         (ops (um-operations first final send)))
    (implies (uf-main initial client xs first final send row)
             (and (equal (r-calls :managed tr) ops)
                  (equal (r-calls :managed pre) (cddr ops))
                  (equal (fp-input (cadr pre)) (um-sign-input send))
                  (equal (fp-input (caddr pre)) (um-final-input first final))
                  (equal (fp-input (cadddr pre)) (um-open-input first)))))
  :hints (("Goal" :use (um-front uf-main-fields um-call-prefix)
           :in-theory (e/d (r-accept-prefix um-operations)
                           (um-sign-input um-final-input um-open-input um-operation))))
  :rule-classes nil)
