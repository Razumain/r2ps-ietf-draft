;; Locate the earlier run and the one admitted session in the same
;; concrete history. No schedule check appears in this derivation.
(in-package "ACL2")
(include-book "source")

(local (in-theory (disable r-real uf-kind uf-sign-kind r-concrete h-pending
                            r-last-state rx-begin rx-run rx-first rh-completed
                            h-run-key ul-session r9-changed ul-id rh-session
                            h-login r-sign-row ul-lapse uf-args uf-terminal)))

(local
 (defthm uf-picked-final
   (implies (and (member-equal (list :rx source) xs)
                 (r-real source) (rh-admitted sid session source)
                 (equal (h-get :mech session) "fido2")
                 (equal (h-get :client session) client)
                 (equal (uf-spine client xs) (uf-front first final send)))
            (equal source final))
   :hints (("Goal" :use ((:instance uf-admitted (row source))
                          (:instance uf-selected (x (list :rx source))))
            :in-theory (e/d (uf-kind) (uf-spine rh-admitted))))
   :rule-classes nil))

(local
 (defthm uf-older-member
   (implies (member-equal v (rx-older x xs)) (member-equal v xs))
   :hints (("Goal" :induct (rx-older x xs)))
   :rule-classes nil))

(local
 (defthm uf-same-slot
   (let ((q (h-get :req final)))
     (implies (and (r-real source) (rx-first (h-run-key q) run source)
                   (h-login q) (equal (h-get :mech q) "fido2")
                   (equal (h-get :client q) client))
              (and (eq (h-get :op source) :start)
                   (h-login (h-get :req source))
                   (equal (h-get :mech (h-get :req source)) "fido2")
                   (member-eq (uf-kind client (list :rx source)) '(:issue :other)))))
   :hints (("Goal" :use ((:instance r-real-projections (row source)))
            :in-theory (e/d (h-run-key h-run-id uf-kind h-login rx-first)
                  (h-decide h-handle h-stage h-read r-enter))))
   :rule-classes nil))

(local
 (defthm uf-picked-first
   (implies (and (equal (uf-spine client xs) (uf-front first final send))
                 (member-equal (list :rx source) xs)
                 (member-eq (uf-kind client (list :rx source)) '(:issue :other)))
            (equal source first))
   :hints (("Goal" :use ((:instance uf-selected (x (list :rx source))))
            :in-theory (disable uf-spine)))
   :rule-classes nil))

(defthm uf-link-final
  (implies (and (r-concrete initial (cons (list :rx row) xs)) (r9-changed row)
                (r-sign-row "fido2" client row)
                (equal (uf-spine client xs) (uf-front first final send)))
           (and (member-equal (list :rx final) xs) (r-real final) (rh-completed final)
                (eq (h-get :op final) :finish)
                (h-login (h-get :req final))
                (equal (h-get :mech (h-get :req final)) "fido2")
                (equal (h-get :client (h-get :req final)) client)
                (eq (uf-terminal final) :consumed)
                (ul-session final) (equal (ul-session final) (rh-session row))
                (equal (h-get :task (ul-session final)) "sign")
                (equal (ul-id final) (ul-sid row))))
  :hints (("Goal" :use (rh-byte-g1b rh-dispatch-session
                      (:instance uf-admitted (row (rx-completion row xs))
                       (sid (ul-sid row)) (session (rh-session row)))
                      (:instance uf-picked-final (source (rx-completion row xs))
                       (sid (ul-sid row)) (session (rh-session row))))
           :in-theory (e/d (r-concrete rh-session rh-created r-sign-row ul-id ul-session)
                    (uf-spine rh-source r-last-state h-row))))
  :rule-classes nil)

(defthm uf-link-open
  (let* ((older (rx-older (list :rx final) xs))
         (source (rx-begin final older)))
    (implies (and (r-concrete initial (cons (list :rx row) xs)) (r9-changed row)
                  (r-sign-row "fido2" client row)
                  (equal (uf-spine client xs) (uf-front first final send))
                  (equal (h-get :phase (h-get :req first)) "challenge"))
             (and (equal source first)
                  (member-equal (list :rx first) older)
                  (r-real first)
                  (consp (uf-challenge first))
                  (equal (rx-run final) (uf-args first)))))
  :hints (("Goal"
           :use (uf-link-final
                 (:instance rx-suffix (x (list :rx final)))
                 (:instance rx-opening (row final) (xs (rx-older (list :rx final) xs)))
                 (:instance uf-older-member (x (list :rx final))
                    (v (list :rx (rx-begin final (rx-older (list :rx final) xs)))))
                 (:instance uf-same-slot (run (rx-run final))
                         (source (rx-begin final (rx-older (list :rx final) xs))))
                 (:instance uf-picked-first (source (rx-begin final (rx-older (list :rx final) xs))))
                 uf-issue)
           :in-theory (e/d (r-concrete uf-args rx-first)
                         (uf-spine rx-older uf-challenge))))
  :rule-classes nil)
