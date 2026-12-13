;; W5.10b. Inputs are operations, never verdicts. The same policy handles
;; both factors. Provider grants, assertion success and time are contracts.
(in-package "ACL2")
(include-book "../w510/boundaries")
(include-book "../sym-b/lookups")

(defconst *wb-peer2* '(:c0 :client1 :registration2 :principal2))
(defconst *wb-empty*
  (cons (acons *wb-peer2* (j-init (g7-empty) (g7-empty)) (car *jf-empty*)) nil))

(defun wb-slot (who factor)
  (list (case who (:other *jf-sentinel*) (:sentinel *wb-peer2*) (t *jf-peer*)) factor))
(defun wb-context (q) (if (eq (caar q) :c1) "c1" "c0"))
(defun wb-client (q) (if (eq (cadar q) :client1) "client1" "client0"))

;; Previously enrolled credentials are provisioned by executing both
;; rounds through J-NEXT. A first enrollment leaves the target empty.
(defun wb-provision (slots skip db)
  (if (atom slots) db
    (let ((q (car slots)))
      (wb-provision (cdr slots) skip
        (if (equal q skip) db
          (jf-do q (jf-final q) (jf-do q (jf-begin q) db)))))))
(defconst *wb-slots*
  (list *jf-o* *jf-f* (wb-slot :other :opaque) (wb-slot :other :fido2)
        (wb-slot :sentinel :opaque) (wb-slot :sentinel :fido2)))
(defun wb-init (skip) (wb-provision *wb-slots* skip *wb-empty*))

(defthm wb-provisioned
  (and (equal (j-gen *jf-o* (wb-init nil)) 1)
       (equal (j-gen *jf-f* (wb-init nil)) 1)
       (equal (j-gen (wb-slot :other :opaque) (wb-init nil)) 1)
       (equal (j-gen (wb-slot :sentinel :opaque) (wb-init nil)) 1)
       (equal (j-gen *jf-o* (wb-init *jf-o*)) 0)
       (equal (j-gen *jf-f* (wb-init *jf-f*)) 0)
       (equal (jf-account (wb-init nil)) '(0 0 0)))
  :rule-classes nil)

;; Inputs (slot action serial option time). The case and send index scope
;; fresh nonces and ephemeral atoms. Each generation uses its own run ID.
(defun wb-change (q op serial kind now db)
  (let* ((g (j-gen q db)) (u (eq kind :update))
         (p (g7-plan kind q g serial (+ now (if u 5 10))))
         (id (and (g7-opaque q) (list :provider q serial)))
         (a (and u (j-old q db)))
         (auth (or a (g7-grant p (list :authority q serial) (+ now 10))))
         (r (if id (r7-record q (1+ g) id :new)
              (list :credential-id (list q serial)))))
    (case op
      (:begin (list :begin q g p a))
      (:cancel (list :cancel q g p a))
      (otherwise (list :finalize q g p auth r (g7-check p r) :permit)))))

(defun wb-command (q op serial option now db)
  (let* ((s (jf-state q db)) (g (g7-g s)) (a (j-old q db))
         (r (list serial (if (eq option :update) :2fa_update :ordinary) 110)))
    (case op
      ((:begin :cancel :finalize) (wb-change q op serial option now db))
      (:reserve (list :reserve q g r))
      ((:open :replace :decline) (list :open q g r (g7-factor q g (g7-record s) r)))
      (:close (list :close q g r))
      (:timeout (list :timeout q g r))
      (:unlock (list :unlock q g (g7-unlock-ticket q g (g7-work s))))
      (:revoke (list :revoke (car q) (list :revocation-authorized (car q))))
      (:block (list :block q g))
      (:end (list :end q g a))
      ((:private :wrong) (list :service q g (and (eq op :private) a) :private option))
      (:unknown (list :service q g nil :unset))
      (otherwise (list :service q g nil :public option)))))

(defun wb-mode (e op)
  (if (or (eq op :wrong) (eq op :unknown)) :1fa (j-required e *j-map*)))

(defun wb-admin (q e db)
  (case (car e)
    (:revoke (caddr e))
    (:unlock (j-lock q (jf-state q db)))
    (:block (list :policy-block q (j-gen q db)))))

(defun wb-args (q e m n iat checks op db)
  (list e m n iat checks (not (eq op :decline)) (eq op :replace)
        (wb-admin q e db)
        (and (eq (car e) :begin) (g7-opaque q)
             (list :provider q (g7-run (cadddr e))))))

;; Use the two contextual channels, selecting the registration and session
;; from the receiving side. Neither lookup uses a supplied event result.
(defun wb-view (q a m nonce kind db)
  (let* ((c (wb-context q)) (x (wb-client q)) (f (cadr q))
         (sid (j-sid a)) (run (nth 4 a)) (reg (j-reg (car q) db)))
    (cx-commit c
      (list (cons (cx-cell :registration x) (and reg (cx-binding c x)))
            (cons (cx-cell :policy x) (and (not (j-dead reg)) :allow))
            (cons (cx-cell :session sid) (and a (cx-record c x sid f run)))
            (cons (cx-cell :pending nonce)
                  (and (not (eq kind :request)) (cx-pending c x m sid f run nonce))))
      nil)))

(defun wb-receive (route wire) (cons route wire))

(defun wb-check (receipt q a kind db)
  (let* ((packet (cdr receipt)) (header (car packet)) (inner (caddr packet))
         (m (if (eq (car header) :r2ps-1fa) :1fa :2fa))
         (c (wb-context q)) (x (wb-client q))
         (sid (and (eq m :2fa) (j-sid a))) (epk (and (eq m :1fa) (nth 4 header)))
         (nonce (nth 5 inner)) (data (nth 6 inner))
         (view (wb-view q (and sid a) m nonce kind db))
         (log (sb-lookups c x (sb-receipt-cells x m kind sid nonce) view)))
    (and (equal (car receipt) (list c x))
         (cx-receive c x m kind sid (cadr q) (and sid (nth 4 a)) epk nonce data packet
                     (sb-cache log))
         (list m nonce data log))))

(defun wb-seal (q a mode kind nonce data epk)
  (cx-envelope mode kind (wb-context q) (wb-client q) (and (eq mode :2fa) (j-sid a))
               (cadr q) (and (eq mode :2fa) (nth 4 a))
               (and (eq mode :1fa) epk) nonce data))

(defthm wb-scope-control
  (let* ((q *jf-o*) (other (wb-slot :other :opaque)) (db (wb-init nil))
         (wire (wb-seal q nil :1fa :request :n :data :epk)))
    (and (wb-check (wb-receive '("c0" "client0") wire) q nil :request db)
         (not (wb-check (wb-receive '("c1" "client0") wire) other nil :request db))
         (not (wb-check (wb-receive '("c0" "client0") (update-nth 2 nil wire))
                        q nil :request db))))
  :rule-classes nil)
