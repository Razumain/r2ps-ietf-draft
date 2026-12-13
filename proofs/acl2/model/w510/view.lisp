; PI-8 at the fixed-shape G3 interface. Private data is present at the
; service boundary. Hold the authenticated public inputs, decision time,
; schedule and verified result fixed. No policy access to key bits.
(in-package "ACL2")
(include-book "sessions")

(defun j-call (q g a data nonce iat checks)
  (list (list :service q g a :private data) :2fa nonce iat checks))
(defun j-public-view (q x now db)
  (let ((tag (j-tag q x now *j-map* db)))
    (list :fixed (if (j-ok tag) :ok :error)
          (j-erasure (j-at q db) (j-at q (j-next q x now db))))))
(defun j-follow (xs db)
  (if (atom xs) nil
    (let ((q (caar xs)) (x (cadar xs)) (now (caddar xs)))
      (cons (j-public-view q x now db)
            (j-follow (cdr xs) (j-next q x now db))))))

(local (in-theory (disable j-erasure j-ok j-at j-session j-eligible j-s
                           j-ended j-reg j-dead j-row j-other j-fs j-key
                           g7-work g7-g g7-record g7-blocked g7-revoked g7-slotp
                           j-write j-target j-commit j-tag j-next j-finish
                           j-fnext j-cell j-choose j-gate j-replay j-lane)))
(local
 (defthm j-call-tag
   (implies (syntaxp (not (equal data ''nil)))
         (equal (j-tag q (j-call q g a data nonce iat checks) now *j-map* db)
          (j-tag q (j-call q g a nil nonce iat checks) now *j-map* db)))
   :hints (("Goal" :in-theory (enable j-tag j-call j-key j-choose j-gate j-replay
                                      g7-current g7-live-service)))))
(local
 (defthm j-call-range
   (let ((tag (j-tag q (j-call q g a nil nonce iat checks) now *j-map* db)))
     (or (not tag) (eq tag :private)))
   :hints (("Goal" :in-theory (enable j-tag j-call j-choose)))
   :rule-classes nil))
(local
 (defthm j-private-same
   (implies (syntaxp (not (equal data ''nil)))
         (equal (j-write :private q (j-call q g a data nonce iat checks) now reg)
          (j-write :private q (j-call q g a nil nonce iat checks) now reg)))
   :hints (("Goal" :in-theory (e/d (j-write j-target j-lane j-cell j-fnext j-finish
                                     j5-step j5-enabled)
                                    (w5f-step j5-live g7-opaque))))))
(local
 (defthm j-call-cache
   (and (equal (j-key q (j-call q g a data nonce iat checks)) (list (caar q) (cadar q) nonce))
        (implies (syntaxp (not (equal data ''nil)))
         (equal (j-replay q (j-call q g a data nonce iat checks) now db)
               (j-replay q (j-call q g a nil nonce iat checks) now db))))
   :hints (("Goal" :in-theory (enable j-key j-replay)))))
(defthm j-no-retention
  (implies (syntaxp (not (equal data ''nil)))
         (equal (j-next q (j-call q g a data nonce iat checks) now db)
         (j-next q (j-call q g a nil nonce iat checks) now db)))
  :hints (("Goal" :use j-call-range :in-theory (e/d (j-next j-commit) (j-call)))))
(defthm j-paired-view
  (let* ((x (j-call q g a left nonce iat checks)) (y (j-call q g a right nonce iat checks))
         (l (j-next q x now db)) (r (j-next q y now db)))
    (and (equal (j-public-view q x now db) (j-public-view q y now db))
         (equal l r)
         (equal (j-follow xs l) (j-follow xs r))
         (equal (j-exec xs l) (j-exec xs r))))
  :hints (("Goal" :in-theory (disable j-call j-follow j-exec)))
  :rule-classes nil)
