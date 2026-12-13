; G4a/b, one exchange, signed-header profile. A single registration,
; a single nonce and a single result per projection allow local atom
; names. The model's fixed signature tag names a role, not the concrete
; algorithm. No equality or freshness across projections is inferred.
(in-package "ACL2")
(include-book "../../model/response/origin")

(defconst *r4-peer* '(:server :context :client :registration))

(defund r4-config (sid)
  (declare (xargs :guard t))
  (list (cons (list (ra-ssk *r4-peer*) sid) *r4-peer*)))

(defund r4-q (sid stamp distant)
  (declare (xargs :guard t))
  (ec-call (ra-request-at *r4-peer* :nonce (if sid :sign :create-session)
                          sid (if distant :other (if sid :document :final)) stamp)))

(defund r4-a (sid value expiry stamp prot)
  (declare (xargs :guard t))
  (let* ((mode (if sid :2fa :1fa))
         (data (cond ((not value) '(:success nil))
                     (sid (ec-call (ra-signed-data :result)))
                     (t (ec-call (ra-created-data value expiry))))))
    (list *r4-peer* :nonce mode sid data stamp
          (ra-header *r4-peer* mode sid prot))))

; No server event in the local case. In the linked case, the server
; request receipt and emission have different indices from send/delivery.
; The two envelopes need not share an IV.
(defund r4-prefix (q sq a deadline now iv sent-iv)
  (declare (xargs :guard t))
  (let ((send (list :send q deadline)))
    (list* (list :deliver :client :route (ra-wire t a iv))
           (list :tick now)
           (if sent-iv
               (list (list :reply 1 a (ra-wire t a sent-iv))
                     (list :request sq) send)
             (list send)))))

(defund r4-event (a now sent-iv)
  (declare (xargs :guard t))
  (list :accept (if sent-iv 4 2) 0 a now))

(defund r4-shape (sid value expiry issued stamp prot deadline now iv)
  (declare (xargs :guard t))
  (and (or (not sid) (stringp sid))
       (or (not value) (and (stringp value) (natp expiry)))
       (natp issued) (natp stamp) prot (natp deadline) (natp now)
       (< now deadline) iv))

(local
 (defthm r4-shape-fields
   (let ((q (r4-q sid issued distant)) (a (r4-a sid value expiry stamp prot)))
     (implies (r4-shape sid value expiry issued stamp prot deadline now iv)
              (and (ra-request-p q) (ra-match q a) (ra-profile a)
                   (ra-configured (r4-config sid) a)
                   (equal (car a) *r4-peer*) (equal (car q) *r4-peer*)
                   (natp deadline) (natp now) (< now deadline) iv)))
   :hints (("Goal" :in-theory
            (enable r4-q r4-a r4-shape r4-config ra-request-p ra-match
                    ra-profile ra-configured ra-schema ra-scope ra-ssk ra-field)))
   :rule-classes nil))

(local
 (defthm r4-frame-open
   (implies (and (ra-profile a) (ra-match q a) iv)
            (and (equal (ra-open t (car q) (nth 2 q) (nth 3 q)
                                 (ra-wire t a iv)) a)
                 a (equal (nth 2 a) (nth 2 q))
                 (equal (cadr a) (cadr q))
                 (ra-schema q (nth 4 a))))
   :hints (("Goal" :use (:instance ra-open-roundtrip (fix t))
            :in-theory (e/d (ra-match ra-scope ra-profile)
                            (ra-header-p ra-schema ra-scope-p))))
   :rule-classes nil))

(local
 (defthm r4-frame-wire
   (and (equal (ra-iv (ra-wire t a iv)) iv)
        (equal (ra-wire-input (ra-wire t a iv)) (ra-input t a)))
   :hints (("Goal" :in-theory (enable ra-wire ra-iv ra-wire-input ra-field)))))

(local
 (defthm r4-frame-valid
   (let ((tr (r4-prefix q sq a deadline now iv sent-iv))
         (e (r4-event a now sent-iv)))
     (implies (and (ra-request-p q) (ra-match q a) (ra-profile a)
                   (ra-configured cfg a) (equal (car q) *r4-peer*)
                   (ra-request-p sq) (ra-match sq a)
                   (natp deadline) (natp now) (< now deadline) iv)
              (and (ra-valid t cfg tr) (ra-step t cfg e tr)
                   (equal (car e) :accept))))
   :hints (("Goal" :use r4-frame-open
            :in-theory (enable r4-prefix r4-event ra-valid ra-step ra-emission
                               ra-client ra-now ra-pending ra-at ra-disposition
                               ra-latest ra-closed)))
   :rule-classes nil))

(local
 (defthm r4-frame-origin
   (let ((tr (r4-prefix q sq a deadline now iv sent-iv)))
     (implies (and sent-iv (equal (car a) *r4-peer*))
              (and (ra-c2 t tr) (ra-safe (car a) tr))))
   :hints (("Goal" :in-theory (enable r4-prefix ra-c2 ra-safe ra-source)))
   :rule-classes nil))

(local
 (defthm r4-transfer-abstract
   (let ((tr (r4-prefix q sq a deadline now iv sent-iv))
         (e (r4-event a now sent-iv)))
     (implies (and (ra-request-p q) (ra-request-p sq)
                   (ra-match q a) (ra-match sq a)
                   (ra-profile a) (ra-configured cfg a)
                   (equal (car q) *r4-peer*) (equal (car a) *r4-peer*)
                   (natp deadline) (natp now) (< now deadline) iv)
              (and (ra-valid t cfg tr)
                   (ra-step t cfg e tr)
                   (ra-local-result t cfg e tr)
                   (implies (ra-eligible other a now tr) (equal other 0))
                   (ra-closed 0 (cons e tr))
                   (implies sent-iv (ra-peer-result cfg e tr)))))
   :hints (("Goal"
            :use (r4-frame-valid r4-frame-origin
                  (:instance ra-g4a (fix t) (j nil)
                             (tr (r4-prefix q sq a deadline now iv sent-iv))
                             (e (r4-event a now sent-iv)))
                  (:instance ra-g4b-origin
                             (tr (r4-prefix q sq a deadline now iv sent-iv))
                             (e (r4-event a now sent-iv))))
            :in-theory (e/d (r4-event ra-closed)
                            (ra-peer-result ra-local-result ra-eligible))))
   :rule-classes nil))

; Proof obligations for the event construction only. No validity,
; origin, crypto or local acceptance hypotheses over the abstract trace.
(defthm r4-transfer
  (let* ((q (r4-q sid issued nil))
         (sq (r4-q sid received distant))
         (a (r4-a sid value expiry stamp prot))
         (cfg (r4-config sid))
         (tr (r4-prefix q sq a deadline now iv sent-iv))
         (e (r4-event a now sent-iv)))
    (implies (and (r4-shape sid value expiry issued stamp prot deadline now iv)
                  (natp received))
             (and (ra-valid t cfg tr)
                  (ra-step t cfg e tr)
                  (ra-local-result t cfg e tr)
                  (implies (ra-eligible other a now tr) (equal other 0))
                  (ra-closed 0 (cons e tr))
                  (implies sent-iv (ra-peer-result cfg e tr)))))
  :hints (("Goal"
           :use ((:instance r4-transfer-abstract
                            (q (r4-q sid issued nil))
                            (sq (r4-q sid received distant))
                            (a (r4-a sid value expiry stamp prot))
                            (cfg (r4-config sid)))
                 (:instance r4-shape-fields (distant nil))
                 (:instance r4-shape-fields (issued received)))
           :in-theory (enable r4-shape)))
  :rule-classes nil)
