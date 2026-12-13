;; Relate the real admission to the selected OPAQUE finalization.
(in-package "ACL2")
(include-book "u-service")
(include-book "../cut")

(local
 (defthm ul-client-fields
   (and (equal (h-get :client (h-session st req now run key)) (h-get :client req))
        (equal (h-get :mech (h-session st req now run key)) (h-get :mech req))
        (equal (h-get :session
                 (list (cons :session s) (cons :ledger l) (cons :terminal x))) s)
        (not (h-get :session (list (cons :ledger l) (cons :terminal x))))
        (not (h-get :session nil)) (not (h-get :op nil)))
   :hints (("Goal" :in-theory (enable h-session h-map h-get)))))

(defun ul-binding (req plan)
  (let ((s (h-get :session (h-get :args plan))))
    (implies s (and (equal (h-get :client s) (h-get :client req))
                    (equal (h-get :mech s) (h-get :mech req))))))

(local
 (defthm ul-admission-fields
   (ul-binding req (h-admission st req now obs run key ledger terminal pdata))
   :hints (("Goal" :in-theory (enable h-admission ul-binding)))))

(local (defthm ul-stops
         (and (ul-binding req (h-stop ledger terminal))
              (ul-binding req (h-deny why))
              (ul-binding req (h-refuse)))))

(local (in-theory (disable (:executable-counterpart h-stop) (:executable-counterpart h-refuse) ul-binding h-deny h-refuse h-stop h-pending
                            h-active-slot h-provider h-allowed h-admission
                            h-explicit-bool h-pdata h-ledger)))

(local
 (defthm ul-finish-fields
   (implies (and (h-login req) (h-final req))
            (ul-binding req (h-decide st req now obs nil)))
   :hints (("Goal" :in-theory (e/d (h-decide h-exchange h-ke3 h-assertion h-login)
                (h-live-ceremony h-assertion-ok h-fido-key
                 ci-a-public ci-point-bytes h-quoted-b64))))))

(local
 (defthm ul-real-finish
   (implies (and (r-real row) (rh-admitted sid session row))
            (and (eq (h-get :op row) :finish)
                 (h-login (h-get :req row))
                 (equal (h-get :client (h-get :req row)) (h-get :client session))
                 (equal (h-get :mech (h-get :req row)) (h-get :mech session))))
   :hints (("Goal" :use (rh-completion r-real-projections
                 (:instance ul-finish-fields (st (h-get :before row))
                    (req (h-get :req row)) (now (h-get :now row)) (obs (h-get :obs row))))
            :in-theory (e/d (rh-created rh-completed rh-factor ul-binding)
                       (h-current h-live-ceremony h-assertion-ok
                        h-login h-opaque h-final h-decide))))
   :rule-classes nil))

(defthm ul-selected
  (implies (and (member-equal x xs) (ul-kind client x))
           (member-equal (cons (ul-kind client x) (cadr x)) (ul-spine client xs)))
  :hints (("Goal" :induct (ul-spine client xs) :in-theory (disable ul-kind)))
  :rule-classes nil)

(local
 (defthm ul-source-is-final
   (implies (and (member-equal (list :rx source) xs)
                 (r-real source) (rh-admitted sid session source)
                 (equal (h-get :mech session) "opaque")
                 (equal (h-get :client session) client)
                 (equal (ul-spine client xs) (ul-front first final send)))
            (equal source final))
   :hints (("Goal" :use ((:instance ul-real-finish (row source))
                          (:instance ul-selected (x (list :rx source))))
            :in-theory (e/d (ul-kind) (ul-spine ul-lapse h-login r-sign-row rh-admitted))))
   :rule-classes nil))

(defthm ul-concrete-final
  (implies (and (r-concrete initial (cons (list :rx row) xs)) (r9-changed row)
                (eq (ul-kind client (list :rx row)) :sign)
                (equal (ul-spine client xs) (ul-front first final send)))
           (and (r-real final) (rh-completed final)
                (ul-session final) (equal (ul-session final) (rh-session row))
                (equal (h-get :task (ul-session final)) "sign")
                (equal (ul-id final) (ul-sid row))))
  :hints (("Goal" :use (rh-byte-g1b rh-dispatch-session
                      (:instance ul-source-is-final (source (rx-completion row xs))
                       (sid (ul-sid row)) (session (rh-session row))))
           :in-theory (e/d (rh-session rh-created r-accepted r-sign-row)
                    (ul-spine r9-changed r-real rh-source rh-completed r-last-state h-row))))
  :rule-classes nil)
