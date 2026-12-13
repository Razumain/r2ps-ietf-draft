; Restrict capture to the original ground checks at 8d67d1a.
; Grouped witnesses exercise both deployments or both suite inputs.
; No success value or expected conclusion is written into the trace.
(in-package "ACL2")
(include-book "schema")
(include-book "../w17/snapshot")
(include-book "../w17/recover")
(include-book "../w17/change")
(include-book "../w46b/change")
(include-book "../w46b/privacy")
(include-book "../w46b/cases")
; w17/route.lisp#w17-g2one
(defun tx-ref-w17-g2one ()
  (let* ((p (w17-packet :public0 :public)) (rec (w17-decision p "ES384")))
    (and (w17-public-input p rec) (g9-route p (cadr rec))
         (g9-inner-ok (cadddr rec) p (cadr rec))
         (equal (nth 5 rec) (nth 4 rec))
         (equal (nth 6 rec) '(:dispatch :public0 :v1 :public)))))
; w17/session.lisp#w17-g2two-opq
(defun tx-ref-w17-g2two-opq ()
  (let ((rec (g9-receipt *g9-sign* *g9-mixed* *g9-dir*
                         (g9-sign-fixture "ES256" t) *g9-actual*)))
    (and (w17-served :private) (w17-reply-observed t nil)
         (g9-route (car rec) (cadr rec))
         (equal (nth 5 rec) *g9-actual*)
         (equal (g9-kid :direct (cadr rec)) (nth 3 (cadr (ra-at 1 (w17-wait t nil)))))
         (equal (nth 4 (car rec)) (nth 4 (cadr (ra-at 1 (w17-wait t nil)))))
         (w17-combined nil nil)
         (equal (caddr (car rec)) :2fa)
         (equal (nth 6 rec) '(:dispatch :rx3 :v1 :sign))
         (equal (sp-required :sign) :2fa))))
; w46b/cases.lisp#rw-g2two
(defun tx-ref-rw-g2two ()
  (and (rw-service :platform) (rw-service :managed)))
; w17/route.lisp#w17-g2unknown
(defun tx-ref-w17-g2unknown ()
  (w17-mode-control :absent0 :unset))
; w17/route.lisp#w17-g2forbidden
(defun tx-ref-w17-g2forbidden ()
  (w17-mode-control :private0 :sign))
; w17/privacy.lisp#w17-g3cek-request
(defun tx-ref-w17-g3cek-request ()
  (w17-private-flow :cek-request :request))
; w17/privacy.lisp#w17-g3cek-response
(defun tx-ref-w17-g3cek-response ()
  (w17-private-flow :cek-response :success))
; w46b/privacy.lisp#fw-g3cek-request
(defun tx-ref-fw-g3cek-request ()
  (and (fw-private-flow '(:platform :cek-request) :request)
       (fw-private-flow '(:managed :cek-request) :request)))
; w46b/privacy.lisp#fw-g3cek-response
(defun tx-ref-fw-g3cek-response ()
  (and (fw-private-flow '(:platform :cek-response) :success)
       (fw-private-flow '(:managed :cek-response) :success)))
; w17/privacy.lisp#w17-g3term-request
(defun tx-ref-w17-g3term-request ()
  (w17-private-flow :term-request :request))
; w17/privacy.lisp#w17-g3term-response
(defun tx-ref-w17-g3term-response ()
  (w17-private-flow :term-response :success))
; w46b/privacy.lisp#fw-g3term-request
(defun tx-ref-fw-g3term-request ()
  (and (fw-private-flow '(:platform :term-request) :request)
       (fw-private-flow '(:managed :term-request) :request)))
; w46b/privacy.lisp#fw-g3term-response
(defun tx-ref-fw-g3term-response ()
  (and (fw-private-flow '(:platform :term-response) :success)
       (fw-private-flow '(:managed :term-response) :success)))
; w46b/cases.lisp#rw-envelope-one-success
(defun tx-ref-rw-envelope-one-success ()
  (and (rw-observed :one :success :s384 nil)
       (rw-observed :one :success :mixed nil)))
; w46b/cases.lisp#rw-envelope-one-error
(defun tx-ref-rw-envelope-one-error ()
  (and (rw-observed :one :error :s384 nil)
       (rw-observed :one :error :mixed nil)))
; w46b/cases.lisp#rw-envelope-opq-success
(defun tx-ref-rw-envelope-opq-success ()
  (and (rw-observed :opq :success :s384 nil)
       (rw-observed :opq :success :mixed nil)))
; w46b/cases.lisp#rw-envelope-opq-error
(defun tx-ref-rw-envelope-opq-error ()
  (and (rw-observed :opq :error :s384 nil)
       (rw-observed :opq :error :mixed nil)))
; w46b/cases.lisp#rw-envelope-platform-success
(defun tx-ref-rw-envelope-platform-success ()
  (and (rw-observed :platform :success :s384 nil)
       (rw-observed :platform :success :mixed nil)))
; w46b/cases.lisp#rw-envelope-platform-error
(defun tx-ref-rw-envelope-platform-error ()
  (and (rw-observed :platform :error :s384 nil)
       (rw-observed :platform :error :mixed nil)))
; w46b/cases.lisp#rw-envelope-managed-success
(defun tx-ref-rw-envelope-managed-success ()
  (and (rw-observed :managed :success :s384 nil)
       (rw-observed :managed :success :mixed nil)))
; w46b/cases.lisp#rw-envelope-managed-error
(defun tx-ref-rw-envelope-managed-error ()
  (and (rw-observed :managed :error :s384 nil)
       (rw-observed :managed :error :mixed nil)))
; w46b/cases.lisp#rw-transport
(defun tx-ref-rw-transport ()
  (let* ((m (rw-map :mixed)) (q (rw-request nil m))
         (s (list (list :send q 102) '(:tick 100)))
         (post (cons '(:transport 100 1) s)))
    (and (rb-valid t nil post) (ra-pending 1 s) (ra-closed 1 post)
         (not (ra-pending 1 post)) (equal (w17-occurrences :transport post) 1)
         (equal (w17-occurrences :deliver post) 0)
         (equal (w17-occurrences :accept post) 0))))
; w46b/cases.lisp#rw-delay-one
(defun tx-ref-rw-delay-one ()
  (rw-observed :one :success :mixed t))
; w46b/cases.lisp#rw-delay-opq
(defun tx-ref-rw-delay-opq ()
  (rw-observed :opq :success :mixed t))
; w46b/cases.lisp#rw-delay-platform
(defun tx-ref-rw-delay-platform ()
  (rw-observed :platform :success :mixed t))
; w46b/cases.lisp#rw-delay-managed
(defun tx-ref-rw-delay-managed ()
  (rw-observed :managed :success :mixed t))
; w17/account.lisp#w17-g5o
(defun tx-ref-w17-g5o ()
  (and (w17-setup :account) (w17-account-observed (w17-subject :account))))
; w17/account.lisp#w17-g5p
(defun tx-ref-w17-g5p ()
  (and (w17-setup :mass) (w17-mass-input (w17-subject :mass))))
; w17/account.lisp#w17-g5free
(defun tx-ref-w17-g5free ()
  (and (w17-setup :free) (w17-free-observed (w17-subject :free))))
; w17/account.lisp#w17-g5unlock
(defun tx-ref-w17-g5unlock ()
  (and (w17-setup :admin) (w17-admin-observed (w17-subject :admin))))
; w17/limits.lisp#w17-g5block
(defun tx-ref-w17-g5block ()
  (and (w17-setup :block) (w17-limit-result (w17-subject :block) 110)))
; w17/limits.lisp#w17-g5last
(defun tx-ref-w17-g5last ()
  (and (w17-setup :last) (w17-limit-result (w17-subject :last) 100)))
; w17/limits.lisp#w17-g5cancel
(defun tx-ref-w17-g5cancel ()
  (and (w17-setup :cancel) (w17-order (w17-subject :cancel) t)))
; w17/limits.lisp#w17-g5finish
(defun tx-ref-w17-g5finish ()
  (and (w17-setup :finish) (w17-order (w17-subject :finish) nil)))
; w17/account.lisp#w17-g5other-independent
(defun tx-ref-w17-g5other-independent ()
  (let* ((s (w17-subject :other))
         (tr '((:registration-evaluate :new0 :verified-1fa)))
         (out (oa-emission s (car tr))))
    (and (w17-setup :other) (oa-nk-valid s tr *w17-limits*)
         (equal out (oa-offer s :new0 tr)) (consp out)
         (equal (cadr out) (oa-key (oa-replacement s nil :new0)))
         (not (equal (cadr out) (oa-key s)))
         (equal (oa-count s tr) '(0 0 0 0)))))
; w46b/cases.lisp#rw-g5f
(defun tx-ref-rw-g5f ()
  (and (rw-service :platform) (rw-service :managed)
       (fw-open-ok '(:platform :success :mixed nil))
       (fw-open-ok '(:managed :success :mixed nil))))
; w46b/ceremony.lisp#fw-g5token
(defun tx-ref-fw-g5token ()
  (and (fw-token '(:platform :token)) (fw-token '(:managed :token))))
; w46b/ceremony.lisp#fw-g5expired
(defun tx-ref-fw-g5expired ()
  (and (fw-expire '(:platform :expired)) (fw-expire '(:managed :expired))))
; w17/snapshot.lisp#w17-g6a
(defun tx-ref-w17-g6a ()
  (let* ((s (w17-installed-subject :snapshot))
         (tr (w17-snapshot s)) (f (cp-joined s nil tr nil)))
    (and (w17-setup :snapshot) (w17-disclosed s 1 tr)
         (not (cp-entitled s nil tr))
         (not (cp-calls s :depwd-op tr))
         (ds-all-ready f f)
         (not (ds-check (cp-effective s :target) f))
         (not (derivable-p (cp-effective s :target) f)))))
; w17/snapshot.lisp#w17-g6b
(defun tx-ref-w17-g6b ()
  (let* ((s (w17-installed-subject :deviceview)) (tr (w17-view s))
         (before (cddr tr)) (during (cdr tr)) (a (car (nth 4 s))) (b (nth 3 s)))
    (and (w17-setup :deviceview) (w17-disclosed s 2 tr)
         (not (equal a b)) (equal (cp-key s a) (cp-key s b))
         (equal (cp-calls s :depwd-op before) '(:first))
         (equal (cp-entitled s nil before) '(:first))
         (equal (cp-entitled s nil during) '(:first))
         (equal (cp-calls s :depwd-op tr) '(:second :first))
         (equal (len (cp-entitled s nil tr)) 2)
         (member-equal :first (cp-entitled s nil tr))
         (member-equal :second (cp-entitled s nil tr))
         (equal (cp-effective-at s a :first) (cp-effective-at s b :first))
         (equal (cp-effective-at s a :second) (cp-effective-at s b :second)))))
; w17/install.lisp#w17-g7first
(defun tx-ref-w17-g7first ()
  (w17-enrol-case :enrol t))
; w46b/install.lisp#fw-g7first
(defun tx-ref-fw-g7first ()
  (and (fw-enrol-case '(:platform :g7first) t)
       (fw-enrol-case '(:managed :g7first) t)))
; w17/install.lisp#w17-g7update
(defun tx-ref-w17-g7update ()
  (w17-update-case :update t))
; w46b/install.lisp#fw-g7update
(defun tx-ref-fw-g7update ()
  (and (fw-update-case '(:platform :g7update) t)
       (fw-update-case '(:managed :g7update) t)))
; w17/recover.lisp#w17-g7recover
(defun tx-ref-w17-g7recover ()
  (w17-recover-case :recover t))
; w46b/install.lisp#fw-g7recover
(defun tx-ref-fw-g7recover ()
  (and (fw-recovery-case '(:platform :g7recover) t)
       (fw-recovery-case '(:managed :g7recover) t)))
; w17/install.lisp#w17-g7fail-first
(defun tx-ref-w17-g7fail-first ()
  (w17-enrol-case :stop-enrol nil))
; w17/install.lisp#w17-g7fail-update
(defun tx-ref-w17-g7fail-update ()
  (w17-update-case :stop-update nil))
; w17/recover.lisp#w17-g7fail-recovery
(defun tx-ref-w17-g7fail-recovery ()
  (w17-recover-case :stop-recovery nil))
; w46b/install.lisp#fw-g7fail-first
(defun tx-ref-fw-g7fail-first ()
  (and (fw-enrol-case '(:platform :g7fail-first) nil)
       (fw-enrol-case '(:managed :g7fail-first) nil)))
; w46b/install.lisp#fw-g7fail-update
(defun tx-ref-fw-g7fail-update ()
  (and (fw-update-case '(:platform :g7fail-update) nil)
       (fw-update-case '(:managed :g7fail-update) nil)))
; w46b/install.lisp#fw-g7fail-recovery
(defun tx-ref-fw-g7fail-recovery ()
  (and (fw-recovery-case '(:platform :g7fail-recovery) nil)
       (fw-recovery-case '(:managed :g7fail-recovery) nil)))
; w17/recover.lisp#w17-g7unlock
(defun tx-ref-w17-g7unlock ()
  (w17-admin-link :unlock))
; w17/contexts.lisp#w17-g8a-one-success
(defun tx-ref-w17-g8a-one-success ()
  (consp (w17-dual-case :first-ok nil :success)))
; w17/contexts.lisp#w17-g8a-one-error
(defun tx-ref-w17-g8a-one-error ()
  (consp (w17-dual-case :first-error nil :error)))
; w17/contexts.lisp#w17-g8a-opq-success
(defun tx-ref-w17-g8a-opq-success ()
  (consp (w17-dual-case :both-ok t :success)))
; w17/contexts.lisp#w17-g8a-opq-error
(defun tx-ref-w17-g8a-opq-error ()
  (consp (w17-dual-case :both-error t :error)))
; w46b/contexts.lisp#fw-g8a-success
(defun tx-ref-fw-g8a-success ()
  (and (consp (fw-dual-case '(:platform :paired-success) t :success))
       (consp (fw-dual-case '(:managed :paired-success) t :success))))
; w46b/contexts.lisp#fw-g8a-error
(defun tx-ref-fw-g8a-error ()
  (and (consp (fw-dual-case '(:platform :paired-error) t :error))
       (consp (fw-dual-case '(:managed :paired-error) t :error))))
; w17/change.lisp#w17-g8b
(defun tx-ref-w17-g8b ()
  (w17-g8-change :paired-change))
; w46b/change.lisp#fw-g8b
(defun tx-ref-fw-g8b ()
  (and (fw-g8-change '(:platform :change))
       (fw-g8-change '(:managed :change))))
; w17/route.lisp#w17-g9reject
(defun tx-ref-w17-g9reject ()
  (let* ((p (w17-packet :suite0 :public)) (rec (w17-decision p "ES256"))
         (hdr (r2ps-open-compact :jws (cadddr rec))))
    (and (w17-public-input p rec) (g9-route p (cadr rec))
         (equal (g9-selected :csk (cadr rec)) :s384)
         (equal (g9-field "alg" (cadar hdr)) "ES256")
         (not (g9-inner-ok (cadddr rec) p (cadr rec)))
         (equal (nth 5 rec) (take 3 (nth 4 rec)))
         (not (nth 6 rec)))))
(defun tx-witness (key)
  (cond
   ((member-equal key '("G2one/one")) (tx-ref-w17-g2one))
   ((member-equal key '("G2two/opq")) (tx-ref-w17-g2two-opq))
   ((member-equal key '("G2two/platform" "G2two/managed")) (tx-ref-rw-g2two))
   ((member-equal key '("G2unknown/one")) (tx-ref-w17-g2unknown))
   ((member-equal key '("G2forbidden/one")) (tx-ref-w17-g2forbidden))
   ((member-equal key '("G3cek/opq/request")) (tx-ref-w17-g3cek-request))
   ((member-equal key '("G3cek/opq/response")) (tx-ref-w17-g3cek-response))
   ((member-equal key '("G3cek/platform/request" "G3cek/managed/request")) (tx-ref-fw-g3cek-request))
   ((member-equal key '("G3cek/platform/response" "G3cek/managed/response")) (tx-ref-fw-g3cek-response))
   ((member-equal key '("G3term/opq/request")) (tx-ref-w17-g3term-request))
   ((member-equal key '("G3term/opq/response")) (tx-ref-w17-g3term-response))
   ((member-equal key '("G3term/platform/request" "G3term/managed/request")) (tx-ref-fw-g3term-request))
   ((member-equal key '("G3term/platform/response" "G3term/managed/response")) (tx-ref-fw-g3term-response))
   ((member-equal key '("G4a/one/success" "G4b/one/success" "G9envelope/one/success/s384" "G9envelope/one/success/mixed")) (tx-ref-rw-envelope-one-success))
   ((member-equal key '("G4a/one/error" "G4b/one/error" "G9envelope/one/error/s384" "G9envelope/one/error/mixed")) (tx-ref-rw-envelope-one-error))
   ((member-equal key '("G4a/opq/success" "G4b/opq/success" "G9envelope/opq/success/s384" "G9envelope/opq/success/mixed")) (tx-ref-rw-envelope-opq-success))
   ((member-equal key '("G4a/opq/error" "G4b/opq/error" "G9envelope/opq/error/s384" "G9envelope/opq/error/mixed")) (tx-ref-rw-envelope-opq-error))
   ((member-equal key '("G4a/platform/success" "G4b/platform/success" "G9envelope/platform/success/s384" "G9envelope/platform/success/mixed")) (tx-ref-rw-envelope-platform-success))
   ((member-equal key '("G4a/platform/error" "G4b/platform/error" "G9envelope/platform/error/s384" "G9envelope/platform/error/mixed")) (tx-ref-rw-envelope-platform-error))
   ((member-equal key '("G4a/managed/success" "G4b/managed/success" "G9envelope/managed/success/s384" "G9envelope/managed/success/mixed")) (tx-ref-rw-envelope-managed-success))
   ((member-equal key '("G4a/managed/error" "G4b/managed/error" "G9envelope/managed/error/s384" "G9envelope/managed/error/mixed")) (tx-ref-rw-envelope-managed-error))
   ((member-equal key '("G4transport/one")) (tx-ref-rw-transport))
   ((member-equal key '("G4expired/one")) (tx-ref-rw-delay-one))
   ((member-equal key '("G4expired/opq")) (tx-ref-rw-delay-opq))
   ((member-equal key '("G4expired/platform")) (tx-ref-rw-delay-platform))
   ((member-equal key '("G4expired/managed")) (tx-ref-rw-delay-managed))
   ((member-equal key '("G5o/opq")) (tx-ref-w17-g5o))
   ((member-equal key '("G5p/opq")) (tx-ref-w17-g5p))
   ((member-equal key '("G5free/opq")) (tx-ref-w17-g5free))
   ((member-equal key '("G5unlock/opq")) (tx-ref-w17-g5unlock))
   ((member-equal key '("G5block/opq")) (tx-ref-w17-g5block))
   ((member-equal key '("G5last/opq")) (tx-ref-w17-g5last))
   ((member-equal key '("G5cancel/opq")) (tx-ref-w17-g5cancel))
   ((member-equal key '("G5finish/opq")) (tx-ref-w17-g5finish))
   ((member-equal key '("G5other/opq/independent")) (tx-ref-w17-g5other-independent))
   ((member-equal key '("G5f/platform" "G5f/managed")) (tx-ref-rw-g5f))
   ((member-equal key '("G5token/platform" "G5token/managed")) (tx-ref-fw-g5token))
   ((member-equal key '("G5expired/platform" "G5expired/managed")) (tx-ref-fw-g5expired))
   ((member-equal key '("G6a/opq")) (tx-ref-w17-g6a))
   ((member-equal key '("G6b/opq")) (tx-ref-w17-g6b))
   ((member-equal key '("G7first/opq")) (tx-ref-w17-g7first))
   ((member-equal key '("G7first/platform" "G7first/managed")) (tx-ref-fw-g7first))
   ((member-equal key '("G7update/opq")) (tx-ref-w17-g7update))
   ((member-equal key '("G7update/platform" "G7update/managed")) (tx-ref-fw-g7update))
   ((member-equal key '("G7recover/opq")) (tx-ref-w17-g7recover))
   ((member-equal key '("G7recover/platform" "G7recover/managed")) (tx-ref-fw-g7recover))
   ((member-equal key '("G7fail/opq/first")) (tx-ref-w17-g7fail-first))
   ((member-equal key '("G7fail/opq/update")) (tx-ref-w17-g7fail-update))
   ((member-equal key '("G7fail/opq/recovery")) (tx-ref-w17-g7fail-recovery))
   ((member-equal key '("G7fail/platform/first" "G7fail/managed/first")) (tx-ref-fw-g7fail-first))
   ((member-equal key '("G7fail/platform/update" "G7fail/managed/update")) (tx-ref-fw-g7fail-update))
   ((member-equal key '("G7fail/platform/recovery" "G7fail/managed/recovery")) (tx-ref-fw-g7fail-recovery))
   ((member-equal key '("G7unlock/opq")) (tx-ref-w17-g7unlock))
   ((member-equal key '("G8a/one/success")) (tx-ref-w17-g8a-one-success))
   ((member-equal key '("G8a/one/error")) (tx-ref-w17-g8a-one-error))
   ((member-equal key '("G8a/opq/success")) (tx-ref-w17-g8a-opq-success))
   ((member-equal key '("G8a/opq/error")) (tx-ref-w17-g8a-opq-error))
   ((member-equal key '("G8a/platform/success" "G8a/managed/success")) (tx-ref-fw-g8a-success))
   ((member-equal key '("G8a/platform/error" "G8a/managed/error")) (tx-ref-fw-g8a-error))
   ((member-equal key '("G8b/opq")) (tx-ref-w17-g8b))
   ((member-equal key '("G8b/platform" "G8b/managed")) (tx-ref-fw-g8b))
   ((member-equal key '("G9reject/one")) (tx-ref-w17-g9reject))
   (t nil)))
