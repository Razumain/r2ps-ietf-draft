;; The model send selected by agreement must have an earlier concrete
;; emission. Neither receipt nor a provider verdict can synthesize one.
(in-package "ACL2")
(include-book "simulation")

(defun r-logged (mech client c clock e xs)
  (if (atom xs) nil
    (or (and (eq (caar xs) :emit)
             (r-sign-row mech client (cadar xs))
             (equal e (r-request :send c (cadar xs) clock)))
        (r-logged mech client c clock e (cdr xs)))))

(local
 (defthm r-only-received
   (implies (eq (car e) :send)
            (not (member-equal e (r-touch c row clock))))
   :hints (("Goal" :in-theory (e/d (r-request) (r-iv r-label sp-box r-n))))))

(local
 (defthm r-no-login-send
   (implies (eq (car e) :send)
            (not (member-equal e (r-login mech c row clock tr))))
   :hints (("Goal" :in-theory
            (e/d (r-login)
                 (r-n r-header sp-phase h-pending po-i fi-slot fi-outer fi-token
                      fi-assertion fi-ka fi-uv h-ledger))))))

(local
 (defthm r-block-origin
   (implies (and (eq (car e) :send)
                 (member-equal e (r-block mech client c clock x tr)))
            (and (eq (car x) :emit) (r-sign-row mech client (cadr x))
                 (equal e (r-request :send c (cadr x) clock))))
   :hints (("Goal" :in-theory (e/d (r-block) (r-touch r-sign-row h-login))))
   :rule-classes nil))

(local
 (defthm r-selection-origin
   (implies (and (eq (car e) :send) (member-equal e (r-alpha mech client c clock xs)))
            (r-logged mech client c clock e xs))
   :hints (("Goal" :induct (r-alpha mech client c clock xs)
            :in-theory (disable r-sign-row))
           ("Subgoal *1/2" :use ((:instance r-block-origin (x (car xs))
                                (tr (r-alpha mech client c clock (cdr xs)))))))))

(local
 (defthm r-member-of-occ
   (implies (sp-occurs occ tr) (member-equal (car occ) tr))
   :hints (("Goal" :induct (sp-occurs occ tr) :in-theory (enable sp-occurs)))))

(defthm r-send-source
  (let* ((tr (r-alpha mech client c clock xs)) (prior (cons (list :received packet) tr)))
    (implies (and (sp-occurs occ prior) (eq (caar occ) :send))
             (r-logged mech client c clock (car occ) xs)))
  :hints (("Goal" :use ((:instance r-member-of-occ
                            (tr (cons (list :received packet) (r-alpha mech client c clock xs))))
                         (:instance r-selection-origin (e (car occ))))
           :in-theory (disable sp-occurs r-logged r-alpha r-member-of-occ r-selection-origin)))
  :rule-classes nil)

;; The agreement tuple carries all the concrete match fields. Its
;; equality does not constrain the rewrappable outer IV.
(defthm r-actual-match
  (implies (equal (sp-event-q (r-request :send c sender clock))
                  (sp-event-q (r-request :accept c row clock)))
           (equal (r-label sender) (r-label row)))
  :hints (("Goal" :in-theory
           (e/d (sp-event-q sp-q sp-data r-request r-label)
                (sp-input sp-box sp-h2 sp-hash r-iv wp-payload h-registered r-n
                 r2ps-compact-split wp-get))))
  :rule-classes nil)
