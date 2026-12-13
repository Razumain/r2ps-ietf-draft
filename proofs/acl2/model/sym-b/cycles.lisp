;; G1. Newest-first sp traces. A continuation retains an occurrence (the
;; exact suffix at delivery), not a search for a packet equal to a send.
(in-package "ACL2")
(include-book "../../spike/witness")

;; Only commit after re-running the receiver in the *current* prefix.
;; The three columns are private projections of one atomic step. Each
;; records the same occurrence. No extra wire field or public event.
(defund sb-cycle (rx e tr)
  (and (sp-occurs rx tr) (equal (car rx) (list :received (nth 6 e)))
       (eq (car e) :accept) (sp-step-p e tr)
       (list (list rx (sp-event-q e) (len tr))
             (list rx (sp-rid (cadr e) (nth 4 e)))
             (list rx e) (cons e tr))))

(defthm sb-occurrence-order
  (implies (sp-occurs rx tr) (< (len (cdr rx)) (len tr)))
  :hints (("Goal" :in-theory (enable sp-occurs) :induct (sp-occurs rx tr)))
  :rule-classes :linear)

(defthm sb-cycle-evidence
  (let* ((result (sb-cycle rx e tr)) (c (cadr e)) (sid (caddr e))
         (n (nth 4 e)) (rid (sp-rid c n)) (now (len tr)))
    (implies (and (sp-trace-p tr) result)
      (and (sp-occurs rx tr) (< (len (cdr rx)) now)
           (equal (car rx) (list :received (nth 6 e)))
           (equal (car result) (list rx (sp-event-q e) now))
           (sp-verify (cadar rx) c sid (cadddr e) n (nth 5 e))
           (sp-chain c sid tr) (sp-live c sid tr) (sp-current n now)
           (equal (cadr result) (list rx rid))
           (equal (sp-hits rid now tr) 0)
           (equal (sp-hits rid now (cadddr result)) 1)
           (not (sp-earlier c n tr))
           (equal (caddr result) (list rx e))
           (sp-trace-p (cadddr result)))))
  :hints (("Goal" :use (sp-g1b-slice sp-accept-evidence sp-accept-verified sb-occurrence-order)
           :in-theory (e/d (sb-cycle sp-trace-p)
             (sp-step-p sp-accept-ok sp-verify sp-event-q sp-hits sp-current sp-chain sp-live
              sp-rid sp-occurs sp-earlier))))
  :rule-classes nil)

(defthm sb-retained-use
  (implies (and (eq (car e) :accept) (equal (cadr e) c) (equal (nth 4 e) n))
           (sp-earlier c n (append more (cons e tr))))
  :hints (("Goal" :induct (append more (cons e tr)) :in-theory (enable sp-earlier))))

;; Intervening steps may include arbitrary additional service cycles,
;; expiry, closing, exposure and other clients. No global nonce uniqueness.
(defthm sb-no-second-use
  (let ((next (append more (cons e tr))))
    (implies (and (sb-cycle rx e tr) (sp-trace-p next)
                  (equal (cadr other) (cadr e)) (equal (nth 4 other) (nth 4 e)))
             (not (sb-cycle rx2 other next))))
  :hints (("Goal" :use ((:instance sp-g1b-slice (e other)
                                  (tr (append more (cons e tr)))))
           :in-theory (e/d (sb-cycle)
             (sp-step-p sp-trace-p sp-verify sp-event-q sp-hits sp-current sp-chain
              sp-rid sp-occurs sp-earlier))))
  :rule-classes nil)

(defthm sb-signed-fields
  (implies (or (equal (sp-event-q e) (sp-event-q other))
               (equal (sp-input (cadr e) (caddr e) (cadddr e) (nth 4 e))
                      (sp-input (cadr other) (caddr other) (cadddr other) (nth 4 other)))
               (equal (sp-box (cadr e) (caddr e) (cadddr e) (nth 4 e) (nth 5 e))
                      (sp-box (cadr other) (caddr other) (cadddr other) (nth 4 other) (nth 5 other))))
           (and (equal (cadr e) (cadr other)) (equal (nth 4 e) (nth 4 other))))
  :hints (("Goal" :in-theory (enable sp-event-q sp-q sp-input sp-pub sp-box sp-sig)))
  :rule-classes nil)

(defthm sb-no-second-cycle
  (let ((next (append more (cons e tr))))
    (implies (and (sp-trace-p tr) (sb-cycle rx e tr)
                  (sp-trace-p next) (sb-cycle rx2 other next))
             (and (not (equal rx rx2))
                  (not (equal (sp-event-q e) (sp-event-q other)))
                  (not (equal (sp-input (cadr e) (caddr e) (cadddr e) (nth 4 e))
                              (sp-input (cadr other) (caddr other) (cadddr other) (nth 4 other)))))))
  :hints (("Goal" :use (sb-no-second-use sb-signed-fields sb-cycle-evidence
                         (:instance sb-cycle-evidence (rx rx2) (e other)
                                    (tr (append more (cons e tr)))))
           :in-theory (e/d (sp-verify)
             (sp-trace-p sp-event-q sp-input sp-box sp-live sp-occurs
              sp-chain sp-hits sp-current sp-earlier sp-rid))))
  :rule-classes nil)

;; Alias inventory is a trusted input. Include the canonical registration
;; even if its own label does not appear among the extra aliases.
(defun sb-exposed (c aliases tr)
  (if (atom tr) nil
    (or (and (member-eq (caar tr) '(:sign-access :extract-device))
             (or (equal c (cadar tr)) (member-equal (cadar tr) aliases)))
        (sb-exposed c aliases (cdr tr)))))

(defthm sb-cutoff
  (implies (and (sp-honest c) (not (sb-exposed c aliases tr)))
           (sp-protected c tr))
  :hints (("Goal" :induct (sb-exposed c aliases tr) :in-theory (enable sp-protected))))

(defthm sb-cycle-origin
  (let ((send (sp-select e tr)))
    (implies (and (sp-trace-p tr) (sb-cycle rx e tr)
                  (sp-honest (cadr e)) (not (sb-exposed (cadr e) aliases tr)))
             (and (sp-occurs send tr) (< (len (cdr send)) (len tr))
                  (equal (caar send) :send)
                  (equal (sp-event-q (car send)) (sp-event-q e))
                  (sp-record (caddr e) (cdr send))
                  (equal (sp-record (caddr e) (cdr send)) (sp-record (caddr e) tr))
                  (no-duplicatesp-equal (sp-map (cons e tr))))))
  :hints (("Goal" :use (sp-g1a-agreement-slice sp-g1a-record-slice
                        (:instance sp-g1a-injective-slice (tr (cons e tr)))
                        (:instance sb-cutoff (c (cadr e))))
           :in-theory (e/d (sb-cycle sp-target sp-trace-p)
             (sp-step-p sp-protected sp-honest sp-event-q sp-map sp-select sp-record
              sp-box sp-occurs sp-rid sb-exposed))))
  :rule-classes nil)

;; Two outstanding services under the same session, accepted out of
;; send order. Rechecking the first after closure or replay fails.
(defthm sb-overlap-test
  (let* ((sent (list* (list :received *sp-second*)
                      '(:send :c1 "sid1" :d2 (16 :n4) :iv2) *sp-sent*))
         (other (car *sp-twice*)) (later (cons other sent))
         (end (cons *sp-first-accept* later)))
    (and (sp-trace-p end)
         (sb-cycle sent other sent) (sb-cycle *sp-sent* *sp-first-accept* later)
         (not (sb-cycle *sp-sent* *sp-first-accept* end))
         (not (sb-cycle *sp-sent* *sp-first-accept* (cons '(:close "sid1") later)))
         (not (equal (sp-select other sent) (sp-select *sp-first-accept* later)))
         (sb-exposed :c1 '(:alias) '((:sign-access :alias)))
         (sb-exposed :c1 '(:alias) '((:extract-device :alias)))
         (not (sb-exposed :c1 '(:alias) end))))
  :rule-classes nil)
