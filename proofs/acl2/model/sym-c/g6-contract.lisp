; G6a, GOALS 779-789.  The observer frame, call records and prior
; references are independent inputs.  No conclusion about derivability
; appears in the device contract or the ledger.
(in-package "ACL2")
(include-book "../compromise/bound")

; The first operand of a protected constructor is an unexposed atom.
; This also admits a protected value which is itself an opaque atom.
(defun sc6-protected (x f)
  (and (not (eq (car x) :public))
       (or (not (ds-op x))
           (and (not (eq (car (cadr x)) :public))
                (not (ds-op (cadr x)))
                (not (member-equal (cadr x) f))))))

; Pointwise interface for any effective value E (reference R), agreement
; result C (input P) and non-exportable term Z. A complete analysis frame
; may include unrelated observations. Its direct outputs are justified
; by the independently recorded ledger for each role.
(defun sc6-contract (f e c z r p prior dep agr)
  (and (ds-all-ready f f)
       (sc6-protected e f)
       (sc6-protected c f)
       (sc6-protected z f)
       (not (member-equal z f))
       (implies (member-equal e f)
                (or (member-equal r prior) (member-equal r dep)))
       (implies (member-equal c f) (member-equal p agr))))

(in-theory (disable ds-check ds-derives ds-all-ready cp-covered))

(defthm sc6-derivation-source
  (implies (and (ds-all-ready f f)
                (sc6-protected x f)
                (ds-derives x f))
           (member-equal x f))
  :hints (("Goal" :use ((:instance ds-iff (frame f)))
           :in-theory (disable ds-op)
           :expand ((ds-check x f) (ds-check (cadr x) f))))
  :rule-classes nil)

; The ledger can be the flattened reference outputs of any method.
; Its length is the total number of reference slots, not the number
; of attempts. Our concrete profile below has at most one per call.
(defthm sc6-generic
  (implies (sc6-contract f e c z r p prior dep agr)
           (and (implies (ds-derives e f)
                         (member-equal r (cp-covered prior dep)))
                (implies (ds-derives c f) (member-equal p agr))
                (not (ds-derives z f))))
  :hints (("Goal" :in-theory (disable sc6-protected)
           :use ((:instance sc6-derivation-source (x e))
                 (:instance sc6-derivation-source (x c))
                 (:instance sc6-derivation-source (x z)))))
  :rule-classes nil)

; The history is newest first. Return a suffix, giving the particular
; operation, its input, alias, result class and time in the original log.
(defun sc6-occ (s method r tr)
  (if (atom tr) nil
    (let ((e (car tr)))
      (if (and (eq (car e) method) (cp-alias s (cadr e))
               (equal (caddr e) r) (eq (cadddr e) :released))
          tr
        (sc6-occ s method r (cdr tr))))))

(defthm sc6-call-occurrence
  (implies (member-equal r (cp-calls s method tr))
           (let* ((occ (sc6-occ s method r tr)) (e (car occ)))
             (and (consp occ) (member-equal e tr)
                  (< (len (cdr occ)) (len tr))
                  (equal (car e) method) (cp-alias s (cadr e))
                  (equal (caddr e) r) (equal (cadddr e) :released))))
  :hints (("Goal" :induct (sc6-occ s method r tr)))
  :rule-classes nil)

; Show that the selected releases actually produce the specified
; terms, including alias resolution. The result is a typed output,
; never the internal device-shared operand.
(defthm sc6-match-effective
  (implies (member-equal r (cp-calls d :depwd-op tr))
           (let ((e (car (sc6-occ d :depwd-op r tr))))
             (and (member-equal e tr)
                  (equal (car e) :depwd-op)
                  (equal (caddr e) r)
                  (equal (cp-view d e) (list (cp-effective d r))))))
  :hints (("Goal" :use ((:instance sc6-call-occurrence
                                   (method :depwd-op) (s d)))
           :in-theory (e/d (cp-view cp-effective cp-effective-at cp-raw cp-key cp-alias)
                           (sc6-occ cp-calls))))
  :rule-classes nil)

(defthm sc6-match-channel
  (implies (member-equal p (cp-calls a :agreement-op tr))
           (let ((e (car (sc6-occ a :agreement-op p tr))))
             (and (member-equal e tr)
                  (equal (car e) :agreement-op)
                  (equal (caddr e) p)
                  (equal (cp-view a e) (list (cp-channel a p))))))
  :hints (("Goal" :use ((:instance sc6-call-occurrence
                                   (method :agreement-op) (s a) (r p)))
           :in-theory (e/d (cp-view cp-channel cp-channel-at cp-raw cp-key cp-alias)
                           (sc6-occ cp-calls))))
  :rule-classes nil)
