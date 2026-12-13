; GOALS 208-214, 647 and 724-729. Batches at existing RA commit
; indices hold the four fields of W1.8 Erase in declaration order.
; No new event. Treat a batch as the cleanup phase of that decision.
; Actual implementation timing within a commit, effective erasure of
; every alias and completeness of the device interface are contracts.
(in-package "ACL2")
(include-book "projection-erase")
(include-book "../sym-c/g3-witness")

(defun p4g-field (endpoint b material key i batches)
  (member-equal (list endpoint b material key)
                (cdr (assoc-equal i batches))))
(defun p4g-map (endpoint b key shared epk i batches)
  (append
   (if (p4g-field endpoint b :cek key i batches)
       (list (cons (list b :cek) i)) nil)
   (if (p4g-field endpoint b :shared shared i batches)
       (list (cons (list b :shared) i)) nil)
   (if (p4g-field endpoint b :ephemeral epk i batches)
       (list (cons (list b :ephemeral) i)) nil)))
(defun p4g-marked (endpoint b key shared i batches)
  (and (p4g-field endpoint b :cek key i batches)
       (p4g-field endpoint b :shared shared i batches)))
(defthm p4g-erase-map
  (let ((m (p4g-map role b key shared epk i batches)))
    (and (iff (g3-endpoint b m at)
              (and (natp i) (natp at) (< i at)
                   (p4g-marked role b key shared i batches)))
         (iff (g3-cleared b :ephemeral m at)
              (and (natp i) (natp at) (< i at)
                   (p4g-field role b :ephemeral epk i batches)))))
  :hints (("Goal" :in-theory (e/d (g3-cleared g3-endpoint)
                                   (p4g-field)))))
(local (in-theory (disable p4g-map p4g-field p4g-marked g3-cleared
                           g3-endpoint ra-at ra-before ra-origin ra-iv
                           ra-valid ra-step ra-safe ra-c2 ra-profile
                           ra-input ra-wire mi-rkey ra-checked ra-emitted
                           ra-local-result ra-peer-result)))

; The envelope identity names the server's occurrence, not merely
; signed content. Require the exact delivered ciphertext separately.
; C2 establishes signed origin only, independently of IV provenance.
(defun p4g-matched (cfg e tr)
  (let* ((a (cadddr e)) (rx (cadr e)) (j (ra-origin t rx tr)))
    (and (ra-valid t cfg tr) (ra-step t cfg e tr)
         (eq (car e) :accept) (eq (ra-field 2 a) :1fa)
         (ra-c2 t tr) (ra-safe (car a) tr)
         (equal (cadddr (ra-at rx tr)) (cadddr (ra-at j tr))))))
(defun p4g-object (e tr)
  (let ((j (ra-origin t (cadr e) tr)))
    (list (car (cadddr e)) j (cadddr (ra-at j tr)))))
(defun p4g-reply-clean (e tr shared epk batches)
  (let* ((j (ra-origin t (cadr e) tr)) (b (p4g-object e tr))
         (k (mi-rkey (cadddr e))) (i (len tr)))
    (g3-clean :response b
              (p4g-map :client b k shared epk i batches)
              (p4g-map :server b k shared epk j batches)
              (+ 1 i))))
(defthm p4g-clean-iff
  (let* ((a (cadddr e)) (j (ra-origin t (cadr e) tr))
         (k (mi-rkey a)) (b (p4g-object e tr)) (i (len tr)))
    (implies (p4g-matched cfg e tr)
             (and (ra-emitted cfg j tr) (equal (caddr (ra-at j tr)) a)
                  (ra-local-result t cfg e tr)
                  (< j (cadr e)) (< (cadr e) i)
                  (iff (p4g-reply-clean e tr shared epk batches)
                       (and (p4g-marked :server b k shared j batches)
                            (p4g-marked :client b k shared i batches)
                            (p4g-field :server b :ephemeral epk j batches))))))
  :hints (("Goal" :use ra-g4b-origin
           :in-theory (e/d (ra-peer-result g3-clean)
                           (ra-field ra-scope ra-class p4g-object))))
  :rule-classes nil)

; Sender signing exposure is added to the retained service frame.
; If the matching endpoint evidence is incomplete, expose the whole
; wrapping key conservatively, exactly as in the Package C interface.
(defun p4g-after-1fa (e tr shared epk batches)
  (let* ((a (cadddr e)) (signer (ra-ssk (car a))))
    (cons signer
          (append (if (p4g-reply-clean e tr shared epk batches)
                      nil (list (mi-rkey a)))
                  (g3-frame (mi-public nil tr) nil)))))
(local
 (defthm p4g-signing-disclosure
   (implies (ra-valid t cfg tr)
            (g3-outputs (cons (ra-ssk p) (mi-public nil tr))))
   :hints (("Goal" :use ((:instance mi-public-frame (fix t) (xs nil))
                          (:instance g3-published (pub (mi-public nil tr))))
            :in-theory (e/d (ra-ssk g3-output g3-outputs dy-old ds-op)
                            (mi-public g3-published ra-field))))))
(defthm p4g-1fa-disclosure
  (let* ((a (cadddr e)) (f (p4g-after-1fa e tr shared epk batches)))
    (implies (p4g-matched cfg e tr)
             (and (member-equal (ra-ssk (car a)) f)
                  (iff (derivable-p (mi-rkey a) f)
                       (not (p4g-reply-clean e tr shared epk batches)))
                  (implies (p4g-reply-clean e tr shared epk batches)
                           (not (derivable-p (ra-input t a) f))))))
  :hints (("Goal"
           :use ((:instance p4g-signing-disclosure (p (car (cadddr e))))
                 (:instance g3-rkey (a (cadddr e)) (tr nil)
                            (xs (cons (ra-ssk (car (cadddr e))) (mi-public nil tr))))
                 (:instance g3-private-input (x (ra-input t (cadddr e))) (tr nil)
                            (xs (cons (ra-ssk (car (cadddr e))) (mi-public nil tr))))
                 (:instance mi-observed (x (mi-rkey (cadddr e)))
                            (f (p4g-after-1fa e tr shared epk batches))))
           :in-theory (e/d (g3-frame ra-input sp-shapes)
                           (p4g-signing-disclosure p4g-reply-clean mi-public
                            ra-ssk ra-field ra-digest derivable-p g3-outputs))))
  :rule-classes nil)

; The original ciphertext remains observable past the signing exposure.
(defthm p4g-wire-published
  (implies (eq (car (ra-at j tr)) :reply)
           (member-equal (cadddr (ra-at j tr)) (mi-public nil tr)))
  :hints (("Goal" :induct (ra-at j tr) :in-theory (enable ra-at mi-public)))
  :rule-classes nil)
(defthm p4g-retained-ciphertext
  (implies (p4g-matched cfg e tr)
           (member-equal (cadddr (ra-at (cadr e) tr))
                         (p4g-after-1fa e tr shared epk batches)))
  :hints (("Goal" :use (p4g-clean-iff
                        (:instance p4g-wire-published
                                   (j (ra-origin t (cadr e) tr))))
           :in-theory (e/d (g3-frame ra-emitted)
                           (mi-public p4g-reply-clean ra-match
                            ra-configured ra-field))))
  :rule-classes nil)

; Same delivery and same material, moving just the client evidence
; to the delivery commit instead of the processing commit.
(defthm p4g-1fa-example
  (let* ((e (ra-at 4 *ra-run*)) (tr (ra-before 4 *ra-run*))
         (b (p4g-object e tr)) (k (mi-rkey *ra-a1*))
         (sender (list 2 (list :server b :cek k) (list :server b :shared :ss)
                       (list :server b :ephemeral :sender)))
         (recv (list 4 (list :client b :cek k) (list :client b :shared :ss)))
         (tags (list sender recv)) (wrong (list sender (cons 3 (cdr recv)))))
    (and (p4g-matched *ra-cfg* e tr)
         (equal (ra-origin t (cadr e) tr) 2)
         (p4g-reply-clean e tr :ss :sender tags)
         (member-equal *ra-w1* (p4g-after-1fa e tr :ss :sender tags))
         (not (derivable-p k (p4g-after-1fa e tr :ss :sender tags)))
         (not (p4g-reply-clean e tr :ss :sender wrong))
         (derivable-p k (p4g-after-1fa e tr :ss :sender wrong))))
  :rule-classes nil)

; A schedule of actual Package C component histories. This checks the
; lane premises and aggregate view, not cross-role synchronization.
(defun p4g-schedule-rows (kind rows)
   (if (atom rows) nil
     (cons (cons kind (car rows)) (p4g-schedule-rows kind (cdr rows)))))
(defthm p4g-mixed-example
  (let* ((xs (append (p4g-schedule-rows :effect *g3-policy*)
                     (p4g-schedule-rows :response *ra-run*)
                     (p4g-schedule-rows :service *sp-once*)
                     (p4g-schedule-rows :device *cp-login*)))
         (f (p4g-view *cp-s* '(:old) xs)))
    (and (p4g-admitted t *ra-cfg* xs)
         (equal (p4g-frame *cp-s* '(:old) xs) *g3-known*)
         (member-equal *sp-packet* f) (member-equal *ra-w2* f)
         (member-equal (cp-effective *cp-s* :old) f)
         (member-equal (sp-pub :later-error) f)
         (not (derivable-p (sp-key "sid1") f))))
  :rule-classes nil)
