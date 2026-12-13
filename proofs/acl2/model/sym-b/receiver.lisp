;; G1/G2. Executable deferred receiver for the fixed free-term service.
;; Recover a candidate from the retained delivery, then require a complete
;; verified open at commit. Only the receiver can inspect these terms.
(in-package "ACL2")
(include-book "cycles")

(defund sb-candidate (packet)
  (let* ((signature (caddr packet)) (signed (caddr signature))
         (data (cadr (caddr signed))))
    (list :accept (cadr (cadr signature)) (caddr (nth 4 packet))
          (if (eq (car data) :public) data (caddr data))
          (nth 4 (cadr (cadr signed))) (cadddr packet) packet)))

(defthm sb-decode-box
  (equal (sb-candidate (sp-box c sid d n iv))
         (list :accept c sid d n iv (sp-box c sid d n iv)))
  :hints (("Goal" :in-theory (enable sb-candidate sp-box sp-h2 sp-sig sp-cap
                                      sp-input sp-pub sp-data))))

(defund sb-process (rx tr)
  (sb-cycle rx (sb-candidate (cadar rx)) tr))

;; No choice of client, service data or nonce by the event observer.
(defthm sb-process-canonical
  (let* ((e (sb-candidate (cadar rx))) (result (sb-process rx tr)))
    (implies (and (sp-trace-p tr) result)
      (and (equal (cadar rx) (sp-box (cadr e) (caddr e) (cadddr e) (nth 4 e) (nth 5 e)))
           (equal (caddr result) (list rx e))
           (equal (cadddr result) (cons e tr))
           (sp-trace-p (cadddr result)))))
  :hints (("Goal" :use ((:instance sb-cycle-evidence (e (sb-candidate (cadar rx)))))
           :in-theory (e/d (sb-process sb-cycle sp-verify)
             (sp-occurs sp-step-p sp-event-q sp-rid sp-trace-p sp-box sp-earlier
              sp-chain sp-live sp-current sp-hits))))
  :rule-classes nil)

(defthm sb-deferred-once
  (let ((end (cadddr (sb-process rx tr))))
    (implies (and (sp-trace-p tr) (sb-process rx tr)
                  (sp-trace-p (append more end)))
             (not (sb-process rx (append more end)))))
  :hints (("Goal" :use (sb-process-canonical
                         (:instance sb-no-second-cycle (e (sb-candidate (cadar rx)))
                          (other (sb-candidate (cadar rx))) (rx2 rx)))
           :in-theory (e/d (sb-process) (sp-trace-p sp-box sp-input sp-event-q))))
  :rule-classes nil)

;; Two clients have outstanding requests. Close the other session between
;; commits. The insider case exercises G1b without any signing cutoff.
(defthm sb-two-clients
  (let* ((packet (sp-box :c2 "sid2" :d2 '(15 :other) :iv2))
         (both (list* (list :received packet)
                      '(:send :c2 "sid2" :d2 (15 :other) :iv2) *sp-sent*))
         (first (sb-process both both))
         (mid (cons '(:close "sid2") (cadddr first)))
         (second (sb-process *sp-sent* mid)))
    (and first second (sp-trace-p (cadddr second))
         (equal (cadr (cadr (caddr first))) :c2)
         (equal (cadr (cadr (caddr second))) :c1)
         (not (sb-process (cdr *sp-sent*) *sp-sent*))
         (equal (cadddr (sb-process (cdr *sp-insider*) (cdr *sp-insider*))) *sp-insider*)))
  :rule-classes nil)
