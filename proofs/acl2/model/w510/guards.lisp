; Pointwise proof at the commit position. Tags are private return values
; of j-choose. An input cannot select a tag directly.
(in-package "ACL2")
(include-book "decision")

(defund j-auth-post (tag q x now reg)
  (let* ((e (car x)) (row (j-row q reg)) (s (j-s row)) (r (cadddr e))
         (scope (list q (g7-g s))) (fs (j-fs row)))
    (and (implies (j-admitp tag) (j-compatible q x now reg))
         (implies (member-eq tag '(:open :decline))
                  (and (g7-opaque q) (j5-success q e now s)))
         (implies (member-eq tag '(:f-open :f-decline :fail))
                  (and (not (g7-opaque q)) (w5f-bound :accept scope r now t t fs)
                       (iff (eq tag :fail)
                            (not (equal (nth 4 e) (g7-factor q (g7-g s) (g7-record s) r)))))))))
(defund j-safe (tag q x now reg)
  (let* ((e (car x)) (row (j-row q reg)) (s (j-s row)) (r (cadddr e)))
    (and (j-auth-post tag q x now reg)
         (implies (eq tag :private)
                  (and (eq (car e) :service) (eq (nth 4 e) :private)
                       (not (g7-blocked s)) (j-eligible r now row)
                       (g7-live-service q e now s) (< (nfix (g7-at :uses (g7-work s))) 2)))
         (implies (eq tag :public)
                  (and (eq (car e) :service) (eq (nth 4 e) :public) (not r)))
         (implies (eq tag :begin)
                  (and (eq (car e) :begin)
                       (equal (ga-input q e (nth 8 x) (cdar row)) e)
                       (g7-begin q e now s)))
         (implies (eq tag :reserve) (j5-enabled :reserve q e now s))
         (implies (eq tag :issue)
                  (w5f-enabled :issue (list q (g7-g s)) r now t nil (j-fs row)))
         (implies (eq tag :revoke) (eq (car e) :revoke))
         (implies (eq tag :unlock) (eq (car e) :unlock)))))
(local (in-theory (disable j-s j-fs j-ended j-reg j-dead j-row j-other j-session
                           j-compatible j5-success j5-enabled j-eligible g7-current
                           g7-opaque g7-begin g7-endable g7-slotp g7-factor
                           g7-g g7-record g7-work g7-blocked ga-input
                           w5f-enabled w5f-cancel w5f-expire g7-live-service
                           g7-before j-tag j-choose j-gate j-replay j-mode
                           j-admin-ok j-timeout j-finish-auth j-change)))
(local
 (defthm j-timeout-range
   (member-eq (j-timeout q e now row) '(nil :end :close :f-expire))
   :hints (("Goal" :in-theory (enable j-timeout)))
   :rule-classes nil))
(local
 (defthm j-auth-cases
   (let ((tag (j-finish-auth q x now reg)))
     (and (member-eq tag '(nil :open :f-open :decline :f-decline :fail :failed-ke3))
          (j-auth-post tag q x now reg)))
   :hints (("Goal" :in-theory (e/d (j-auth-post j-finish-auth)
                                    (w5f-matches))))
   :rule-classes nil))
(local
 (defthm j-not-auth
   (implies (not (member-eq tag '(:open :f-open :decline :f-decline :fail)))
            (j-auth-post tag q x now reg))
   :hints (("Goal" :in-theory (enable j-auth-post)))))
(defthm j-choice-safe
  (j-safe (j-choose q x now reg) q x now reg)
  :hints (("Goal" :use (j-auth-cases
                        (:instance j-timeout-range (e (car x)) (row (j-row q reg))))
           :in-theory (e/d (j-safe j-choose j-change) (w5f-bound))))
  :rule-classes nil)
(defthm j-checked
  (let* ((tag (j-tag q x now modes db)) (e (car x)) (reg (j-reg (car q) db))
         (s (j-s (j-row q reg))))
    (implies tag
             (and (not (j-dead reg)) (j-safe tag q x now reg)
                  (if (j-admin e) (j-admin-ok q x now s)
                    (and (j-replay q x now db) (j-mode e (cadr x) modes)))
                  (implies (not (eq (car e) :revoke)) (g7-current q e s)))))
  :hints (("Goal" :use ((:instance j-choice-safe (reg (j-reg (car q) db))))
           :in-theory (e/d (j-tag j-gate) (j-admin))))
  :rule-classes nil)
(defthm j-authority
  (let* ((tag (j-tag q x now modes db)) (e (car x))
         (s (j-s (j-row q (j-reg (car q) db)))))
    (and (implies (eq tag :revoke)
                  (and (g7-revoke-p q e) (equal (nth 7 x) (caddr e))))
         (implies (eq tag :unlock)
                  (and (equal (nth 7 x) (j-lock q s)) (j5-enabled :unlock q e now s)))))
  :hints (("Goal" :use j-checked
           :in-theory (e/d (j-safe j-admin-ok) (w5f-bound j-lock g7-revoke-p))))
  :rule-classes nil)

; A nonempty map entry must agree with the baseline handler. In
; particular, changing the allow decision cannot fill an absent entry.
(defthm j-dispatch
  (let* ((e (car x)) (tag (j-tag q x now modes db))
         (row (j-row q (j-reg (car q) db))))
    (implies (member-eq tag '(:public :private))
             (and (j-replay q x now db)
                  (equal (cdr (assoc-equal tag modes)) (cadr x))
                  (if (eq tag :public) (eq (cadr x) :1fa)
                    (and (eq (cadr x) :2fa)
                         (j-eligible (cadddr e) now row)
                         (g7-live-service q e now (j-s row)))))))
  :hints (("Goal" :use j-checked :in-theory (enable j-safe j-mode)))
  :rule-classes nil)
(defthm j-replay-denied
  (implies (and (not (j-admin (car x))) (member-equal (j-key q x) (cdr db)))
           (not (j-tag q x now modes db)))
  :hints (("Goal" :use j-checked :in-theory (e/d (j-replay) (j-admin j-key))))
  :rule-classes nil)
