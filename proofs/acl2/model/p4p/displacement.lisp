; GOALS 294-298,369-377. Concrete free keys in the SP term algebra.
; The materialization function is an interpretation of a policy state.
; Real entropy, authority checks by the provider and physical wiping
; are outside this model.
(in-package "ACL2")
(include-book "../w510/joint")
(include-book "projection-prefix")

(defun pd-material (a)
  (and a (list (j-sid a) (sp-key (j-sid a)) (sp-cek (j-sid a)))))
(defun pd-binding (q db) (pd-material (j-old q db)))
(defun pd-authority (q x now db tag)
  (let* ((e (car x)) (row (j-at q db)) (s (j-s row)))
    (and (nth 5 x)
         (case tag
           (:open (j5-enabled tag q e now s))
           (:f-open (w5f-accept :accept (list q (g7-g s)) (cadddr e) now t t (j-fs row)))
           (otherwise nil)))))
(local (in-theory (disable j-old j-commit j-tag j-at j-new j-sid j-s j-fs j-reg
                           j-compatible j-session j-other g7-g j-erasure j-past
                           j5-enabled w5f-accept j-admitp)))
(local
 (defthm pd-fresh
   (implies (not (equal a b))
            (and (not (equal (sp-key a) (sp-key b)))
                 (not (equal (sp-cek a) (sp-cek b)))
                 (not (equal (sp-key a) (sp-cek b)))
                 (not (equal (sp-cek a) (sp-key b)))))
   :hints (("Goal" :in-theory (enable sp-key sp-cek mi-cek)))))
(defthm pd-scope
  (let ((tag (j-tag q x now modes db)))
    (implies (j-admitp tag) (pd-authority q x now db tag)))
  :hints (("Goal" :use (j-displaces j-auth-commit)
           :in-theory (enable j-compatible j-admitp)))
  :rule-classes nil)
(defthm pd-exchange
  (let* ((tag (j-tag q x now modes db)) (after (j-commit q x now modes db))
         (a (j-old q db)) (b (j-old q after))
         (old (pd-binding q db)) (new (pd-binding q after)))
    (implies (and a (j-admitp tag))
             (and (pd-authority q x now db tag)
                  (equal (cadr a) q)
                  (or (eq (car b) :2fa_update) (nth 6 x))
                  (equal b (j-new q (car x) now (j-s (j-at q db))))
                  (equal new (pd-material (j-new q (car x) now (j-s (j-at q db)))))
                  (not (equal (car old) (car new)))
                  (not (member-equal (cadr old) (cdr new)))
                  (not (member-equal (caddr old) (cdr new)))
                  (j-past q (j-sid a) after)
                  (j-erasure (j-at q db) (j-at q after)))))
  :hints (("Goal" :use (pd-scope j-displaces j-no-transfer)
           :in-theory (disable pd-authority))
          (and stable-under-simplificationp '(:in-theory (enable j-new))))
  :rule-classes nil)
(defthm pd-decline
  (implies (member-eq (j-tag q x now modes db) '(:fail :decline :f-decline))
           (equal (pd-binding q (j-commit q x now modes db)) (pd-binding q db)))
  :hints (("Goal" :use j-denied :in-theory (disable pd-material)))
  :rule-classes nil)
(defthm pd-control
  (let* ((q *jf-o*) (db (jf-do q (jf-reserve q 2) *jf-o-first*))
         (request (jf-open q 2)) (ok (update-nth 6 t request))
         (a (pd-binding q db)) (b (pd-binding q (jf-do q ok db))))
    (and a b (equal a (pd-binding q (jf-do q request db)))
         (pd-authority q ok 100 db :open)
         (not (equal (cadr a) (cadr b))) (not (equal (caddr a) (caddr b)))))
  :rule-classes nil)
