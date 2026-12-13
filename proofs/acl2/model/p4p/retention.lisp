; P2. Distinguish application ownership from protocol state and
; prove that changing the handoff cannot change any later handler reply.
(in-package "ACL2")
(include-book "handoff")
(include-book "../sym-c/g3-cleanup")
(include-book "../../impl/refine/rows")

(defun ph-out (r) (list (ph-clear (car r)) (cadr r)))
(local (in-theory (disable ph-clear h-field-map-p h-ledger h-pending)))
(defthm ph-process
  (equal (ph-out (h-process (ph-clear st) req now obs expected))
         (ph-out (h-process st req now obs expected)))
  :hints (("Goal" :in-theory (enable h-process))))
(defthm ph-handler
  (equal (ph-out (h-handle-as (ph-clear st) wire now obs expected))
         (ph-out (h-handle-as st wire now obs expected)))
  :hints (("Goal" :in-theory (enable h-handle-as h-process))))
(defthm ph-one
  (implies (equal (ph-clear st) (ph-clear other))
           (let ((a (h-handle-as st wire now obs expected))
                 (b (h-handle-as other wire now obs expected)))
             (and (equal (cadr a) (cadr b))
                  (equal (ph-clear (car a)) (ph-clear (car b))))))
  :hints (("Goal" :use (ph-handler (:instance ph-handler (st other)))
           :in-theory (disable ph-handler ph-out))
          (and stable-under-simplificationp
               '(:in-theory (enable ph-out))))
  :rule-classes nil)

; Each input is (wire time local-observations expected). Retain even
; diagnostics here. This equality is stronger than wire equality alone.
(defun ph-run (st xs)
  (if (atom xs) (list (ph-clear st))
    (let ((step (h-handle-as st (caar xs) (cadar xs) (caddar xs) (cadddr (car xs)))))
      (cons (cadr step) (ph-run (car step) (cdr xs))))))
(local
 (defun ph-both (a b xs)
   (if (atom xs) (list a b)
     (ph-both (car (h-handle-as a (caar xs) (cadar xs) (caddar xs) (cadddr (car xs))))
              (car (h-handle-as b (caar xs) (cadar xs) (caddar xs) (cadddr (car xs))))
              (cdr xs)))))
(defthm ph-all-future
  (implies (equal (ph-clear a) (ph-clear b)) (equal (ph-run a xs) (ph-run b xs)))
  :hints (("Goal" :induct (ph-both a b xs))
          (and stable-under-simplificationp
               '(:use ((:instance ph-one (st a) (other b) (wire (caar xs))
                                 (now (cadar xs)) (obs (caddar xs))
                                 (expected (cadddr (car xs))))))))
  :rule-classes nil)

; Selected later releases. Name the source fields separately from
; the release function. Keep both AKE roles, actual credential records,
; OPRF material and the sender signing reference. Never expose a raw
; proof history. CP also emits the matching key on failed cleanup.
(defun ph-source (st role)
  (case role
    (:db-leak (list (h-get :ctx st) (h-get :slots st) (h-get :regs st)))
    (:server (list (h-get :ctx st) (h-get :slots st)))
    (:client (list (h-get :ctx st) (h-get :regs st)))
    (:sender (list (h-get :ctx st) (h-get :ssk st) (h-get :ssk-id st)))
    (otherwise nil)))
(defun ph-releases (st sid client slot fs history erased-c erased-s at)
  (let* ((gen (h-get :gen (h-row :slots slot st)))
         (b (list sid client (h-get :ctx st) gen)))
    (list (cp-snapshot (h-get :ctx st) gen)
          (cp-late-view b fs (list :db-leak b) history)
          (cp-late-view b fs (list :long-term b :client) history)
          (cp-late-view b fs (list :long-term b :server) history)
          (g3-onefa-output :response b (list :ecdh-es b) erased-c erased-s at)
          (g3-onefa-output :request b (list :ecdh-es b) erased-c erased-s at))))
(defthm ph-projection
  (and (equal (ph-source (ph-clear st) role) (ph-source st role))
       (equal (ph-releases (ph-clear st) sid client slot fs history erased-c erased-s at)
              (ph-releases st sid client slot fs history erased-c erased-s at)))
  :hints (("Goal" :in-theory (disable cp-snapshot cp-late-view g3-onefa-output))))
(defthm ph-snapshots
  (implies (equal (ph-clear a) (ph-clear b))
           (and (equal (ph-source a role) (ph-source b role))
                (equal (ph-releases a sid client slot fs history erased-c erased-s at)
                       (ph-releases b sid client slot fs history erased-c erased-s at))))
  :hints (("Goal" :use ((:instance ph-projection (st a)) (:instance ph-projection (st b)))
           :in-theory (disable ph-projection ph-source ph-releases)))
  :rule-classes nil)

; A successful sign commits exactly a session deletion and the
; application handoff. No key field is included in this tuple.
(defun ph-args (req)
  (list (h-get :sid req) (h-get :client req)
        (wp-get "value" (h-get :data req)) (h-get :nonce req)))
(defun ph-after (st req now obs) (h-commit st req (h-sign st req now obs)))
(defthm ph-sign-exact
  (implies (eq (h-get :op (h-sign st req now obs)) :sign)
           (equal (ph-after st req now obs)
                  (h-put :dispatch (ph-args req) (h-delete :sessions (h-get :sid req) st))))
  :hints (("Goal" :in-theory (enable h-sign h-commit)))
  :rule-classes nil)
(defthm ph-sign-frame
  (let ((a (ph-after st req now obs)) (b (ph-after st other now obs2)))
    (implies (and (eq (h-get :op (h-sign st req now obs)) :sign)
                  (eq (h-get :op (h-sign st other now obs2)) :sign)
                  (equal (h-get :sid req) (h-get :sid other)))
             (and (equal (ph-clear a) (ph-clear b))
                  (equal (h-get :dispatch a) (ph-args req))
                  (equal (h-get :dispatch b) (ph-args other))
                  (implies (not (equal field :dispatch))
                           (equal (h-get field a) (h-get field b))))))
  :hints (("Goal" :use (ph-sign-exact (:instance ph-sign-exact (req other) (obs obs2)))
           :in-theory (disable ph-after ph-args)))
  :rule-classes nil)

; The application owns the handoff until consumption. The second flag
; represents destruction of any private application copy, independently
; of clearing the WSCA slot. These are external actions under L1338.
(defun ph-final (st consumed retained)
  (list (if consumed (ph-clear st) st) (and retained (h-get :dispatch st))))
(defthm ph-after-consumption
  (let ((a (ph-after st req now obs)) (b (ph-after st other now obs2)))
    (implies (and (eq (h-get :op (h-sign st req now obs)) :sign)
                  (eq (h-get :op (h-sign st other now obs2)) :sign)
                  (equal (h-get :sid req) (h-get :sid other))
                  consumed (not retained))
             (and (equal (ph-final a consumed retained) (ph-final b consumed retained))
                  (not (h-get :dispatch (car (ph-final a consumed retained)))))))
  :hints (("Goal" :use ((:instance ph-sign-frame (field nil))) :in-theory (disable ph-after)))
  :rule-classes nil)
(defthm ph-distinguishes
  (let ((a (ph-after st req now obs)) (b (ph-after st other now obs2)))
    (implies (and (eq (h-get :op (h-sign st req now obs)) :sign)
                  (eq (h-get :op (h-sign st other now obs2)) :sign)
                  (equal (h-get :sid req) (h-get :sid other))
                  (not (equal (ph-args req) (ph-args other))))
             (and (not (equal a b)) (not (equal (ph-final a t t) (ph-final b t t))))))
  :hints (("Goal" :use ((:instance ph-sign-frame (field nil))) :in-theory (disable ph-after)))
  :rule-classes nil)
