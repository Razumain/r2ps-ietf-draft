; G3f. Project a matched OPAQUE end-of-session extension, after V1.
; One selected session, one registration. No other secrets are admitted
; into this projection. The end-of-session trace is newest commit first.
(in-package "ACL2")
(include-book "erasure")
(include-book "interface")
(include-book "../../spike/server")

; The matching interface ties a complete run to a concrete V1 record
; and its confirmation. V1 abstracts the single fixed registration.
(defun cp-binding (sid tr)
  (let* ((c (sp-owner sid tr)) (record (sp-record sid tr))
         (v (sp-confirmation c (cdr record))))
    (list sid c :ctx :registration :opaque :2fa :server
          (list :transcript (len (cdr v)) (car v) (len (cdr record))))))
(defun cp-matched (b tr)
  (let ((sid (car b)) (client (cadr b)))
    (and (equal b (cp-binding sid tr))
         (sp-honest client) (sp-chain client sid tr)
         (sp-trace-p tr)
         (not (member-equal (list :reveal-session sid) tr))
         (not (member-equal '(:server-control :ctx) tr))
         (not (sp-before sid tr)))))

; All exposure observations for this binding have separate event types.
; The :later marker in cp-order tests permission at the exact prefix.
(defun cp-disclosure (b e)
  (or (equal e (list :long-term b :client))
      (equal e (list :long-term b :server))
      (equal e (list :db-leak b))))

(defun cp-tail-ok (b tr)
  (if (atom tr) (null tr)
    (let ((e (car tr)))
      (and (equal (cadr e) b)
           (if (cp-disclosure b e)
               (cp-order b (cons (list :later b) (cdr tr)))
             (member-eq (car e) '(:match :complete :client-final :server-final
                                   :erase-client :erase-server)))
           (cp-step b e (cdr tr))
           (cp-tail-ok b (cdr tr))))))

(defthm cp-tail-order
  (implies (cp-tail-ok b tr) (cp-order b tr))
  :hints (("Goal" :induct (cp-tail-ok b tr)
           :in-theory (disable cp-disclosure cp-step))))

(defthm cp-disclosure-timing
  (implies (and (cp-tail-ok b (cons e tr)) (cp-disclosure b e))
           (and (cp-both-erased b tr)
                (cp-erasure-chain :client b tr)
                (cp-erasure-chain :server b tr)))
  :hints (("Goal" :use (cp-later-safe cp-later-evidence)
           :in-theory (disable cp-disclosure cp-step cp-order
                               cp-both-erased cp-erasure-chain)))
  :rule-classes nil)

; C5 names a forward-secret AKE profile. In that idealization the two
; long-term authorities and the database are distinct, opaque objects
; with no operation recovering an old matched session key. Without
; this guarantee conservatively allow all target key information.
(defun cp-ake (role b)
  (list :ake-private role (nth 2 b)
        (if (eq role :server) :server (cadr b)) (nth 3 b)))
(defun cp-remaining (b fs history)
  (if (and fs (cp-both-erased b history)) nil
    (list (sp-key (car b)))))

; Inspect retained state at the disclosure itself, not at the end of
; the schedule. The passive database observation is limited to the
; record snapshot and OPRF material in the C5 profile.
(defun cp-late-view (b fs e history)
  (cond ((equal e (list :db-leak b)) (cp-snapshot (nth 2 b) (nth 3 b)))
        ((cp-disclosure b e)
         (cons (cp-ake (caddr e) b) (cp-remaining b fs history)))
        (t nil)))

(defun cp-late (b fs post)
  (if (atom post) nil
    (append (cp-late-view b fs (car post) (cdr post))
            (cp-late b fs (cdr post)))))

(defthm cp-no-residue
  (implies (and fs (cp-tail-ok b (cons e tr)))
           (not (member-equal (sp-key sid) (cp-late-view b fs e tr))))
  :hints (("Goal" :use cp-disclosure-timing
           :in-theory (disable cp-disclosure cp-tail-ok cp-both-erased)))
  :rule-classes nil)

(defthm cp-no-session-in-late
  (implies (and fs (cp-tail-ok b post))
           (not (member-equal (sp-key sid) (cp-late b fs post))))
  :hints (("Goal" :induct (cp-late b fs post)
           :in-theory (disable cp-disclosure cp-step cp-order cp-late-view))
          ("Subgoal *1/2" :use ((:instance cp-no-residue (e (car post))
                                  (tr (cdr post)))))))

(defthm cp-late-ready
  (ds-all-ready (cp-late b fs post) f)
  :hints (("Goal" :induct (cp-late b fs post)
           :in-theory (disable cp-disclosure cp-both-erased))))

(defthm cp-no-private-in-late
  (not (member-equal (list :private key) (cp-late b fs post)))
  :hints (("Goal" :induct (cp-late b fs post)
           :in-theory (disable cp-disclosure cp-both-erased))))
