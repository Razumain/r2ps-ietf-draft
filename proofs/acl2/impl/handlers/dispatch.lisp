;; Handler consequences that use the abstract policy at the actual
;; release and dispatch sites. No execution of an attachment in a proof.
(in-package "ACL2")
(include-book "effects")

(local
 (defthm h-new-run-ledger
   (equal (h-get :ledger (h-new-run st req now p ledger)) ledger)
   :hints (("Goal" :in-theory (enable h-new-run)))))

(defthm h-ke2-commits-charge
  (let* ((d (h-start st req now obs))
         (next (h-account :reserve (h-ledger st req) (h-get :params st)))
         (post (h-commit st req d)))
    (implies (and (h-login req) (h-opaque req) (equal (h-get :op d) :start))
             (and next
                  (equal (h-get :ledger (h-get :args d)) next)
                  (equal (h-ledger post req) next)
                  (equal (h-pending post req) (h-get :args d)))))
  :hints (("Goal" :in-theory (enable h-start h-commit)
           :use ((:instance h-run-reserved
                    (run (h-new-run st req now (h-first-result req now obs)
                                    (h-account :reserve (h-ledger st req)
                                               (h-get :params st))))))))
  :rule-classes nil)

(defthm h-ke2-bounded
  (let* ((d (h-start st req now obs)) (pre (h-ledger st req))
         (post (h-ledger (h-commit st req d) req))
         (ticket (h-charge-ticket pre (h-get :params st))))
    (implies (and (h-login req) (h-opaque req) (equal (h-get :op d) :start))
             (and (h-account-open post)
                  (< (po-c pre) (h-cap (po-h pre) (h-get :params st)))
                  (equal (po-u ticket) 1) (equal (po-u post) 0)
                  (equal (po-c post) (+ 1 (po-c pre))))))
  :hints (("Goal" :in-theory (disable po-c po-u po-h)
           :use (h-ke2-commits-charge
                 (:instance h-account-charge-before-release
                            (s (h-ledger st req)) (p (h-get :params st))))))
  :rule-classes nil)

(defthm h-once-sign
  (let* ((d (h-sign st req now obs)) (sid (h-get :sid req))
         (post (h-commit st req d)))
    (implies (and (alistp (h-get :sessions st)) (eq (h-get :op d) :sign))
             (and (eq (h-get :mode req) :2fa)
                  (equal (h-get :svc req) "private")
                  (h-session-ok st req now)
                  (not (h-row :sessions sid post))
                  (equal (h-get :dispatch post)
                         (list sid (h-get :client req) (wp-get "value" (h-get :data req))
                               (h-get :nonce req))))))
  :hints (("Goal" :in-theory (enable h-sign h-commit h-row h-delete)))
  :rule-classes nil)

(defthm h-reply-boundary
  (let ((out (h-reply st req now obs plan)) (body (h-get :body plan)))
    (implies (stringp out)
             (and (h-reply-schema st req body)
                  (equal out (h-send st req now obs body)))))
  :hints (("Goal" :in-theory (enable h-reply)))
  :rule-classes nil)

(defthm h-post-replay-visibility
  (let* ((req (h-read st wire now obs)) (post (car (h-handle-as st wire now obs expected))))
    (implies (and (h-state-p st) (natp now) (consp req)
                  (not (h-replay-error st req now)))
             (equal (h-get :replay post) (h-get :replay (h-insert st req now)))))
  :hints (("Goal" :in-theory (enable h-handle-as h-process)
           :use ((:instance h-stage-frame (req (h-read st wire now obs)) (name :replay)))))
  :rule-classes nil)
