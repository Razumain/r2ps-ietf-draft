; G6a B (GOALS 783-791). Common-label proof control, not a wire profile.
; Deliberately erase the distinction between the two KDF labels.
; A released agreement result may use the very same point as DE-PWD.
; A colliding agreement alias resolves to the DE-PWD key. This convention
; forces the proof to use the whole inventory, not just canonical IDs.
(in-package "ACL2")
(include-book "g6-profiles")

(defun sc6b-output (d a alias p)
  (let ((owner (if (and (cp-alias a alias) (cp-alias d alias)) d a)))
    (list :kdf (cp-raw owner alias p) (sp-pub (list :de-pwd (cp-scope a))))))

(defun sc6b-channel (a p)
  (list :kdf (cp-raw a (nth 3 a) p) (sp-pub (list :de-pwd (cp-scope a)))))

(defun sc6b-observe (d a e)
  (let ((alias (cadr e)) (p (caddr e)) (kind (cadddr e)))
    (case (car e)
      (:agreement-op (and (eq kind :released) (list (sc6b-output d a alias p))))
      (:traffic (list (list :aead (sc6b-output d a alias p) (sp-pub kind)
                            :iv-label (list :1fa p))))
      (otherwise (cp-view d e)))))

(defun sc6b-frame (d a prior tr)
  (if (atom tr) (cp-initial d prior)
    (append (sc6b-observe d a (car tr)) (sc6b-frame d a prior (cdr tr)))))

(defun sc6b-separated (d a)
  (sc6-apart (sc6-inventory d) (sc6-inventory a)))

(defthm sc6b-exclusive
  (implies (and (sc6b-separated d a) (cp-alias d k))
           (not (cp-alias a k)))
  :hints (("Goal" :use ((:instance sc6-apart-excludes
                          (x k) (xs (sc6-inventory d)) (ys (sc6-inventory a))))
           :in-theory (enable cp-alias sc6-inventory)))
  :rule-classes nil)

(defthm sc6b-distinct
  (implies (sc6b-separated d a)
           (not (equal (nth 3 d) (nth 3 a))))
  :hints (("Goal" :use ((:instance sc6b-exclusive (k (nth 3 d))))
           :in-theory (enable cp-alias)))
  :rule-classes nil)

(in-theory (disable sc6b-separated))

(defthm sc6b-one-effective
  (implies (sc6b-separated d a)
           (iff (member-equal (cp-effective d r) (sc6b-observe d a e))
                (and (eq (car e) :depwd-op) (cp-alias d (cadr e))
                     (equal r (caddr e)) (eq (cadddr e) :released))))
  :hints (("Goal" :use (sc6b-distinct (:instance sc6b-exclusive (k (cadr e))))
           :in-theory (enable cp-view cp-effective cp-effective-at cp-raw cp-key cp-alias))))

(defthm sc6b-one-channel
  (implies (sc6b-separated d a)
           (iff (member-equal (sc6b-channel a p) (sc6b-observe d a e))
                (and (eq (car e) :agreement-op) (cp-alias a (cadr e))
                     (equal p (caddr e)) (eq (cadddr e) :released))))
  :hints (("Goal" :use (sc6b-distinct (:instance sc6b-exclusive (k (cadr e))))
           :in-theory (enable cp-view cp-effective-at cp-raw cp-key cp-alias))))

(defthm sc6b-no-prior-channel
  (implies (sc6b-separated d a)
           (not (member-equal (sc6b-channel a p) (cp-initial d prior))))
  :hints (("Goal" :induct (cp-initial d prior))
          (and stable-under-simplificationp
               '(:use sc6b-distinct
                 :in-theory (enable cp-effective cp-effective-at cp-raw cp-key cp-alias)))))

(defthm sc6b-ready
  (ds-all-ready (sc6b-frame d a prior tr) f)
  :hints (("Goal" :induct (sc6b-frame d a prior tr)
           :in-theory (enable ds-all-ready cp-raw ds-check))))

(defthm sc6b-observe-private
  (implies (sc6-secret z)
           (not (member-equal z (sc6b-observe d a e))))
  :hints (("Goal" :in-theory (enable sc6-secret cp-view cp-effective-at))))

(in-theory (disable sc6b-observe sc6b-output sc6b-channel))

(defthm sc6b-private
  (implies (sc6-secret z) (not (member-equal z (sc6b-frame d a prior tr))))
  :hints (("Goal" :induct (sc6b-frame d a prior tr))))

(defthm sc6b-snapshot
  (implies (member-equal (cp-leak d) tr)
           (let ((f (sc6b-frame d a prior tr)))
             (and (member-equal (list :oprf-material (car d)) f)
                  (member-equal (list :records (car d) (caddr d)) f))))
  :hints (("Goal" :induct (sc6b-frame d a prior tr)
           :in-theory (enable sc6b-observe cp-view cp-leak)))
  :rule-classes nil)

(defthm sc6b-effective-source
  (implies (sc6b-separated d a)
           (iff (member-equal (cp-effective d r) (sc6b-frame d a prior tr))
                (or (member-equal r prior) (member-equal r (cp-calls d :depwd-op tr)))))
  :hints (("Goal" :induct (sc6b-frame d a prior tr) :in-theory (enable cp-calls))))

(defthm sc6b-channel-source
  (implies (sc6b-separated d a)
           (iff (member-equal (sc6b-channel a p) (sc6b-frame d a prior tr))
                (member-equal p (cp-calls a :agreement-op tr))))
  :hints (("Goal" :induct (sc6b-frame d a prior tr) :in-theory (enable cp-calls))))

(in-theory (disable sc6b-frame))

(defthm sc6b-no-raw
  (not (member-equal (cp-raw v alias p) (sc6b-frame d a prior tr)))
  :hints (("Goal" :use ((:instance sc6b-private (z (cp-raw v alias p))))
           :in-theory (enable cp-raw sc6-secret))))

(defthm sc6b-protected-de
  (sc6-protected (cp-effective d r) (sc6b-frame d a prior tr))
  :hints (("Goal" :in-theory (enable cp-effective cp-effective-at cp-raw sc6-protected)
           :use ((:instance sc6b-no-raw (v d) (alias (nth 3 d)) (p (list :h2c r)))))))

(defthm sc6b-protected-ag
  (sc6-protected (sc6b-channel a p) (sc6b-frame d a prior tr))
  :hints (("Goal" :in-theory (enable sc6b-channel cp-raw sc6-protected)
           :use ((:instance sc6b-no-raw (v a) (alias (nth 3 a)))))))

(defthm sc6b-implements
  (implies (and (sc6b-separated d a) (sc6-secret z))
           (sc6-contract (sc6b-frame d a prior tr) (cp-effective d r)
                         (sc6b-channel a p) z r p prior
                         (cp-calls d :depwd-op tr) (cp-calls a :agreement-op tr)))
  :hints (("Goal" :in-theory (enable sc6-contract)))
  :rule-classes nil)

; The selected operation, rather than a declaration of its role,
; produced the concrete result under the common-label interpretation.
(defthm sc6b-match-ag
  (implies (and (sc6b-separated d a) (member-equal p (cp-calls a :agreement-op tr)))
           (equal (sc6b-observe d a (car (sc6-occ a :agreement-op p tr)))
                  (list (sc6b-channel a p))))
  :hints (("Goal" :use ((:instance sc6-call-occurrence
                         (method :agreement-op) (s a) (r p))
                        (:instance sc6b-exclusive
                         (k (cadr (car (sc6-occ a :agreement-op p tr))))))
           :in-theory (enable sc6b-observe sc6b-channel sc6b-output cp-raw cp-key cp-alias)))
  :rule-classes nil)

(defthm sc6b-match-de
  (implies (member-equal r (cp-calls d :depwd-op tr))
           (equal (sc6b-observe d a (car (sc6-occ d :depwd-op r tr)))
                  (list (cp-effective d r))))
  :hints (("Goal" :use sc6-match-effective :in-theory (enable sc6b-observe)))
  :rule-classes nil)

; Both role results have an authorized, non-outsider source at the selected
; position (with the specified exception for prior DE-PWD results).
(defthm sc6-dedicated-b
  (implies (and (sc6-domain d a i tr auth de-keys ag-keys outsiders)
                (sc6-apart de-keys ag-keys) (sc6-secret z))
           (let* ((f (sc6b-frame d a prior tr))
                  (effective (cp-effective d r)) (channel (sc6b-channel a p)))
             (and (member-equal (list :oprf-material (car d)) f)
                  (member-equal (list :records (car d) (caddr d)) f)
                  (implies (ds-derives effective f)
                           (and (member-equal r (cp-entitled d prior tr))
                                (or (member-equal r prior)
                                    (equal (sc6b-observe d a (car (sc6-occ d :depwd-op r tr)))
                                           (list effective)))))
                  (implies (ds-derives channel f)
                           (equal (sc6b-observe d a (car (sc6-occ a :agreement-op p tr)))
                                  (list channel)))
                  (sc6-authorized-results d a prior tr r p f channel auth outsiders)
                  (not (ds-derives z f)))))
  :hints (("Goal"
           :in-theory (enable sc6-domain sc6b-separated)
           :use (sc6b-implements sc6b-match-ag sc6b-match-de sc6b-snapshot
                 (:instance cp-snapshot-in-history (s d) (d i))
                 (:instance sc6-permitted-results (f (sc6b-frame d a prior tr))
                            (channel (sc6b-channel a p)))
                 (:instance sc6-generic (f (sc6b-frame d a prior tr))
                            (e (cp-effective d r)) (c (sc6b-channel a p))
                            (dep (cp-calls d :depwd-op tr))
                            (agr (cp-calls a :agreement-op tr))))))
  :rule-classes nil)
