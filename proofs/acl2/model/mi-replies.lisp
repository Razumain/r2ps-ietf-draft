; Decision 11. The V1 ideal reply binds the outer header. At the G4
; interface distinguish local checking from provider-backed provenance.
(in-package "ACL2")
(include-book "mi-origin")
(defthm mi-first-header
  (equal (caddr (caddr (sp-rsig c epk n)))
         (sp-hash (cadddr (sp-response c epk n))))
  :hints (("Goal" :in-theory (enable dy-wrap))))
(defthm mi-proposal-header
  (equal (nth 5 (ra-input t a)) (ra-digest (ra-field 6 a)))
  :hints (("Goal" :in-theory (enable ra-input))))
(defthm mi-g4a-wire
  (implies (and (ra-valid fix cfg tr) (ra-step fix cfg e tr)
                (equal (car e) :accept))
           (let* ((a (cadddr e)) (w (cadddr (ra-at (cadr e) tr))))
             (and (ra-local-result fix cfg e tr)
                  (equal w (dy-seal (mi-rkey a) (ra-iv w) (ra-field 6 a)
                                    (dy-sign (ra-ssk (ra-field 0 a)) (ra-input fix a))))
                  (implies fix
                           (equal (nth 5 (ra-wire-input w))
                                  (ra-digest (ra-field 6 a)))))))
  :hints (("Goal" :use ((:instance ra-g4a (other nil) (j nil))
                         (:instance mi-response-operations (a (cadddr e))
                                    (iv (ra-iv (cadddr (ra-at (cadr e) tr))))))
           :in-theory (e/d (ra-local-result ra-checked ra-input)
                           (ra-wire-input ra-wire-peer ra-wire-header ra-class
                            ra-scope ra-eligible ra-schema ra-now ra-digest
                            ra-closed ra-pending ra-profile))))
  :rule-classes nil)
