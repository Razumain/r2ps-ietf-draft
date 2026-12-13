;; G8. Calls are actual local cell selections. Include misses. The result
;; carries the namespace of the lookup, including on an absent cell.
(in-package "ACL2")
(include-book "../ctx-isolation")

(defun sb-lookups (c reg cells db)
  (if (atom cells) nil
    (cons (list (car cells) c reg (cx-read c (car cells) db))
          (sb-lookups c reg (cdr cells) db))))

(defthm sb-every-call
  (iff (member-equal (list cell d r v) (sb-lookups c reg cells db))
       (and (member-equal cell cells) (equal d c) (equal r reg)
            (equal v (cx-read c cell db))))
  :hints (("Goal" :induct (sb-lookups c reg cells db))))

(defthm sb-call-interleaving
  (equal (sb-lookups c reg cells (cx-apply batch db))
         (sb-lookups c reg cells (cx-apply (cx-keep c batch) db)))
  :hints (("Goal" :induct (sb-lookups c reg cells db) :in-theory (enable cx-read)))
  :rule-classes nil)

;; On the success path every one of these reads was required. No claim
;; about which branch an external short-circuiting implementation visited.
(defund sb-receipt-cells (x m kind sid nonce)
  (list* (cx-cell :registration x) (cx-cell :policy x)
         (cx-cell (if (eq kind :request) :replay :pending) nonce)
         (if (eq m :2fa) (list (list :session sid)) nil)))

(defthm sb-session-resolution
  (let ((log (sb-lookups c x (sb-receipt-cells x m kind sid nonce) db)))
    (implies (and (cx-receive c x m kind sid f run epk nonce data packet db)
                  (eq m :2fa) (not (equal c d)))
             (and (member-equal (list (list :session sid) c x (cx-record c x sid f run)) log)
                  (not (member-equal (list (list :session sid) c x (cx-record d y id g other)) log))
                  (not (member-equal (list (list :session sid) d y v) log)))))
  :hints (("Goal" :use (cx-accept-lookups cx-g8a-receipt)
           :in-theory (e/d (sb-receipt-cells) (sb-lookups cx-record))))
  :rule-classes nil)

;; Admission scope and authority are independent policy inputs, not a
;; reported affected set. Session identities are (context . local-id).
(defun sb-selected (c ok scope authority)
  (if (atom scope) nil
    (if (and ok (consp (car scope)) (equal (caar scope) c) (member-equal (car scope) authority))
        (cons (car scope) (sb-selected c ok (cdr scope) authority))
      (sb-selected c ok (cdr scope) authority))))

(defthm sb-permitted
  (iff (member-equal s (sb-selected c ok scope authority))
       (and ok (consp s) (equal (car s) c) (member-equal s scope) (member-equal s authority))))

(defun sb-close (sessions)
  (if (atom sessions) nil
    (cons (cons (cx-cell :session (cdar sessions)) :closed)
          (sb-close (cdr sessions)))))

(defthm sb-written-iff
  (equal (assoc-equal (list :session sid)
                      (sb-close (sb-selected c ok scope authority)))
         (if (member-equal (cons c sid) (sb-selected c ok scope authority))
             (cons (list :session sid) :closed) nil))
  :hints (("Goal" :induct (sb-selected c ok scope authority)
           :in-theory (disable sb-permitted))))

(defthm sb-refusal
  (equal (sb-selected c nil scope authority) nil))

(defthm sb-close-alist
  (alistp (sb-close sessions)))

(defthm sb-read-commit
  (implies (alistp writes)
           (equal (cx-read c cell (cx-commit c writes db))
                  (if (assoc-equal cell writes) (cdr (assoc-equal cell writes))
                    (cx-read c cell db))))
  :hints (("Goal" :in-theory (enable cx-read)
           :induct (assoc-equal cell writes))))

;; Check freshness against policy before installing the new session.
(defund sb-admit (c ok scope authority fresh value db)
  (let ((victims (sb-selected c ok scope authority)))
    (if (or (not ok) (member-equal (cons c fresh) victims)) db
      (cx-commit c (cons (cons (cx-cell :session fresh) value)
                         (sb-close victims)) db))))

(defthm sb-admit-effect
  (let* ((new (sb-admit c ok scope authority fresh value db))
         (victims (sb-selected c ok scope authority))
         (cell (list :session sid)))
    (and (implies (not (equal c d)) (equal (cx-project d new) (cx-project d db)))
         (implies (or (not ok) (member-equal (cons c fresh) victims)) (equal new db))
         (implies (and ok (not (member-equal (cons c fresh) victims)))
           (equal (cx-read c cell new)
                  (cond ((equal sid fresh) value)
                        ((and (member-equal (cons c sid) scope)
                              (member-equal (cons c sid) authority)) :closed)
                        (t (cx-read c cell db)))))))
  :hints (("Goal" :in-theory (e/d (sb-admit) (cx-commit sb-close sb-selected))
           :expand ((:free (a b) (assoc-equal (list :session sid) (cons a b))))))
  :rule-classes nil)

(defund sb-revoke (c reg target allowed db)
  (if (and allowed (equal target (cons c reg)))
      (cx-commit c (list (cons (cx-cell :registration reg) :revoked)) db) db))

(defthm sb-revoke-effect
  (let ((new (sb-revoke c reg target allowed db)))
    (and (implies (not (equal c d)) (equal (cx-project d new) (cx-project d db)))
         (equal (cx-read c cell new)
                (if (and allowed (equal target (cons c reg))
                         (equal cell (cx-cell :registration reg)))
                    :revoked (cx-read c cell db)))))
  :hints (("Goal" :in-theory (e/d (sb-revoke) (cx-commit))))
  :rule-classes nil)

(defthm sb-scope-test
  (let* ((scope '((:a . :old) (:b . :old) (:a . :keep)))
         (auth '((:a . :old) (:b . :old)))
         (db (cx-commit :b '(((:session :old) . :live)) nil))
         (new (sb-admit :a t scope auth :new :live db)))
    (and (equal (sb-selected :a t scope auth) '((:a . :old)))
         (equal (cx-read :a '(:session :old) new) :closed)
         (equal (cx-read :b '(:session :old) new) :live)
         (equal (cx-read :a '(:session :new) new) :live)
         (equal (sb-admit :a nil scope auth :new :live db) db)))
  :rule-classes nil)
