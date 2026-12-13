;; Connect real injection to the signed label, with no logical clock.
(in-package "ACL2")
(include-book "replay")

(local
 (defthm rr-constant
   (equal (h-get :window (h-commit st req plan)) (h-get :window st))
   :hints (("Goal" :in-theory (enable h-commit h-finish h-swap h-evict h-delete h-save)))))

(local
 (defthm rr-staged
   (equal (h-get :window (h-stage st req now)) (h-get :window st))
   :hints (("Goal" :in-theory (enable h-stage h-expire h-finish h-delete)))))

(defthm rr-width
  (implies (r-real row)
           (equal (h-get :window (h-get :post row)) (h-get :window (h-get :pre row))))
  :hints (("Goal" :use (r-real-projections
                  (:instance rr-staged (st (h-get :pre row)) (req (h-get :req row))
                           (now (h-get :now row)))
                  (:instance rr-constant (st (h-get :before row))
                    (req (h-get :req row)) (plan (h-get :plan row))))
           :in-theory (e/d (r-enter h-handle h-handle-as h-process wp-at)
                           (rr-constant rr-staged)))))

(defun rr-seen (label xs)
  (if (atom xs) nil
    (or (and (eq (caar xs) :rx) (rr-enter (cadar xs))
             (equal (r-label (cadar xs)) label))
        (rr-seen label (cdr xs)))))

(local
 (defthm rr-label-fields
   (implies (equal (r-label a) (r-label b))
            (and (equal (rr-key a) (rr-key b))
                 (equal (h-get :iat (h-get :req a)) (h-get :iat (h-get :req b)))))
   :hints (("Goal" :in-theory (e/d (r-label h-replay-key)
                              (r2ps-compact-split h-registered wp-get wp-payload))))
   :rule-classes nil))

(local
 (defthm rr-occurrence
   (implies (and (equal (r-label a) (r-label b))
                 (equal (h-get :window (h-get :pre a))
                        (h-get :window (h-get :pre b))))
            (and (equal (rr-key a) (rr-key b)) (equal (rr-end a) (rr-end b))))
   :hints (("Goal" :use rr-label-fields :in-theory (disable rr-key)))
   :rule-classes nil))

(local (in-theory (disable rr-key rr-end rr-enter)))
(defthm rr-match-history
  (implies (and (r-concrete initial xs) (rr-seen (r-label row) xs)
                (equal (h-get :window (r-last-state initial xs))
                       (h-get :window (h-get :pre row))))
           (rr-prior (rr-key row) (rr-end row) xs))
  :hints (("Goal" :induct (rr-seen (r-label row) xs))
          ("Subgoal *1/2" :use ((:instance rr-occurrence (a (cadar xs)) (b row)))))
  :rule-classes nil)

(defthm rr-unique-label
  (implies (and (r-concrete initial (cons (list :rx row) xs))
                (rr-clocks (h-get :now row) xs) (rr-enter row))
           (not (rr-seen (r-label row) xs)))
  :hints (("Goal" :use (rr-byte-injective rr-match-history)
           :in-theory (disable rr-clocks rr-seen rr-prior r-last-state)))
  :rule-classes nil)

(defthm rr-dispatch-enter
  (implies (and (r-real row) (r9-changed row)) (rr-enter row))
  :hints (("Goal" :use (r-real-projections r9-dispatch-go)
           :in-theory (enable rr-enter)))
  :rule-classes nil)

;; Contrapositive of joint concrete safety. This theorem does not
;; assume the logical-clock representation or G1a/b model validity.
(defthm rr-dispatch-safe
  (let* ((req (h-get :req row)) (client (h-get :client req))
         (sid (h-get :sid req)) (session (rh-session row))
         (source (rh-source sid session xs)) (mech (h-get :mech session))
         (e (r-request :accept c row clock))
         (tr (r-accept-prefix mech client c clock row xs)))
    (implies (and (r-concrete initial (cons (list :rx row) xs)) (r9-changed row)
                  (rr-clocks (h-get :now row) xs)
                  (sp-protected c tr) (r-envelope e tr))
             (and (r9-verified row) (equal (h-get :mode req) :2fa)
                  (h-session-ok (h-get :before row) req (h-get :now row))
                  (r-earlier mech client row xs)
                  (not (rr-seen (r-label row) xs))
                  (member-equal (list :rx source) xs)
                  (r-real source) (rh-admitted sid session source)
                  (rh-completed source))))
  :hints (("Goal" :use (rr-dispatch-enter rr-unique-label
                         r-dispatch-agreement rh-byte-g1b)
           :in-theory (e/d (rh-session)
                 (rr-seen r-earlier r-last-state r9-verified sp-protected
                  rr-clocks r-envelope r-accept-prefix rh-source rh-admitted))))
  :rule-classes nil)
