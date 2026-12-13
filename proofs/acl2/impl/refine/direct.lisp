;; A stronger origin result without the logical-clock, factor or policy
;; coupling. Only the two packet-source conditions and protected signing
;; role are needed here. Injective selection uses the full simulation.
(in-package "ACL2")
(include-book "agreement")
(include-book "route-dispatch")

(local
 (defthm r-well-formed-append
   (equal (sp-shapes (append x y)) (and (sp-shapes x) (sp-shapes y)))
   :hints (("Goal" :induct (sp-shapes x) :in-theory (enable sp-shapes)))))

(local
 (defthm r-login-forms
   (sp-shapes (r-login mech c row clock tr))
   :hints (("Goal" :in-theory
            (e/d (r-login sp-shapes sp-shape)
                 (fi-slot fi-outer fi-ka fi-token fi-assertion fi-uv r-header
                   sp-phase h-pending po-i r-n h-ledger))))))

(local
 (defthm r-event-forms
   (sp-shapes (r-block mech client c clock x tr))
   :hints (("Goal" :in-theory (e/d (r-block r-request sp-shape sp-shapes)
                          (r-n r-iv sp-box r-sign-row h-login))))))

(defthm r-always-shaped
  (sp-shapes (r-alpha mech client c clock xs))
  :hints (("Goal" :induct (r-alpha mech client c clock xs)
           :in-theory (enable sp-shapes))))

(local
 (defthm r-direct-source
   (let ((occ (sp-select e tr)))
     (implies (and (sp-shapes tr) (sp-target e tr) (r-envelope e tr))
              (and (sp-occurs occ tr) (equal (caar occ) :send)
                   (equal (sp-event-q (car occ)) (sp-event-q e)))))
   :hints (("Goal" :use (r-network-knowledge
                           (:instance sp-unforgeable (c (cadr e)) (sid (caddr e))
                              (d (cadddr e)) (n (nth 4 e)) (iv (nth 5 e)))
                           (:instance sp-find-exact (q (sp-event-q e)) (xs tr)))
            :in-theory (e/d (sp-target sp-select sp-event-q)
                   (sp-q sp-box sp-occurs sp-find sp-protected sp-shapes ds-check
                    sp-frame r-no-aead-forgery r-no-forgery))))
   :rule-classes nil))

(local
 (defthm r-earlier-match
   (implies (and (r-logged mech client c clock e xs)
                 (equal (sp-event-q e) (sp-event-q (r-request :accept c row clock))))
            (r-earlier mech client row xs))
   :hints (("Goal" :induct (r-logged mech client c clock e xs)
            :in-theory (disable r-sign-row sp-event-q))
           ("Subgoal *1/2" :use ((:instance r-actual-match (sender (cadar xs))))))
   :rule-classes nil))

(defthm r-no-unmatched-accept
  (let ((e (r-request :accept c row clock))
        (tr (r-accept-prefix mech client c clock row xs)))
    (implies (and (sp-target e tr) (r-envelope e tr))
             (r-earlier mech client row xs)))
  :hints (("Goal" :use ((:instance r-direct-source
                         (e (r-request :accept c row clock))
                         (tr (r-accept-prefix mech client c clock row xs)))
                       (:instance r-send-source
                         (occ (sp-select (r-request :accept c row clock)
                                (r-accept-prefix mech client c clock row xs)))
                         (packet (nth 6 (r-request :accept c row clock))))
                       (:instance r-earlier-match
                         (e (car (sp-select (r-request :accept c row clock)
                                     (r-accept-prefix mech client c clock row xs))))))
           :in-theory (e/d (sp-shapes sp-shape)
                    (sp-select sp-target sp-event-q sp-occurs r-logged r-earlier
                     r-envelope r-alpha))))
  :rule-classes nil)

(local
 (defthm r-request-owner
   (equal (cadr (r-request :accept c row clock)) c)
   :hints (("Goal" :in-theory (enable r-request)))))

;; The conclusion references the concrete dispatch and checked signer.
;; No SP/FI trace, authorization or live-state premise is required.
(defthm r-dispatch-agreement
  (let* ((req (h-get :req row)) (client (h-get :client req))
         (sid (h-get :sid req)) (session (h-row :sessions sid (h-get :pre row)))
         (mech (h-get :mech session)) (e (r-request :accept c row clock))
         (tr (r-accept-prefix mech client c clock row xs)))
    (implies (and (r-concrete initial (cons (list :rx row) xs)) (r9-changed row)
                  (sp-protected c tr) (r-envelope e tr))
             (and (r9-verified row) (eq (h-get :mode req) :2fa)
                  (h-session-ok (h-get :before row) req (h-get :now row))
                  (r-earlier mech client row xs))))
  :hints (("Goal" :use (r9-g2-dispatch
                  (:instance r-no-unmatched-accept
                    (client (h-get :client (h-get :req row)))
                    (mech (h-get :mech (h-row :sessions (h-get :sid (h-get :req row))
                                              (h-get :pre row))))))
           :in-theory (e/d (sp-target)
                (sp-protected r-accept-prefix r-envelope r9-changed h-session-ok
                 r-earlier r-last-state r9-verified))))
  :rule-classes nil)
