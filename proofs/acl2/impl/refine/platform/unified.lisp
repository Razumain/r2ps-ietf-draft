;; Combine byte history, origin and enabledness at one dispatch.
(in-package "ACL2")
(include-book "link")
(include-book "sender")
(include-book "schedule")

;; Premises classify physical traffic and externally supplied draws.
;; ul-packet is the W7.4 no-forgery pair on the prior public frame.
;; There is no assumption about the projected schedule or validity.
(defun uf-main (initial client xs first final send row)
  (and (r-concrete initial (cons (list :rx row) xs))
       (r9-changed row) (r-sign-row "fido2" client row)
       (equal (uf-spine client xs) (uf-front first final send))
       (equal (h-get :phase (h-get :req first)) "challenge")
       (uf-inputs first final row) (< 4 (ul-deadline row))
       (ul-packet row nil (r-alpha "fido2" client :c1 nil xs))))

(local (in-theory (disable r-real r-step r-last-state r-alpha r-block r-coupled
  uf-kind uf-spine uf-front uf-fields uf-cycle uf-sequence uf-check uf-clean
  uf-challenge uf-terminal uf-inputs uf-args h-row ul-session ul-deadline
  ul-id ul-end ul-sid ul-packet rh-completed rh-session rx-run rx-older rx-begin
  r-sign-row r-accepted r-label r9-changed r9-go r-accept-prefix
  sp-live sp-target fi-state fi-consumed-count fi-log)))

(defthm uf-dispatch
  (implies (uf-main initial client xs first final send row)
           (and (r-real row) (eq (h-get :op row) :sign)
                (r-accepted "fido2" client :c1 row)
                (natp (ul-deadline row))))
  :hints (("Goal" :use (r9-dispatch-go uret-sign-spent)
           :in-theory (enable ul-deadline ul-sid r-accepted sp-client sp-honest)))
  :rule-classes nil)

(local (in-theory (disable r-concrete)))

(defthm uf-main-fields
  (implies (uf-main initial client xs first final send row)
           (and (uf-fields first final send row)
                (equal (r-label send) (r-label row))
                (equal (ul-session final) (rh-session row))
                (eq (uf-terminal final) :consumed)
                (rh-completed final)
                (equal (rx-run final) (uf-args first))))
  :hints (("Goal" :use (uf-link-open uf-link-final uf-dispatch uf-sender)
           :in-theory (enable uf-fields ul-end ul-deadline rh-session ul-sid)))
  :rule-classes nil)

(local
 (defthm uf-compact
   (let ((ys (cons (list :rx row) xs)))
     (implies (and (r-accepted "fido2" client :c1 row)
                   (equal (uf-spine client xs) (uf-front first final send)))
              (and (equal (r-alpha "fido2" client :c1 nil xs)
                          (uf-sequence (uf-front first final send)))
                   (equal (r-alpha "fido2" client :c1 nil ys)
                          (uf-sequence (uf-cycle first final send row)))
                   (equal (r-coupled "fido2" client :c1 nil ys)
                          (uf-check (uf-cycle first final send row))))))
   :hints (("Goal" :use (uf-sign-kind uf-filter (:instance uf-filter (xs (cons (list :rx row) xs))))
            :in-theory (e/d (uf-front uf-cycle uf-spine uf-clean) (uf-sign-kind))))
   :rule-classes nil))

(defthm uf-coupling
  (let* ((ys (cons (list :rx row) xs)) (tr (r-alpha "fido2" client :c1 nil ys)))
    (implies (uf-main initial client xs first final send row)
             (and (r-coupled "fido2" client :c1 nil ys)
                  (r-trace initial "fido2" client :c1 nil ys)
                  (r-point initial "fido2" client :c1 nil row xs)
                  (sp-target (r-request :accept :c1 row nil)
                             (r-accept-prefix "fido2" client :c1 nil row xs))
                  (equal (len tr) 6)
                  (eq (fi-state (uf-challenge first) (fi-log tr)) :consumed)
                  (equal (fi-consumed-count (uf-challenge first) (fi-log tr)) 1)
                  (not (sp-live :c1 (ul-sid row) tr)))))
  :hints (("Goal" :use (uf-main-fields uf-dispatch uf-compact uf-scheduled uf-target)
           :in-theory (enable r-trace r-point sp-client sp-honest)))
  :rule-classes nil)
