; G7, GOALS L816 and L818: frame of a policy effect at a serialized slot.
(in-package "ACL2")
(include-book "../g7gen/observe")
(include-book "../ctx-receiver")

; :open admits a session and may replace the ordinary session in this
; model. The same credential frame applies whether admission succeeds.
(defthm ga-pure-policy-preserves-credential
  (implies (member-eq (car life) '(:unlock :open))
           (let ((after (gg-step q life now s)))
             (and (equal (g7-g after) (g7-g s))
                  (equal (g7-record after) (g7-record s))
                  (not (gg-changed s after)))))
  :hints (("Goal" :use ((:instance gg-authorized-shape (e life))
                       (:instance gg-no-install (e life)))
           :in-theory (enable gg-changed)))
  :rule-classes nil)

; A coincident write is checked separately, at its own position in the
; per-slot order. Opening or unlocking cannot supply the write evidence.
(defthm ga-policy-and-independent-write
  (implies (member-eq (car life) '(:unlock :open))
           (let* ((middle (gg-step q life now s))
                  (after (gg-step q write at middle)))
             (and (iff (gg-changed s after)
                       (gg-authorized q write at middle))
                  (implies (not (gg-authorized q write at middle))
                           (and (equal (g7-g after) (g7-g s))
                                (equal (g7-record after) (g7-record s)))))))
  :hints (("Goal" :use (ga-pure-policy-preserves-credential
                       (:instance gg-changed-iff
                         (e write) (now at) (s (gg-step q life now s)))
                       (:instance gg-install-iff-notice
                         (e write) (now at) (s (gg-step q life now s)))
                       (:instance gg-no-install
                         (e write) (now at) (s (gg-step q life now s))))
           :in-theory (enable gg-changed)))
  :rule-classes nil)

(defthm ga-independent-write-and-policy
  (implies (member-eq (car life) '(:unlock :open))
           (let* ((middle (gg-step q write now s))
                  (after (gg-step q life at middle)))
             (and (iff (gg-changed s after)
                       (gg-authorized q write now s))
                  (equal (g7-g after) (g7-g middle))
                  (equal (g7-record after) (g7-record middle)))))
  :hints (("Goal" :use ((:instance ga-pure-policy-preserves-credential
                         (now at) (s (gg-step q write now s)))
                       (:instance gg-changed-iff (e write))
                       (:instance gg-install-iff-notice (e write)))
           :in-theory (enable gg-changed)))
  :rule-classes nil)

; The context model represents a displaced session by a tombstone.
; PI-O3 supplies the authorization for that scoped session effect.
(defthm ga-displacement-preserves-credential-cell
  (let* ((ending (list (cons (cx-cell :session sid) nil)))
         (after (cx-commit context ending db))
         (credential (cx-cell :credential client)))
    (equal (cx-read viewed-context credential after)
           (cx-read viewed-context credential db)))
  :hints (("Goal" :in-theory (enable cx-read)))
  :rule-classes nil)
