; G6 / gap 8b. Analyze all finite derivations, not just top-level
; equality or the syntactic absence of a particular type of traffic.
(in-package "ACL2")
(include-book "interface")

(defthm cp-view-ready
  (ds-all-ready (cp-view s e) f)
  :hints (("Goal" :in-theory (disable cp-raw))))

(defthm cp-initial-ready
  (ds-all-ready (cp-initial s prior) f)
  :hints (("Goal" :induct (cp-initial s prior))))

(defthm cp-frame-ready
  (ds-all-ready (cp-frame s prior tr) f)
  :hints (("Goal" :induct (cp-frame s prior tr)
           :in-theory (disable cp-view))))

(defthm cp-frame-decision
  (iff (ds-derives x (cp-frame s prior tr))
       (ds-check x (cp-frame s prior tr)))
  :hints (("Goal" :use ((:instance ds-iff (frame (cp-frame s prior tr))))
           :in-theory (disable ds-check ds-derives cp-frame)))
  :rule-classes nil)

(defthm cp-hidden-initial
  (not (member-equal (cp-raw v a p) (cp-initial s prior))))

(defthm cp-raw-hidden
  (not (member-equal (cp-raw v a p) (cp-frame s prior tr)))
  :hints (("Goal" :induct (cp-frame s prior tr)
           :in-theory (disable cp-key))))

(defthm cp-no-raw
  (not (ds-derives (cp-raw v a p) (cp-frame s prior tr)))
  :hints (("Goal" :use (cp-raw-hidden (:instance cp-frame-decision (x (cp-raw v a p))))
           :in-theory (e/d (cp-raw) (cp-frame ds-derives cp-key))
           :expand (ds-check (cp-raw v a p) (cp-frame s prior tr))))
  :rule-classes nil)

(defthm cp-prior-member
  (iff (member-equal (cp-effective s r) (cp-initial s prior))
       (member-equal r prior))
  :hints (("Goal" :induct (cp-initial s prior))))

(defthm cp-prior-not-cek
  (not (member-equal (cp-channel s p) (cp-initial s prior))))

(in-theory (disable cp-channel cp-effective cp-channel-at cp-effective-at
                    cp-key cp-raw cp-alias ds-derives))

(defthm cp-effective-source
  (iff (member-equal (cp-effective s r) (cp-frame s prior tr))
       (or (member-equal r prior)
           (member-equal r (cp-calls s :depwd-op tr))))
  :hints (("Goal" :induct (cp-frame s prior tr)
           :in-theory (enable cp-effective cp-effective-at cp-channel-at
                              cp-raw cp-key cp-alias))))

(defthm cp-channel-source
  (iff (member-equal (cp-channel s p) (cp-frame s prior tr))
       (member-equal p (cp-calls s :agreement-op tr)))
  :hints (("Goal" :induct (cp-frame s prior tr)
           :in-theory (enable cp-channel cp-effective-at cp-channel-at
                              cp-raw cp-key cp-alias))
          ("Subgoal *1/1" :in-theory (enable cp-prior-not-cek))))

(defthm cp-check-raw
  (not (ds-check (cp-raw v a p) (cp-frame s prior tr)))
  :hints (("Goal" :use (cp-no-raw
                         (:instance cp-frame-decision (x (cp-raw v a p))))
           :in-theory (disable cp-frame ds-check))))

(defthm cp-kdf-source
  (iff (ds-check (list :kdf (cp-raw v a p) label) (cp-frame s prior tr))
       (member-equal (list :kdf (cp-raw v a p) label) (cp-frame s prior tr)))
  :hints (("Goal" :expand (ds-check (list :kdf (cp-raw v a p) label)
                                     (cp-frame s prior tr))
           :in-theory (disable cp-frame))))

(defthm cp-gap8b-effective
  (iff (ds-derives (cp-effective s r) (cp-frame s prior tr))
       (or (member-equal r prior)
           (member-equal r (cp-calls s :depwd-op tr))))
  :hints (("Goal" :use (cp-effective-source
                         (:instance cp-frame-decision (x (cp-effective s r))))
           :in-theory (e/d (cp-effective cp-effective-at)
                           (cp-frame ds-check cp-effective-source))))
  :rule-classes nil)

(defthm cp-gap8b-channel
  (iff (ds-derives (cp-channel s p) (cp-frame s prior tr))
       (member-equal p (cp-calls s :agreement-op tr)))
  :hints (("Goal" :use (cp-channel-source
                         (:instance cp-frame-decision (x (cp-channel s p))))
           :in-theory (e/d (cp-channel cp-channel-at)
                           (cp-frame ds-check cp-channel-source))))
  :rule-classes nil)
