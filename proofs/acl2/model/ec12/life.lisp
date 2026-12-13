; Trace 1.2 lifecycle projections for the existing W1.7 ledger cases.
(in-package "ACL2")
(include-book "../ec/export")
(include-book "../w17/profiles")

; G7 and OA use separate executions of the settled administrative lift.
; The W1.7 adapter compares the budgets and reads the accepted G7 audit.
(defun ec12-life-audit (q before after)
  (let* ((locked (w17-play q (w17-locked-inputs q) 100 (w17-initial q)))
         (lift (w17-lift q))
         (post (g7-step q lift 100 locked))
         (audit (g7-at :audit (g7-work post))))
    (and (g7-request-ok q lift 100 locked)
         (equal (g7-budget (g7-work locked)) before)
         (equal (g7-budget (g7-work post)) after)
         (equal (g7-g post) (g7-g locked))
         (equal (g7-record post) (g7-record locked))
         (equal audit (cadddr lift)) audit)))

; The selected short-limit policy freezes new reservations at N below K,
; even if the last reservation can still finalize. The existing lock
; identity is scoped by subject and the authorization's pre-lift epoch.
(defun ec12-life-locking (e before after)
  (and (oa-reserve e)
       (< (nk-short before) (nk-n *w17-limits*))
       (<= (nk-n *w17-limits*) (nk-short after))
       (< (po-c after) (nk-k *w17-limits*))))

(defun ec12-life-unlock-auth (q s tr before after)
  (let ((e (car tr)))
    (and (eq (car e) :reopen-admin)
         (oa-transition s e (cdr tr))
         (equal (nk-epoch after) (1+ (nk-epoch before)))
         (equal (po-h after) (1+ (po-h before)))
         (equal (po-c after) (po-c before))
         (equal (po-i after) (po-i before))
         (if (nk-phase before)
             ; The race has checked OA authority at the exact subject
             ; and epoch, with no second, G7 audit observation.
             (list s e)
           (ec12-life-audit q before after)))))

; Match the actual cap-closing OA expiry to the existing G7 transition
; at the pending run's deadline. It is not temporary lock expiry.
(defun ec12-life-expiry-block (q before after)
  (let* ((xs (append (w17-after-admin q) (w17-attempt q 3)
                     (list (car (w17-attempt q 4)))))
         (pending (w17-play q xs 100 (w17-initial q)))
         (deadline (caddr (g7-at :pending (g7-work pending))))
         (close (cadr (w17-attempt q 4)))
         (closed (g7-step q close deadline pending)))
    (and (natp deadline) (g7-request-ok q close deadline pending)
         (equal (g7-budget (g7-work pending)) before)
         (equal (g7-budget (g7-work closed)) after)
         (not (g7-blocked pending)) (g7-blocked closed))))

(defun ec12-life-step (q s tr)
  (let* ((e (car tr)) (before (w17-nk (cdr tr))) (after (w17-nk tr))
         (at (len tr)) (subject (oa-gen s))
         (lock (1+ (nfix (nk-epoch before)))))
    (and (oa-nk-permits e (cdr tr) *w17-limits*)
         (cond
          ((ec12-life-locking e before after)
           (tx-note at "Lock" "server" (list subject lock nil) nil))
          ((eq (car e) :reopen-admin)
           (let ((authorization (ec12-life-unlock-auth q s tr before after)))
             (and authorization
                  (tx-note at "AdminUnlock" "server"
                           (list subject lock (tx-handle authorization (list authorization))) nil))))
          ((and (eq (car e) :expire)
                (not (nk-blocked before *w17-limits*))
                (nk-blocked after *w17-limits*)
                (ec12-life-expiry-block q before after))
           (tx-note at "Block" "server" (list subject "expiry") nil))))))

(defun ec12-life-ledger (q s tr)
  (if (atom tr) nil
    (let ((event (ec12-life-step q s tr)))
      (append (ec12-life-ledger q s (cdr tr)) (and event (list event))))))

(defun ec12-life-name-p (name)
  (member-equal name '("Lock" "AdminUnlock" "Block" "LockExpired" "ClientRevoked")))

(defun ec12-life-strip (rows)
  (if (atom rows) nil
    (if (ec12-life-name-p (caar rows))
        (ec12-life-strip (cdr rows))
      (cons (car rows) (ec12-life-strip (cdr rows))))))

(defun ec12-life-merge (base extra)
  (declare (xargs :measure (+ (acl2-count base) (acl2-count extra))))
  (cond ((atom base) extra)
        ((atom extra) base)
        ((or (< (nth 7 (car extra)) (nth 7 (car base)))
             (and (equal (nth 7 (car extra)) (nth 7 (car base)))
                  (equal (caar base) "TrustChecked")))
         (cons (car extra) (ec12-life-merge base (cdr extra))))
        (t (cons (car base) (ec12-life-merge (cdr base) extra)))))

(defconst *ec12-life-branches*
  '("G5o" "G5p" "G5unlock" "G7unlock" "G5block" "G5last" "G5cancel" "G5finish"))

(defun ec12-life-extra (spec)
  (let ((branch (cadr spec)))
    (and (member-equal branch *ec12-life-branches*)
         (let* ((id (tx-account-label branch))
                (q (w17-q id)) (s (w17-subject id)) (tr (tx-ledger s branch)))
           (and (w17-account-ok s tr)
                (ec12-life-ledger q s tr))))))

(defun ec12-life (spec)
  (ec12-life-merge (ec-capture spec) (ec12-life-extra spec)))

(local (in-theory (disable ec12-life-locking ec12-life-unlock-auth
                           ec12-life-expiry-block oa-nk-permits w17-nk
                           ec-capture w17-account-ok tx-ledger)))

(defthm ec12-life-step-private
  (let ((e (ec12-life-step q s tr)))
    (and (not (nth 8 e))
         (implies e (ec12-life-name-p (car e))))))

(defthm ec12-life-step-has-ledger-evidence
  (let* ((e (car tr)) (before (w17-nk (cdr tr))) (after (w17-nk tr))
         (row (ec12-life-step q s tr)))
    (implies row
             (and (equal (nth 7 row) (len tr))
                  (oa-nk-permits e (cdr tr) *w17-limits*)
                  (cond
                   ((equal (car row) "Lock")
                    (ec12-life-locking e before after))
                   ((equal (car row) "AdminUnlock")
                    (and (eq (car e) :reopen-admin)
                         (ec12-life-unlock-auth q s tr before after)))
                   (t (and (equal (car row) "Block")
                           (eq (car e) :expire)
                           (not (nk-blocked before *w17-limits*))
                           (nk-blocked after *w17-limits*)
                           (ec12-life-expiry-block q before after)))))))
  :rule-classes nil)

(local
 (defthm ec12-life-strip-append
   (equal (ec12-life-strip (append xs ys))
          (append (ec12-life-strip xs) (ec12-life-strip ys)))))

(defthm ec12-life-ledger-private
  (and (not (tx-frame (ec12-life-ledger q s tr)))
       (not (ec12-life-strip (ec12-life-ledger q s tr))))
  :hints (("Goal" :induct (ec12-life-ledger q s tr)
           :in-theory (disable ec12-life-step))))

(defthm ec12-life-merge-private
  (and (implies (not (tx-frame extra))
                (equal (tx-frame (ec12-life-merge base extra)) (tx-frame base)))
       (implies (not (ec12-life-strip extra))
                (equal (ec12-life-strip (ec12-life-merge base extra))
                       (ec12-life-strip base))))
  :hints (("Goal" :induct (ec12-life-merge base extra))))

(defthm ec12-life-frame
  (equal (tx-frame (ec12-life spec)) (tx-frame (ec-capture spec))))

(defthm ec12-life-preserves-legacy-rows
  (implies (equal (ec12-life-strip (ec-capture spec)) (ec-capture spec))
           (equal (ec12-life-strip (ec12-life spec)) (ec-capture spec))))

; The selected policy has no automatic unlock. An authentication
; attempt's :expire action cannot supply LockExpired's evidence.
(defthm ec12-life-no-automatic-unlock
  (not (nk-admit (list :reopen-auto epoch run checked) state *w17-limits*))
  :hints (("Goal" :in-theory (enable nk-admit))))

; An actual G7 revocation can be projected when a history executes it.
; The fixed ledger keys contain no such transition.
(defun ec12-life-revoke (q e now before at)
  (let* ((after (g7-step q e now before))
         (peer (cadr e)) (authorization (caddr e)))
    (and (g7-revoke-p q e) (not (g7-revoked before)) (g7-revoked after)
         (tx-note at "ClientRevoked" "server"
                  (list (tx-handle peer (list (car q)))
                        (tx-handle authorization (list authorization))) nil))))

(defthm ec12-life-revoke-witness
  (let* ((q (w17-q :end)) (before (w17-open-state :end))
         (revoke (list :revoke (car q) (list :revocation-authorized (car q)))))
    (equal (ec12-life-revoke q revoke 100 before 1)
           (tx-note 1 "ClientRevoked" "server" '(1 1) nil)))
  :rule-classes nil)

; Check complete finite outputs, the unchanged old rows, and retained
; receipt edges on the eight ledger traces with lifecycle observations.
(local
 (defun ec12-life-sample (key expected)
   (let* ((spec (assoc-equal key *tx-cases*))
          (base (ec-capture spec))
          (rows (ec12-life spec)))
     (and spec
          (equal (ec12-life-extra spec) expected)
          (equal (ec12-life-strip rows) base)
          (equal (tx-frame rows) (tx-frame base))
          (ec-edges rows nil)))))

(local
 (defthm ec12-life-eight-samples
   (let ((lock (tx-note 4 "Lock" "server" '(1 1 nil) nil))
         (unlock (tx-note 7 "AdminUnlock" "server" '(1 1 1) nil))
         (pending-unlock (tx-note 6 "AdminUnlock" "server" '(1 1 1) nil))
         (block (tx-note 13 "Block" "server" '(1 "expiry") nil)))
     (and (ec12-life-sample "G5unlock/opq" (list lock unlock))
          (ec12-life-sample "G7unlock/opq" (list lock unlock))
          (ec12-life-sample "G5o/opq" (list lock unlock))
          (ec12-life-sample "G5p/opq" (list lock unlock))
          (ec12-life-sample "G5block/opq" (list lock unlock block))
          (ec12-life-sample "G5last/opq" (list lock unlock))
          (ec12-life-sample "G5cancel/opq" (list lock pending-unlock))
          (ec12-life-sample "G5finish/opq" (list lock))))
   :rule-classes nil))
