;; Connect the projected finalize and challenge to the actual issuing
;; run of this session. Do not assume the session id or terminal match.
(in-package "ACL2")
(include-book "spine")

(defun uf-args (row) (h-get :args (h-get :plan row)))
(defun uf-terminal (row) (h-get :terminal (uf-args row)))
(defun uf-challenge (row) (h-get :challenge (uf-args row)))

(local
 (defthm uf-access
   (implies (alistp data)
            (equal (h-get k (cons (cons name val) data))
                   (if (equal k name) val (h-get k data))))
   :hints (("Goal" :in-theory (enable h-get h-map)))))

(local
 (defthm uf-components
   (let ((args (list (cons :session s) (cons :ledger l) (cons :terminal x))))
     (and (equal (h-get :client (h-session st req now run key)) (h-get :client req))
          (equal (h-get :mech (h-session st req now run key)) (h-get :mech req))
          (equal (h-get :challenge (h-run-data st req now p))
                 (and (not (h-opaque req)) (h-get :challenge p)))
          (equal (h-get :session args) s) (equal (h-get :terminal args) x)
          (not (h-get :session (list (cons :ledger l) (cons :terminal x))))
          (not (h-get :session nil)) (not (h-get :op nil))))
   :hints (("Goal" :in-theory (e/d (h-session h-run-data) (h-login h-opaque h-get h-update h-active-slot h-registered h-current-id wp-get))))))

(local
 (defun uf-binding (req plan)
   (let* ((a (h-get :args plan)) (s (h-get :session a)))
     (implies s (and (equal (h-get :client s) (h-get :client req))
                     (equal (h-get :mech s) (h-get :mech req))
                     (or (h-opaque req) (eq (h-get :terminal a) :consumed)))))))

(local
 (defthm uf-admission
   (implies (or (h-opaque req) (eq terminal :consumed))
            (uf-binding req (h-admission st req now obs run key ledger terminal pdata)))
   :hints (("Goal" :in-theory (enable h-admission)))))

(local (defthm uf-stop
         (and (uf-binding req (h-stop ledger terminal))
              (uf-binding req (h-deny why)) (uf-binding req (h-refuse)))))

(local (in-theory (disable (:executable-counterpart h-stop) (:executable-counterpart h-refuse)
                            uf-binding h-deny h-refuse h-stop h-pending h-active-slot
                            h-provider h-allowed h-admission h-explicit-bool h-pdata h-ledger)))

(local
 (defthm uf-decision
   (implies (and (h-login req) (h-final req))
            (uf-binding req (h-decide st req now obs nil)))
   :hints (("Goal" :in-theory (e/d (h-decide h-exchange h-ke3 h-assertion h-login)
                (h-live-ceremony h-assertion-ok h-fido-key h-opaque
                 ci-a-public ci-point-bytes h-quoted-b64))))))

(defthm uf-admitted
  (implies (and (r-real row) (rh-admitted sid session row)
                (equal (h-get :mech session) "fido2"))
           (and (eq (h-get :op row) :finish)
                (h-login (h-get :req row))
                (equal (h-get :client (h-get :req row)) (h-get :client session))
                (equal (h-get :mech (h-get :req row)) "fido2")
                (eq (uf-terminal row) :consumed)))
  :hints (("Goal" :use (rh-completion r-real-projections
                (:instance uf-decision (st (h-get :before row))
                    (req (h-get :req row)) (now (h-get :now row)) (obs (h-get :obs row))))
            :in-theory (e/d (rh-created rh-completed rh-factor uf-binding h-opaque)
                       (h-current h-live-ceremony h-assertion-ok h-login h-final h-decide))))
  :rule-classes nil)

(local
 (defthm uf-issue-field
   (let ((decision (h-decide st req now obs nil)))
     (implies (and (h-login req) (not (h-final req)) (not (h-opaque req))
                   (eq (h-get :op decision) :start))
              (consp (h-get :challenge (h-get :args decision)))))
   :hints (("Goal" :in-theory (e/d (h-decide h-exchange h-login h-start h-new-run
                          h-first-result h-first-ok h-challenge-p h-nonempty-bytes h-refuse h-deny)
                         (h-opaque h-run-data h-authority-error h-current-id h-final))))
   :rule-classes nil))

(defthm uf-issue
  (implies (and (r-real first) (eq (h-get :op first) :start)
                (h-login (h-get :req first)) (equal (h-get :mech (h-get :req first)) "fido2")
                (equal (h-get :phase (h-get :req first)) "challenge"))
           (consp (uf-challenge first)))
  :hints (("Goal" :use ((:instance r-real-projections (row first))
                         (:instance uf-issue-field (st (h-get :before first))
                           (req (h-get :req first)) (now (h-get :now first))
                           (obs (h-get :obs first))))
           :in-theory (enable h-final h-opaque)))
  :rule-classes nil)
