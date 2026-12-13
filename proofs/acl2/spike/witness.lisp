; W3.2 slice only. GOALS 61b1cd6 V1 non-vacuity. No computed axioms.
(in-package "ACL2")
(include-book "server")
(include-book "wire")

(defconst *sp-params* '(3 . 7))
(defconst *sp-starts*
  (reverse
   '((:request :c1 :ep1 (0 :n1))
     (:request :c2 :ep2 (0 :n2))
     (:account :c1 (:evaluate-request 0 1 t))
     (:account :c2 (:evaluate-request 0 1 t))
     (:account :c2 (:release 0 1 t))
     (:account :c1 (:release 0 1 t))
     (:response :c1 :ep3 (0 :n1))
     (:response :c2 :ep4 (0 :n2))
     (:confirm :c2 1 (0 :n2) :ke3-ok)
     (:establish :c2 "sid2" :sign 100 (:success 0 1 t))
     (:confirm :c1 1 (0 :n1) :ke3-ok)
     (:establish :c1 "sid1" :sign 100 (:success 0 1 t)))))

; Independent observation of a malformed reception has no service effect.
(defconst *sp-packet* (sp-box :c1 "sid1" :d1 '(12 :n3) "AAAAAAAAAAAAAAAA"))
(defconst *sp-sent*
  (list* (list :received *sp-packet*) '(:received :malformed)
         '(:send :c1 "sid1" :d1 (12 :n3) "AAAAAAAAAAAAAAAA") *sp-starts*))
(defconst *sp-opened*
  (list :verified-sign *sp-wire* :c1 :d1 '(12 :n3) *sp-digest*))
(defconst *sp-first-accept*
  (sp-wire-event *sp-wire* *sp-opened* *sp-sent*))
(defconst *sp-once* (cons *sp-first-accept* *sp-sent*))
(defconst *sp-second* (sp-box :c1 "sid1" :d2 '(16 :n4) :iv2))
(defconst *sp-twice*
  (list* (list :accept :c1 "sid1" :d2 '(16 :n4) :iv2 *sp-second*)
         (list :received *sp-second*)
         '(:send :c1 "sid1" :d2 (16 :n4) :iv2) *sp-once*))

; A registered insider uses its own key, session and public input.
(defconst *sp-insider-start*
  (reverse '((:request :m :ep5 (0 :m1))
             (:account :m (:evaluate-request 0 1 t))
             (:account :m (:release 0 1 t) :matched)
             (:response :m :ep6 (0 :m1))
             (:confirm :m 1 (0 :m1) :ke3-ok)
             (:establish :m "sid3" :sign 100 (:success 0 1 t)))))
(defconst *sp-m-packet* (sp-box :m "sid3" '(:public :order) '(6 :m2) :iv3))
(defconst *sp-insider*
  (list* (list :accept :m "sid3" '(:public :order) '(6 :m2) :iv3 *sp-m-packet*)
         (list :received *sp-m-packet*) *sp-insider-start*))

(defthm sp-honest-nonvacuity-slice
  (and (sp-nk-valid *sp-twice* *sp-params*)
       (sp-nk-valid *sp-once* *sp-params*)
       (sp-nk-valid *sp-sent* *sp-params*)
       (equal *sp-first-accept*
              (list :accept :c1 "sid1" :d1 '(12 :n3) "AAAAAAAAAAAAAAAA" *sp-packet*))
       (sp-target *sp-first-accept* *sp-sent*)
       (sp-step-p *sp-first-accept* *sp-sent*)
       (sp-chain :c1 "sid1" *sp-sent*)
       (equal (sp-owner "sid1" *sp-twice*) :c1)
       (equal (sp-owner "sid2" *sp-twice*) :c2)
       (not (sp-lost "sid1" *sp-twice*))
       (equal (len (sp-map *sp-twice*)) 2)
       (no-duplicatesp-equal (sp-map *sp-twice*))
       (not (ds-check (sp-key "sid1") (sp-frame *sp-twice*)))
       (not (ds-check (sp-data "sid1" :d1) (sp-frame *sp-twice*))))
  :rule-classes nil)

(defthm sp-insider-nonvacuity-slice
  (and (sp-nk-valid *sp-insider* *sp-params*)
       (sp-chain :m "sid3" (cdr *sp-insider*))
       (sp-release-match (nth 3 *sp-insider-start*))
       (sp-nk-permits (nth 3 *sp-insider-start*) (nthcdr 4 *sp-insider-start*)
                      *sp-params*)
       (not (sp-target (car *sp-insider*) (cdr *sp-insider*))))
  :rule-classes nil)

; The exact verified input cannot commit twice in its acceptance window.
(defthm sp-idempotent-witness-slice
  (and (not (sp-step-p *sp-first-accept* *sp-once*))
       (not (sp-wire-event *sp-wire* *sp-opened* *sp-once*))
       (not (sp-wire-event *sp-wire* (list :verified-sign *sp-wire* :c1 :d1
                                          '(12 :n3) "wrong") *sp-sent*))
       (not (sp-wire-event "invalid" *sp-opened* *sp-sent*)))
  :rule-classes nil)
