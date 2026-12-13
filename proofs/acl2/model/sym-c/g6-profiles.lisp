; G6a, GOALS 779-805. Reference B and conditional shared A.
(in-package "ACL2")
(include-book "g6-frame")

; The device inventory records each canonical identity plus all aliases.
; Complete inventories, honest provisioning, independent secret keys,
; effective one-way derivation and a complete authorized operation
; log are requirements on the adapter. The predicates below check
; their structural projections, without inspecting observer knowledge.
(defun sc6-inventory (s)
  (cons (nth 3 s) (nth 4 s)))

(defun sc6-apart (xs ys)
  (if (atom xs) t
    (and (not (member-equal (car xs) ys)) (sc6-apart (cdr xs) ys))))

; Release or protected internal use requires a recorded authorization
; at that position. A refusal supplies no result. Time is len of the
; older suffix, so subsequent changes leave these judgments intact.
(defun sc6-authorized (tr auth)
  (if (atom tr) t
    (let ((e (car tr)))
      (and (implies (member-eq (car e) '(:depwd-op :agreement-op))
                    (or (eq (cadddr e) :denied)
                        (and (member-eq (cadddr e) '(:released :internal))
                             (member-equal (len (cdr tr)) auth))))
           (sc6-authorized (cdr tr) auth)))))

; Target registration and honest setup are fixed before the snapshot.
; An event outside the passive projection is excluded by cp-admitted.
; The external API supplies the complete inventory, retained aliases
; and independent authorization log for the projection through u.
(defun sc6-domain (d a i tr auth de-keys ag-keys outsiders)
  (and (cp-admitted tr) (cp-snapshot-at d i tr)
       (member-equal (list :install d) (nthcdr (- (len tr) i) tr))
       (equal (cp-scope d) (cp-scope a))
       (equal (caddr d) (caddr a))
       (equal de-keys (sc6-inventory d))
       (equal ag-keys (sc6-inventory a))
       (sc6-apart de-keys outsiders)
       (sc6-apart ag-keys outsiders)
       (sc6-authorized tr auth)))

; Standard ledger cp-calls contributes one reference per actual released
; DE-PWD call on a scoped alias, zero for all other operations.
(defthm sc6-call-cap
  (<= (len (cp-calls d :depwd-op (cons e tr)))
      (+ 1 (len (cp-calls d :depwd-op tr))))
  :hints (("Goal" :expand (cp-calls d :depwd-op (cons e tr))))
  :rule-classes nil)

; cp-view produces at most one effective input reference for each
; observed value. A shared key and even a repeated DH input do not
; identify the DE-PWD and 1FA labels.
(defthm sc6-single-ref
  (implies (and (member-equal (cp-effective d r) (sc6-observe d a e))
                (member-equal (cp-effective d r2) (sc6-observe d a e)))
           (equal r r2))
  :rule-classes nil)

; Pointwise subset plus actual result provenance. Prior authorizations
; need not still be active. A channel never uses the prior exception.
(defmacro sc6-g6a (d a prior tr r p z)
  `(let* ((f (sc6-frame ,d ,a ,prior ,tr))
          (effective (cp-effective ,d ,r))
          (channel (cp-channel ,a ,p))
          (de-event (car (sc6-occ ,d :depwd-op ,r ,tr)))
          (ag-event (car (sc6-occ ,a :agreement-op ,p ,tr))))
     (and (member-equal (list :oprf-material (car ,d)) f)
          (member-equal (list :records (car ,d) (caddr ,d)) f)
          (implies (ds-derives effective f)
                   (and (member-equal ,r (cp-entitled ,d ,prior ,tr))
                        (or (member-equal ,r ,prior)
                            (and (member-equal de-event ,tr)
                                 (equal (car de-event) :depwd-op)
                                 (equal (caddr de-event) ,r)
                                 (equal (cp-view ,d de-event) (list effective))))))
          (implies (ds-derives channel f)
                   (and (member-equal ag-event ,tr)
                        (equal (car ag-event) :agreement-op)
                        (equal (caddr ag-event) ,p)
                        (equal (cp-view ,a ag-event) (list channel))))
          (not (ds-derives ,z f)))))

(in-theory (disable sc6-contract sc6-occ cp-snapshot-at cp-leak
                    sc6-domain cp-admitted sc6-authorized sc6-apart
                    sc6-inventory sc6-effective-source sc6-channel-source))

(defthm sc6-by-interface
  (implies (and (cp-snapshot-at d i tr) (sc6-secret z))
           (sc6-g6a d a prior tr r p z))
  :hints (("Goal" :use (sc6-implements sc6-match-effective sc6-match-channel
                         sc6-snapshot-inside
                         (:instance cp-snapshot-in-history (s d) (d i))
                         (:instance sc6-generic
                                    (f (sc6-frame d a prior tr))
                                    (e (cp-effective d r))
                                    (c (cp-channel a p))
                                    (dep (cp-calls d :depwd-op tr))
                                    (agr (cp-calls a :agreement-op tr))))))
  :rule-classes nil)

; B is the reference instance. No alias can belong to both roles.
(defthm sc6-dedicated-b
  (implies (and (sc6-domain d a i tr auth de-keys ag-keys outsiders)
                (sc6-apart de-keys ag-keys)
                (sc6-secret z))
           (sc6-g6a d a prior tr r p z))
  :hints (("Goal" :in-theory (enable sc6-domain)
           :use sc6-by-interface))
  :rule-classes nil)

; A requires a single complete canonical key inventory and all scoped
; interface obligations. Separation comes from the two protected KDF
; labels in cp-effective-at and cp-channel-at, not key inequality.
(defthm sc6-shared-a
  (implies (and (sc6-domain d d i tr auth keys keys outsiders)
                (sc6-secret z))
           (sc6-g6a d d prior tr r p z))
  :hints (("Goal" :in-theory (enable sc6-domain)
           :use ((:instance sc6-by-interface (a d)))))
  :rule-classes nil)
