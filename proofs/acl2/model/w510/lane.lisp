; W5.10a. Selected slot in a serialized registration. The state pairs
; the Package A cell with the PI-F1 log and a set of retired session IDs.
; All selectors below are model projections, with no wire format changes.
(in-package "ACL2")
(include-book "credential")
(include-book "account")
(include-book "challenge")

(defun j-s (row) (caar row))
(defun j-fs (row) (cadr row))
(defun j-ended (row) (caddr row))
(defun j-session (s) (g7-at :session (g7-work s)))
(defun j-sid (a) (and a (list (cadr a) (caddr a) (nth 4 a))))
(defun j-new (q e now s)
  (let ((r (cadddr e)))
    (list (cadr r) q (g7-g s) (g7-record s) (car r)
          (+ (nfix now) (if (eq (cadr r) :2fa_update) 5 40)))))
(defun j-rework (s w)
  (g7-state (g7-g s) (g7-record s) (g7-spent s) (g7-revoked s) w))

; Only :install and :begin use the run table. Local maintenance never
; writes credentials. Retire a failed update without installing it.
(defun j-fop (tag)
  (case tag
    (:issue :issue)
    ((:f-open :f-decline :fail) :accept)
    (:f-cancel :cancel)
    (:f-expire :expire)
    ((:revoke :install :block) :invalidate)
    (otherwise :idle)))
(defun j-fnext (tag q e now row)
  (w5f-step (j-fop tag) (list q (g7-g (j-s row))) (cadddr e) now
            t (not (eq tag :fail)) (j-fs row)))
(defun j-admitp (tag) (member-eq tag '(:open :f-open)))
(defun j-btag (tag)
  (if (eq tag :failed-ke3) :close
    (and (member-eq tag '(:reserve :close :unlock :decline :open)) tag)))
(defun j-finish (tag q e now s w)
  (cond ((j-admitp tag)
         (g7-put :uses 0 (g7-put :session (j-new q e now s) w)))
        ((eq tag :begin) (g7-start-work (cadddr e) (g7-authority e) w))
        ((eq tag :abort) (g7-end-work (cadddr e) (g7-authority e) w))
        ((eq tag :end) (g7-put :offers nil (g7-put :session nil w)))
        ((eq tag :block) (g7-put :blocked t (g7-put :offers nil (g7-put :session nil w))))
        ((eq tag :private) (g7-put :uses (+ 1 (nfix (g7-at :uses w))) w))
        (t w)))
(defun j-cell (tag q e id now st)
  (let ((s (car st)))
    (case tag
      (:revoke (cons (g7-state (g7-g s) (g7-record s) (g7-spent s) t nil) (cdr st)))
      (:install (j-cred q e id now st))
      (otherwise
       (cons (j-rework s (j-finish tag q e now s (j5-step (j-btag tag) q e now s)))
             (if (eq tag :begin) (cdr (j-cred q e id now st)) (cdr st)))))))
(defun j-close-id (before after)
  (and before (not (equal before after)) (j-sid before)))
(defun j-retire (a b ended)
  (let ((sid (j-close-id a b))) (if sid (cons sid ended) ended)))
(defun j-lane (tag q e id now row)
  (let ((cell (j-cell tag q e id now (car row))))
    (list cell (j-fnext tag q e now row)
          (j-retire (j-session (j-s row)) (j-session (car cell)) (j-ended row)))))

; This step completes its last protected reply, if any, before dropping
; the old session handle. The erasure observation uses the old identity,
; never the replacement key. A6b covers physical copies.
(defun j-erasure (row post)
  (let ((sid (j-close-id (j-session (j-s row)) (j-session (j-s post)))))
    (and sid (list :server sid :session-material))))
(defthm j-lane-s (equal (j-s (j-lane tag q e id now row))
                        (car (j-cell tag q e id now (car row))))
  :hints (("Goal" :in-theory (disable j-cell j-fnext j-retire))))
(defthm j-lane-fs (equal (j-fs (j-lane tag q e id now row))
                         (j-fnext tag q e now row))
  :hints (("Goal" :in-theory (disable j-cell j-fnext j-retire))))
(defthm j-lane-ended
  (equal (j-ended (j-lane tag q e id now row))
         (j-retire (j-session (j-s row))
                   (j-session (car (j-cell tag q e id now (car row)))) (j-ended row)))
  :hints (("Goal" :in-theory (disable j-cell j-fnext j-retire))))

(local (in-theory (disable j-s j-fs j-ended j-session j-lane j-new j-cred
                           j-fnext j-retire j-fop j-btag j-admitp
                           j5-step j5-ok j5-effect w5f-effect w5f-step
                           g7-budget g7-work g7-record g7-g
                           g7-spent g7-revoked g7-offer g7-run g7-authority)))
(defthm j-terminal
  (let* ((post (j-lane tag q e id now row))
         (sid (j-close-id (j-session (j-s row)) (j-session (j-s post)))))
    (and (implies (member-equal old (j-ended row))
                  (member-equal old (j-ended post)))
         (implies sid
                  (and (member-equal sid (j-ended post))
                       (equal (j-erasure row post) (list :server sid :session-material))))))
  :hints (("Goal" :in-theory (e/d (j-retire) (j-close-id j-cell))))
  :rule-classes nil)

(defthm j-finish-frame
  (let ((z (j-finish tag q e now s w)))
    (and (equal (g7-budget z) (g7-budget w))
         (equal (g7-at :pending z) (g7-at :pending w))
         (equal (g7-at :reservation z) (g7-at :reservation w))))
  :hints (("Goal" :in-theory (e/d (g7-budget g7-start-work g7-end-work)
                                  (remove-equal)))))
(defthm j-finish-valid
  (implies (j5-ok w) (j5-ok (j-finish tag q e now s w)))
  :hints (("Goal" :use ((:instance j5-frame (z (j-finish tag q e now s w))))
           :in-theory (disable j-finish))))
(defthm j-rework-fields
  (let ((z (j-rework s w)))
    (and (equal (g7-work z) w)
         (equal (g7-g z) (g7-g s))
         (equal (g7-record z) (g7-record s))
         (equal (g7-revoked z) (g7-revoked s))))
  :hints (("Goal" :in-theory (enable g7-work g7-g g7-record g7-revoked))))
(defthm j-cell-ordinary
  (implies (not (member-eq tag '(:install :revoke)))
           (let* ((s (car st)) (after (car (j-cell tag q e id now st))))
             (and (equal (g7-g after) (g7-g s))
                  (equal (g7-record after) (g7-record s))
                  (equal (g7-revoked after) (g7-revoked s))
                  (equal (g7-work after)
                         (j-finish tag q e now s (j5-step (j-btag tag) q e now s))))))
  :hints (("Goal" :in-theory (disable j-rework j-finish))))
(defthm j-cell-revoked
  (let ((after (car (j-cell :revoke q e id now st))))
    (and (g7-revoked after) (not (g7-work after))
         (equal (g7-g after) (g7-g (car st)))
         (equal (g7-record after) (g7-record (car st)))))
  :hints (("Goal" :in-theory (enable g7-work g7-g g7-record g7-revoked))))
(defthm j-cell-installed
  (implies (j-authorized q e id now st)
           (let ((after (car (j-cell :install q e id now st))))
             (and (not (g7-work after))
                  (equal (g7-g after) (+ 1 (g7-g (car st))))
                  (equal (g7-record after) (g7-content e)))))
  :hints (("Goal" :use j-install-erases)))

; At the exact same post-state as the session and credential writes,
; the new accounting projection is either retired or the pkg9 result.
(defund j-effect (tag q e id now row)
  (let* ((s (j-s row)) (post (j-lane tag q e id now row))
         (z (j-s post)) (btag (j-btag tag)) (w (j5-step btag q e now s)))
    (and (j5-effect btag q e now s)
         (j5-ok (g7-work z))
         (if (member-eq tag '(:install :revoke))
             (not (g7-work z))
           (and (equal (g7-budget (g7-work z)) (g7-budget w))
                (equal (g7-at :pending (g7-work z)) (g7-at :pending w))
                (equal (g7-at :reservation (g7-work z)) (g7-at :reservation w))))
         (if (eq tag :install)
             (and (j-authorized q e id now (car row))
                  (equal (g7-g z) (+ 1 (g7-g s))) (equal (g7-record z) (g7-content e)))
           (and (equal (g7-g z) (g7-g s)) (equal (g7-record z) (g7-record s))))
         (equal (j-fs post) (j-fnext tag q e now row))
         (w5f-effect (j-fop tag) (list q (g7-g s)) (cadddr e) now
                     t (not (eq tag :fail)) (j-fs row)))))
(defthm j-lane-conforms
  (implies (and (j5-ok (g7-work (j-s row)))
                (implies (eq tag :install) (j-authorized q e id now (car row))))
           (j-effect tag q e id now row))
  :hints (("Goal"
           :cases ((eq tag :install) (eq tag :revoke))
           :use ((:instance j5-conformance (tag (j-btag tag)) (x e) (s (j-s row)))
                 (:instance w5f-conforms (op (j-fop tag)) (scope (list q (g7-g (j-s row))))
                            (run (cadddr e)) (authenticated t) (verified (not (eq tag :fail)))
                            (fs (j-fs row))))
           :in-theory (e/d (j-s j-effect) (j-cell j-finish))))
  :rule-classes nil)
