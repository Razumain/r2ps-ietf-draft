; G6a, GOALS 779-803.  Each device role has its own alias inventory.
; D selects DE-PWD, A selects 1FA agreement.  They can be identical.
(in-package "ACL2")
(include-book "g6-contract")

; Dispatch one existing projected event, preserving all snapshot and
; traffic observations and every released output, before or after d.
(defun sc6-observe (d a e)
  (if (or (eq (car e) :agreement-op) (eq (car e) :traffic))
      (cp-view a e)
    (cp-view d e)))

(defun sc6-frame (d a prior tr)
  (if (atom tr) (cp-initial d prior)
    (append (sc6-observe d a (car tr)) (sc6-frame d a prior (cdr tr)))))

(defthm sc6-shared-reduction
  (equal (sc6-frame d d prior tr) (cp-frame d prior tr))
  :hints (("Goal" :induct (sc6-frame d d prior tr)
           :in-theory (enable cp-frame)))
  :rule-classes nil)

(defthm sc6-frame-ready
  (ds-all-ready (sc6-frame d a prior tr) f)
  :hints (("Goal" :induct (sc6-frame d a prior tr))))

; An arbitrary private key token or raw result is excluded, even if it
; occurs below a KDF. The frame property here concerns direct observations.
(defun sc6-secret (z)
  (member-eq (car z) '(:cak :unrelated :device-shared)))

(defthm sc6-initial-private
  (implies (sc6-secret z)
           (not (member-equal z (cp-initial d prior))))
  :hints (("Goal" :induct (cp-initial d prior)
           :in-theory (enable cp-effective cp-effective-at))))

(defthm sc6-observe-private
  (implies (sc6-secret z)
           (not (member-equal z (sc6-observe d a e))))
  :hints (("Goal" :in-theory (enable cp-view cp-channel-at cp-effective-at))))

(in-theory (disable sc6-observe sc6-secret))

(defthm sc6-frame-private
  (implies (sc6-secret z)
           (not (member-equal z (sc6-frame d a prior tr))))
  :hints (("Goal" :induct (sc6-frame d a prior tr))))

(defthm sc6-snapshot-inside
  (implies (member-equal (cp-leak d) tr)
           (let ((f (sc6-frame d a prior tr)))
             (and (member-equal (list :oprf-material (car d)) f)
                  (member-equal (list :records (car d) (caddr d)) f))))
  :hints (("Goal" :induct (sc6-frame d a prior tr)
           :in-theory (enable sc6-observe cp-view)))
  :rule-classes nil)

(defthm sc6-one-effective
  (iff (member-equal (cp-effective d r) (sc6-observe d a e))
       (and (eq (car e) :depwd-op) (cp-alias d (cadr e))
            (equal r (caddr e)) (eq (cadddr e) :released)))
  :hints (("Goal" :in-theory (enable sc6-observe cp-view cp-effective
                                      cp-effective-at cp-channel-at cp-raw cp-key cp-alias))))

(defthm sc6-one-channel
  (iff (member-equal (cp-channel a p) (sc6-observe d a e))
       (and (eq (car e) :agreement-op) (cp-alias a (cadr e))
            (equal p (caddr e)) (eq (cadddr e) :released)))
  :hints (("Goal" :in-theory (enable sc6-observe cp-view cp-channel
                                      cp-effective-at cp-channel-at cp-raw cp-key cp-alias))))

(defthm sc6-effective-source
  (iff (member-equal (cp-effective d r) (sc6-frame d a prior tr))
       (or (member-equal r prior) (member-equal r (cp-calls d :depwd-op tr))))
  :hints (("Goal" :induct (sc6-frame d a prior tr))))

(defthm sc6-channel-initial
  (not (member-equal (cp-channel a p) (cp-initial d prior)))
  :hints (("Goal" :induct (cp-initial d prior)
           :in-theory (enable cp-channel cp-channel-at cp-effective cp-effective-at))))

(defthm sc6-channel-source
  (iff (member-equal (cp-channel a p) (sc6-frame d a prior tr))
       (member-equal p (cp-calls a :agreement-op tr)))
  :hints (("Goal" :induct (sc6-frame d a prior tr))))

(in-theory (disable sc6-frame cp-calls))

(defthm sc6-raw-hidden
  (not (member-equal (cp-raw v alias point) (sc6-frame d a prior tr)))
  :hints (("Goal" :use ((:instance sc6-frame-private (z (cp-raw v alias point))))
           :in-theory (enable sc6-secret cp-raw))))

(defthm sc6-protected-effective
  (sc6-protected (cp-effective d r) (sc6-frame d a prior tr))
  :hints (("Goal" :use ((:instance sc6-raw-hidden
                          (v d) (alias (nth 3 d)) (point (list :h2c r))))
           :in-theory (e/d (cp-effective cp-effective-at cp-raw)
                           (sc6-raw-hidden)))))

(defthm sc6-protected-channel
  (sc6-protected (cp-channel a p) (sc6-frame d a prior tr))
  :hints (("Goal" :use ((:instance sc6-raw-hidden
                          (v a) (alias (nth 3 a)) (point p)))
           :in-theory (e/d (cp-channel cp-channel-at cp-raw)
                           (sc6-raw-hidden)))))

(defthm sc6-protected-secret
  (implies (sc6-secret z) (sc6-protected z f))
  :hints (("Goal" :in-theory (enable sc6-secret))))

(defthm sc6-implements
  (implies (sc6-secret z)
           (sc6-contract (sc6-frame d a prior tr)
                          (cp-effective d r) (cp-channel a p) z r p
                          prior (cp-calls d :depwd-op tr)
                          (cp-calls a :agreement-op tr)))
  :hints (("Goal" :in-theory (disable sc6-protected)))
  :rule-classes nil)
