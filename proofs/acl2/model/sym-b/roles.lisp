;; G9. Bind successful stages to positions in the independently selected
;; plan, including before a later rejection. Completion order is oldest first.
(in-package "ACL2")
(include-book "../g9-history")

(defun sb-scan-induct (i slots rows)
  (if (or (zp i) (atom slots) (atom rows)) nil
    (sb-scan-induct (1- i) (cdr slots) (cdr rows))))

(defthm sb-scan-index
  (let ((log (g9-scan slots rows p cfg inner)))
    (implies (and (natp i) (< i (len log)))
             (and (< i (len slots)) (< i (len rows))
                  (equal (nth i log) (nth i rows))
                  (equal (nth i log) (g9-expected (nth i slots) p cfg)))))
  :hints (("Goal" :induct (sb-scan-induct i slots rows)
           :expand ((g9-scan slots rows p cfg inner))
           :in-theory (disable g9-expected g9-inner-ok)))
  :rule-classes nil)

(defthm sb-stage-index
  (let ((log (g9-log p cfg outer inner rows)))
    (implies (and (natp i) (< i (len log)))
             (and (g9-route p cfg) (< i (len (g9-required p)))
                  (< i (len rows)) (equal (nth i log) (nth i rows))
                  (equal (nth i log) (g9-expected (nth i (g9-required p)) p cfg)))))
  :hints (("Goal" :use ((:instance sb-scan-index (slots (g9-required p))))
           :in-theory (e/d (g9-log) (g9-scan))))
  :rule-classes nil)

(defthm sb-complete-plan
  (implies (g9-dispatch p cfg outer inner rows)
           (and (equal (len (g9-log p cfg outer inner rows)) (len (g9-required p)))
                (equal rows (g9-prepare
                             (append (g9-outer-roles p)
                                     (cons (list :verify (g9-signer p))
                                           (g9-factor-roles p))) p cfg))))
  :hints (("Goal" :use g9-no-downgrade
           :in-theory (e/d (g9-dispatch g9-required)
                           (g9-outer-roles g9-signer g9-factor-roles g9-prepare))))
  :rule-classes nil)

;; Each attempted completion supplies the interpretation, trusted snapshot,
;; envelopes and actual operation rows in the order used by g9-decisions.
;; The optional sixth input is a local veto from earlier attempts.
;; Keep the first terminal outcome and its stage log, even on failure.
(defund sb-terminal (x)
  (let* ((p (car x)) (c (cadr x)) (o (caddr x)) (j (cadddr x)) (rows (nth 4 x)))
    (list (car p) c (if (nth 5 x) :reject (or (g9-dispatch p c o j rows) :reject))
          (g9-log p c o j rows))))

(defun sb-finish (xs done)
  (if (atom xs) done
    (let ((r (sb-terminal (car xs))))
      (sb-finish (cdr xs) (if (assoc-equal (car r) done) done (cons r done))))))

(defthm sb-done-stable
  (implies (assoc-equal id done)
           (equal (assoc-equal id (sb-finish xs done)) (assoc-equal id done))))

(defthm sb-done-append
  (equal (sb-finish (append xs ys) done)
         (sb-finish ys (sb-finish xs done))))

(local (defthm sb-keys
         (implies (alistp db) (iff (member-equal id (strip-cars db)) (assoc-equal id db)))
         :hints (("Goal" :induct (assoc-equal id db)))))
(defthm sb-one-terminal
  (implies (and (alistp done) (no-duplicatesp-equal (strip-cars done)))
           (no-duplicatesp-equal (strip-cars (sb-finish xs done))))
  :hints (("Goal" :induct (sb-finish xs done) :in-theory (enable sb-terminal))))

(defthm sb-no-earlier-decision
  (implies (not (assoc-equal id (sb-finish (append before between) nil)))
           (not (assoc-equal id (sb-finish before nil))))
  :rule-classes nil)

;; Any observed dispatch in any prefix survives extension. Thus a rejection
;; observed in the full table rules out a dispatch at every earlier index.
(defthm sb-no-dispatch-in-prefix
  (let ((old (assoc-equal id (sb-finish before nil)))
        (end (assoc-equal id (sb-finish (append before later) nil))))
    (implies (equal (caddr end) :reject)
             (not (equal (car (caddr old)) :dispatch))))
  :hints (("Goal" :cases ((assoc-equal id (sb-finish before nil)))
           :use ((:instance sb-done-stable (done (sb-finish before nil)) (xs later)))))
  :rule-classes nil)

(defthm sb-first-completion
  (let ((r (sb-terminal x)))
    (implies (not (assoc-equal (car r) done))
             (equal (assoc-equal (car r) (sb-finish (cons x later) done)) r)))
  :hints (("Goal" :expand ((sb-finish (cons x later) done)))))

(defthm sb-omitted-check-rejects
  (implies (and (member-equal slot (g9-required p))
                (not (member-equal (g9-expected slot p cfg) rows)))
           (not (g9-dispatch p cfg outer inner rows)))
  :hints (("Goal" :use (g9-all-at-dispatch g9-no-downgrade)))
  :rule-classes nil)

(defthm sb-strong-reject
  (let* ((x (list p cfg outer inner rows))
         (at (assoc-equal (car p) (sb-finish (cons x later) done))))
    (implies (and (not (assoc-equal (car p) done))
                  (not (g9-dispatch p cfg outer inner rows)))
             (equal at (list (car p) cfg :reject (g9-log p cfg outer inner rows)))))
  :hints (("Goal" :use ((:instance sb-first-completion
                                  (x (list p cfg outer inner rows))))
           :in-theory (e/d (sb-terminal) (sb-first-completion sb-finish))))
  :rule-classes nil)

(defthm sb-terminal-test
  (let* ((p *g9-login*) (c *g9-mixed*) (o *g9-first*) (j (g9-sign-fixture "ES256" t))
         (rows (g9-prepare (g9-required p) p c)) (short (butlast rows 1))
         (bad (list p c o j short)) (good (list p c o j rows)))
    (and (equal (caddr (sb-terminal good)) '(:dispatch :rx1 :v1 :create))
         (equal (cadddr (sb-terminal bad)) short)
         (equal (caddr (sb-terminal bad)) :reject)
         (equal (sb-finish (list bad good) nil) (list (sb-terminal bad)))
         (equal (sb-finish (list good bad) nil) (list (sb-terminal good)))))
  :rule-classes nil)
