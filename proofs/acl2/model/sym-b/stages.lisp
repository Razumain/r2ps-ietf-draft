;; G9. Carry stage failures into completion across configuration changes.
;; Earlier attempts are local observations (stage p cfg outer inner rows).
;; Cover cumulative prefixes, even when there is no later acceptance.
(in-package "ACL2")
(include-book "roles")

(defund sb-demand (stage p)
  (case stage
    (:envelope (len (g9-outer-roles p)))
    (:inner (1+ (len (g9-outer-roles p))))
    (:factor (len (g9-required p)))))

(defund sb-passed (stage p cfg outer inner rows)
  (let ((n (sb-demand stage p)))
    (and n (g9-route p cfg) (g9-outer-ok outer p cfg)
         (<= n (len (g9-log p cfg outer inner rows))))))

(defthm sb-needed-position
  (implies (and (sb-passed stage p cfg outer inner rows)
                (natp i) (< i (sb-demand stage p)))
           (and (< i (len rows)) (< i (len (g9-required p)))
                (equal (nth i rows) (g9-expected (nth i (g9-required p)) p cfg))))
  :hints (("Goal" :use sb-stage-index :in-theory (enable sb-passed)))
  :rule-classes nil)

;; Only the version may differ. Keep both received protected strings
;; identical, and check each attempt under its own trusted map.
(defund sb-attempt (a x)
  (let ((p (cadr a)) (final (car x)))
    (and (equal (car p) (car final)) (equal (cddr p) (cddr final))
         (equal (cadddr a) (caddr x)) (equal (nth 4 a) (cadddr x))
         (sb-passed (car a) p (caddr a) (cadddr a) (nth 4 a) (nth 5 a)))))

(defun sb-history-ok (attempts x)
  (if (atom attempts) t
    (and (sb-attempt (car attempts) x) (sb-history-ok (cdr attempts) x))))

(defthm sb-attempt-required
  (implies (and (member-equal a attempts) (not (sb-attempt a x)))
           (not (sb-history-ok attempts x))))

;; Retain actual final rows even on failure. The veto is computed from
;; the earlier attempts. It never grants permission to bypass final checks.
(defund sb-submit (attempts x)
  (list (car x) (cadr x) (caddr x) (cadddr x) (nth 4 x)
        (not (sb-history-ok attempts x))))

(defthm sb-earlier-failure
  (let* ((id (caar x)) (sent (sb-submit attempts x))
         (out (assoc-equal id (sb-finish (cons sent later) done))))
    (implies (and (not (assoc-equal id done)) (member-equal a attempts)
                  (not (sb-attempt a x)))
             (and (equal (caddr out) :reject)
                  (equal (cadddr out)
                         (g9-log (car x) (cadr x) (caddr x) (cadddr x) (nth 4 x))))))
  :hints (("Goal" :use ((:instance sb-first-completion (x (sb-submit attempts x))))
           :in-theory (e/d (sb-submit sb-terminal) (sb-first-completion sb-finish))))
  :rule-classes nil)

(defthm sb-mixed-rotation
  (let* ((p *g9-login*) (c *g9-mixed*) (o *g9-first*) (j (g9-sign-fixture "ES256" t))
         (q (update-nth 1 :v2 p)) (new (update-nth 2 :v2 c))
         (rows (g9-prepare (g9-required p) p c))
         (x (list q new o j (g9-prepare (g9-required q) q new)))
         (prefix (take 3 rows)) (outer (list :envelope p c o j prefix))
         (missing (list :inner p c o j prefix)))
    (and (sb-attempt outer x) (not (sb-attempt missing x))
         (equal (caddr (sb-terminal (sb-submit (list outer) x)))
                '(:dispatch :rx1 :v2 :create))
         (equal (caddr (sb-terminal (sb-submit (list outer missing) x))) :reject)))
  :rule-classes nil)
