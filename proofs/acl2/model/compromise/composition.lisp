; G6. Keep the actual V1 traffic, both 1FA directions and the 2FA
; boxes alongside the device and passive-snapshot observations.
(in-package "ACL2")
(include-book "separation")
(include-book "../../spike/trace")

(defun cp-joined (s prior tr xs)
  (append (cp-frame s prior tr) (sp-frame xs)))

(defthm cp-initial-no-v1-keys
  (implies (member-eq (car x) '(:key :private))
           (not (member-equal x (cp-initial s prior))))
  :hints (("Goal" :in-theory (enable cp-effective cp-effective-at))))

(defthm cp-no-v1-keys
  (implies (member-eq (car x) '(:key :private))
           (not (member-equal x (cp-frame s prior tr))))
  :hints (("Goal" :induct (cp-frame s prior tr)
           :in-theory (enable cp-channel-at cp-effective-at))))

(defthm cp-initial-no-v1-cek
  (not (member-equal (sp-cek sid) (cp-initial s prior)))
  :hints (("Goal" :in-theory (enable cp-effective cp-effective-at cp-raw))))
(defthm cp-no-v1-cek
  (not (member-equal (sp-cek sid) (cp-frame s prior tr)))
  :hints (("Goal" :induct (cp-frame s prior tr)
           :in-theory (enable cp-channel-at cp-effective-at cp-raw))
          ("Subgoal *1/1" :use cp-initial-no-v1-cek)))
(defthm cp-no-device-in-v1
  (implies (member-eq (car x) '(:device-shared :kdf))
           (not (member-equal x (sp-views events xs))))
  :hints (("Goal" :induct (sp-views events xs)
           :in-theory (e/d (sp-view sp-views sp-data sp-key) (sp-lost)))))

(in-theory (disable sp-cek sp-view sp-views sp-lost sp-shapes sp-cak
                    cp-frame cp-effective-at cp-channel-at cp-raw ds-derives))

(defthm cp-combined-one
  (implies (and (sp-shapes xs) (member-equal e xs))
           (ds-all-ready (sp-view e xs) (cp-joined s prior tr xs)))
  :hints (("Goal" :use ((:instance sp-ready-one (tr xs)
                         (f (cp-joined s prior tr xs)))
                         (:instance sp-key-source (xs xs) (tr xs) (sid (caddr e)))
                         (:instance sp-shared-view (xs xs) (tr xs)))
           :in-theory (disable ds-all-ready sp-key-source)))
  :rule-classes nil)

(defthm cp-combined-all
  (implies (and (sp-shapes xs) (subsetp-equal events xs))
           (ds-all-ready (sp-views events xs) (cp-joined s prior tr xs)))
  :hints (("Goal" :induct (sp-views events xs)
           :in-theory (e/d (sp-views) (cp-joined)))
          ("Subgoal *1/2" :use ((:instance cp-combined-one (e (car events)))))))

(defthm cp-combined-ready
  (implies (sp-shapes xs)
           (ds-all-ready (cp-joined s prior tr xs) (cp-joined s prior tr xs)))
  :hints (("Goal" :use ((:instance cp-combined-all (events xs)))
           :in-theory (disable cp-combined-all))))

(defthm cp-joined-raw
  (not (ds-check (cp-raw v a p) (cp-joined s prior tr xs)))
  :hints (("Goal" :use (cp-raw-hidden
                         (:instance cp-no-device-in-v1
                          (x (cp-raw v a p)) (events xs)))
           :in-theory (e/d (cp-raw) (cp-raw-hidden cp-no-device-in-v1 cp-key)))))

(defthm cp-joined-kdf
  (iff (ds-check (list :kdf (cp-raw v a p) label) (cp-joined s prior tr xs))
       (ds-check (list :kdf (cp-raw v a p) label) (cp-frame s prior tr)))
  :hints (("Goal" :use (cp-joined-raw)
           :expand (ds-check (list :kdf (cp-raw v a p) label)
                             (cp-joined s prior tr xs))
           :in-theory (disable cp-joined-raw))))

(defthm cp-composition
  (implies (sp-trace-p xs)
           (let ((f (cp-joined s prior tr xs)))
             (and (iff (ds-derives (cp-effective s r) f)
                       (or (member-equal r prior)
                           (member-equal r (cp-calls s :depwd-op tr))))
                  (iff (ds-derives (cp-channel s p) f)
                       (member-equal p (cp-calls s :agreement-op tr))))))
  :hints (("Goal"
           :use (cp-gap8b-effective cp-gap8b-channel
                 (:instance cp-frame-decision (x (cp-effective s r)))
                 (:instance cp-frame-decision (x (cp-channel s p)))
                 (:instance ds-iff (x (cp-effective s r)) (frame (cp-joined s prior tr xs)))
                 (:instance ds-iff (x (cp-channel s p)) (frame (cp-joined s prior tr xs))))
           :in-theory (e/d (cp-effective cp-channel cp-effective-at cp-channel-at)
                           (cp-joined sp-trace-p ds-check ds-all-ready cp-calls))))
  :rule-classes nil)
