; G6a. Finite subsets, a passive snapshot, both profiles and controls.
(in-package "ACL2")
(include-book "g6-dedicated")

; Knowledge is a second, separate calculation on a frame. The list
; being tested is arbitrary. No completeness assumption on it is used.
(defun sc6-supported (d a prior tr refs)
  (if (atom refs) (null refs)
    (and (ds-check (cp-effective d (car refs)) (sc6-frame d a prior tr))
         (sc6-supported d a prior tr (cdr refs)))))

(defthm sc6-one-covered
  (implies (and (cp-snapshot-at d i tr)
                (ds-check (cp-effective d r) (sc6-frame d a prior tr)))
           (member-equal r (cp-entitled d prior tr)))
  :hints (("Goal" :use ((:instance sc6-by-interface (p nil) (z '(:cak :key)))
                         (:instance ds-iff (x (cp-effective d r))
                                    (frame (sc6-frame d a prior tr))))
           :in-theory (enable sc6-secret)))
  :rule-classes nil)

(defthm sc6-known-subset
  (implies (and (cp-snapshot-at d i tr) (sc6-supported d a prior tr refs))
           (subsetp-equal refs (cp-entitled d prior tr)))
  :hints (("Goal" :induct (sc6-supported d a prior tr refs)
           :in-theory (disable cp-entitled))
          ("Subgoal *1/2" :use (:instance sc6-one-covered (r (car refs)))))
  :rule-classes nil)

(defthm sc6-distinct-bound
  (implies (and (cp-snapshot-at d i tr) (sc6-supported d a prior tr refs))
           (<= (len (cp-distinct refs))
               (+ (len (cp-distinct prior)) (len (cp-calls d :depwd-op tr)))))
  :hints (("Goal" :use (sc6-known-subset
                         (:instance cp-subset-bound (known refs)
                                    (ops (cp-calls d :depwd-op tr))))
           :in-theory (disable sc6-supported)))
  :rule-classes nil)

(defthm sc6-snapshot-alone
  (implies (and (cp-snapshot-at d i tr)
                (not (cp-calls d :depwd-op tr)))
           (not (ds-derives (cp-effective d r) (sc6-frame d a nil tr))))
  :hints (("Goal" :use ((:instance sc6-by-interface (p nil) (prior nil)
                                                    (z '(:cak :key))))
           :in-theory (enable sc6-secret)))
  :rule-classes nil)

(defconst *sc6-de* '(:ctx :c1 :gen :de (:de-alias) :profile))
(defconst *sc6-ag* '(:ctx :c1 :gen :ag (:ag-alias) :profile))
(defconst *sc6-auth* '(1 4 5 6 8))

(defun sc6-history (alias)
  (reverse
   (list (list :install *sc6-de*)
         '(:depwd-op :de-alias :before :released)
         '(:revoke :de-alias)
         (cp-leak *sc6-de*)
         (list :agreement-op alias '(:h2c :other-input) :released)
         '(:depwd-op :de :before :released)
         '(:depwd-op :de :after :released)
         '(:depwd-op :de :denied-input :denied)
         '(:depwd-op :outsider :other-input :released)
         '(:sign-access :c1))))

; Nonempty antecedents include a prior retained result, a pre-snapshot
; release and a later repeat under another alias. An unrelated key and
; a channel result at the same point yield no new DE-PWD entitlement.
(defun sc6-example (a alias)
  (let* ((d *sc6-de*) (tr (sc6-history alias)) (prior '(:prior :prior))
         (f (sc6-frame d a prior tr)))
    (and (sc6-domain d a 3 tr *sc6-auth* (sc6-inventory d) (sc6-inventory a)
                     '(:outsider))
         (sc6-supported d a prior tr '(:before :after :prior :before))
         (equal (cp-calls d :depwd-op tr) '(:after :before :before))
         (equal (len (cp-entitled d prior tr)) 3)
         (ds-check (cp-channel a '(:h2c :other-input)) f)
         (not (ds-check (cp-effective d :other-input) f))
         (not (ds-check (cp-effective d :denied-input) f))
         (not (ds-check (cp-key d :de) f))
         (not (ds-check (cp-raw a alias '(:h2c :other-input)) f)))))

(defthm sc6-b-example
  (and (sc6-apart (sc6-inventory *sc6-de*) (sc6-inventory *sc6-ag*))
       (sc6-example *sc6-ag* :ag-alias))
  :rule-classes nil)

(defthm sc6-a-example
  (sc6-example *sc6-de* :de)
  :rule-classes nil)

(defthm sc6-negative-examples
  (let ((tr (sc6-history :ag-alias)))
    (and (not (sc6-apart '(:k1 :same) '(:k2 :same)))
         (not (sc6-authorized tr '(1 4 5 6)))
         (not (sc6-domain *sc6-de* *sc6-ag* 3 tr *sc6-auth*
                          '(:de) '(:ag :ag-alias) '(:outsider)))
         (not (sc6-domain *sc6-de* *sc6-ag* 3 tr *sc6-auth*
                          '(:de :de-alias) '(:ag :ag-alias) '(:de-alias)))))
  :rule-classes nil)

; Same KDF label, same point and same scope. In the first control the
; two canonical keys and inventories are disjoint. The agreement output
; stays visible, but does not confer any further effective reference.
(defthm sc6b-distinct-example
  (let* ((d *sc6-de*) (a *sc6-ag*) (tr (sc6-history :ag-alias))
         (f (sc6b-frame d a nil tr)) (p '(:h2c :other-input)))
    (and (sc6-domain d a 3 tr *sc6-auth* (sc6-inventory d) (sc6-inventory a) '(:outsider))
         (sc6b-separated d a)
         (ds-check (sc6b-channel a p) f)
         (sc6-permitted a :agreement-op p tr *sc6-auth* '(:outsider))
         (sc6-permitted d :depwd-op :after tr *sc6-auth* '(:outsider))
         (not (sc6-permitted a :agreement-op p tr '(1 5 6 8) '(:outsider)))
         (not (ds-check (cp-effective d :other-input) f))))
  :rule-classes nil)

; Negative control for the common-label model only. Canonical IDs still
; differ. An ambiguous alias alone suffices to falsify the subset property
; while every sc6-domain premise holds. No deployment behavior is inferred.
(defconst *sc6b-overlap* '(:ctx :c1 :gen :ag (:ag-alias :de-alias) :profile))
(defthm sc6b-overlap-refutes-subset
  (let* ((d *sc6-de*) (a *sc6b-overlap*) (tr (sc6-history :de-alias))
         (f (sc6b-frame d a nil tr)) (x (cp-effective d :other-input)))
    (and (sc6-domain d a 3 tr *sc6-auth* (sc6-inventory d) (sc6-inventory a) '(:outsider))
         (sc6-secret '(:cak :de))
         (not (equal (nth 3 d) (nth 3 a)))
         (not (sc6-apart (sc6-inventory d) (sc6-inventory a)))
         (ds-derives x f)
         (not (member-equal :other-input (cp-entitled d nil tr)))))
  :hints (("Goal" :use ((:instance ds-iff
                          (x (cp-effective *sc6-de* :other-input))
                          (frame (sc6b-frame *sc6-de* *sc6b-overlap*
                                            nil (sc6-history :de-alias)))))))
  :rule-classes nil)
