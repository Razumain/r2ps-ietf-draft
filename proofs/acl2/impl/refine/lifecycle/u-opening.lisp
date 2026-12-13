;; Locate the paid KE2 in the very same history as the admitted run.
(in-package "ACL2")
(include-book "u-source")
(include-book "../coverage")

(local (in-theory (disable r-real ul-kind ul-sign-kind r-concrete h-pending
                            r-last-state rx-begin rx-run rx-first rh-completed
                            h-run-key ul-session r9-changed ul-id rh-session)))

(local
 (defthm ul-finish-member
   (implies (and (r-concrete initial xs) (member-equal (cons :finish final) (ul-spine client xs)))
            (and (member-equal (list :rx final) xs)
                 (h-login (h-get :req final))
                 (equal (h-get :mech (h-get :req final)) "opaque")
                 (equal (h-get :client (h-get :req final)) client)))
   :hints (("Goal" :induct (ul-spine client xs)
            :in-theory (e/d (ul-kind r-concrete) (h-login r-sign-row ul-lapse))))
   :rule-classes nil))

(local
 (defthm ul-match-run
   (let ((q (h-get :req final)))
     (implies (and (r-real source) (rx-first (h-run-key q) run source)
                   (h-login q) (equal (h-get :mech q) "opaque")
                   (equal (h-get :client q) client))
              (and (eq (h-get :op source) :start)
                   (h-login (h-get :req source)) (h-opaque (h-get :req source))
                   (member-eq (ul-kind client (list :rx source)) '(:start :other)))))
   :hints (("Goal" :use ((:instance r-real-projections (row source)))
            :in-theory (e/d (h-run-key h-run-id ul-kind h-login rx-first h-opaque)
                  (ul-lapse r-sign-row h-decide h-handle h-stage h-read r-enter))))
   :rule-classes nil))

(local
 (defthm ul-source-pick
   (implies (and (equal (ul-spine client xs) (ul-front first final send))
                 (member-equal (list :rx source) xs)
                 (member-eq (ul-kind client (list :rx source)) '(:start :other)))
            (equal source first))
   :hints (("Goal" :use ((:instance ul-selected (x (list :rx source))))
            :in-theory (disable ul-spine)))
   :rule-classes nil))

(local
 (defthm ul-older-member
   (implies (member-equal v (rx-older x xs)) (member-equal v xs))
   :hints (("Goal" :induct (rx-older x xs)))
   :rule-classes nil))

(defthm ul-opening
  (let* ((older (rx-older (list :rx final) xs))
         (source (rx-begin final older)))
    (implies (and (r-concrete initial xs) (rh-completed final)
                  (equal (ul-spine client xs) (ul-front first final send)))
             (and (equal source first)
                  (member-equal (list :rx first) older)
                  (r-real first)
                  (rx-first (h-run-key (h-get :req final)) (rx-run final) first)
                  (eq (h-get :op first) :start)
                  (h-login (h-get :req first)) (h-opaque (h-get :req first)))))
  :hints (("Goal"
           :use (ul-finish-member
                 (:instance rx-suffix (x (list :rx final)))
                 (:instance rx-opening (row final) (xs (rx-older (list :rx final) xs)))
                 (:instance ul-older-member (x (list :rx final))
                    (v (list :rx (rx-begin final (rx-older (list :rx final) xs)))))
                 (:instance ul-match-run (run (rx-run final))
                         (source (rx-begin final (rx-older (list :rx final) xs))))
                 (:instance ul-source-pick (source (rx-begin final (rx-older (list :rx final) xs)))))
           :in-theory (disable ul-spine rx-older h-login h-opaque)))
  :rule-classes nil)

(defthm ul-paid-opening
  (implies (and (r-concrete initial xs) (rh-completed final)
                (equal (ul-spine client xs) (ul-front first final send))
                (equal (h-get :phase (h-get :req first)) "evaluate"))
           (and (rc-release first) (rc-payment first)
                (equal (rx-run final) (h-get :args (h-get :plan first)))))
  :hints (("Goal" :use (ul-opening (:instance rc-accounted (row first)))
           :in-theory (e/d (rx-first rc-release)
               (rc-payment ul-spine ul-front h-opaque h-login rx-older r5-evaluation))))
  :rule-classes nil)
