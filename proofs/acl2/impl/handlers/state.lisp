;; One context per state. History maps never contain a CEK, private
;; continuation, KE2 state or old credential. Versions are local to the
;; configuration. Slot keys are (client mechanism).
(in-package "ACL2")
(include-book "base")
(include-book "std/typed-lists/unsigned-byte-listp" :dir :system)

(defun h-field-map-p (st)
  (declare (xargs :guard t))
  (and (alistp (h-get :regs st))
       (alistp (h-get :slots st))
       (alistp (h-get :sessions st))
       (alistp (h-get :runs st))
       (alistp (h-get :replay st))
       (alistp (h-get :challenges st))
       (alistp (h-get :policy st))
       (alistp (h-get :used-ids st))
       (alistp (h-get :used-runs st))
       (alistp (h-get :used-gens st))
       (alistp (h-get :spent st))
       (alistp (h-get :grants st))))

(defund h-state-p (st)
  (declare (xargs :guard t))
  (and (alistp st) (stringp (h-get :ctx st))
       (natp (h-get :version st)) (natp (h-get :window st))
       (natp (h-get :skew st)) (posp (h-get :ttl st))
       (h-field-map-p st)))

(defthm h-state-implies-map
  (implies (h-state-p st) (alistp st))
  :hints (("Goal" :in-theory (enable h-state-p))))

(defun h-table (field)
  (declare (xargs :guard t))
  (member-eq field '(:regs :slots :sessions :runs :replay :challenges :policy
                     :used-ids :used-runs :used-gens :spent :grants)))

(defthm h-state-put
  (implies (and (h-state-p st)
                (or (and (h-table name) (alistp value))
                    (equal name :install) (equal name :dispatch)))
           (h-state-p (h-put name value st)))
  :hints (("Goal" :in-theory (enable h-state-p))))

(defthm h-state-store
  (implies (and (h-state-p st) (h-table name))
           (h-state-p (h-store name key value st)))
  :hints (("Goal" :in-theory (enable h-store))))

(defund h-delete (field key st)
  (declare (xargs :guard t))
  (h-put field (h-drop key (h-get field st)) st))

(defthm h-state-delete
  (implies (and (h-state-p st) (h-table name))
           (h-state-p (h-delete name key st)))
  :hints (("Goal" :in-theory (enable h-delete))))

(defthm h-deleted
  (implies (alistp (h-get field st))
           (equal (h-row field key (h-delete field key st)) nil))
  :hints (("Goal" :in-theory (enable h-delete h-row))))

(defun h-slot-id (client mech)
  (declare (xargs :guard t))
  (list client mech))

(defun h-run-id (client mech svc)
  (declare (xargs :guard t))
  (list client mech svc))

(defun h-generation (g)
  (declare (xargs :guard t))
  (and (equal (len g) 32) (unsigned-byte-listp 8 g)))

(defun h-slot (generation record)
  (declare (xargs :guard t))
  (list (cons :status :active) (cons :gen generation) (cons :record record)))

(defun h-registration (csk-id csk cak-id cak)
  (declare (xargs :guard t))
  (list (cons :active t) (cons :csk-id csk-id) (cons :csk csk)
        (cons :cak-id cak-id) (cons :cak cak)))

;; Draws and policy observations are supplied locally. No wire field
;; selects a verdict. Each result is bound to the exact invocation bytes.
(defund h-evidence (wire now kind id fields)
  (declare (xargs :guard t))
  (h-put :wire wire (h-put :now now (h-put :kind kind (h-put :id id
    (h-put :provider-version 1 fields))))))

(defund h-observe (client mode sid iv ephemeral provider)
  (declare (xargs :guard t))
  (list (cons :client client) (cons :mode mode) (cons :sid sid)
        (cons :iv iv) (cons :ephemeral ephemeral) (cons :provider provider)
        (cons :allow t) (cons :admit t) (cons :compliance-ok t)))

;; Only create, issue or prove a grant in the trusted deployment. This
;; function records its scope and deadline for a commit-time lookup.
(defund h-grant (st token client mech gen kind expiry)
  (declare (xargs :guard t))
  (h-store :grants token (list (h-get :ctx st) client mech gen kind expiry) st))

(defund h-replay-key (st req)
  (declare (xargs :guard t))
  (list (h-get :ctx st) (h-get :client req) (h-get :nonce req)))

(defun h-prune (now rows)
  (declare (xargs :guard t))
  (if (atom rows) nil
    (if (and (consp (car rows)) (natp (cdar rows))
             (<= (nfix now) (cdar rows)))
        (cons (car rows) (h-prune now (cdr rows)))
      (h-prune now (cdr rows)))))

(defthm h-prune-map (alistp (h-prune now rows)))

(defund h-replay-error (st req now)
  (declare (xargs :guard t))
  (let ((iat (h-get :iat req))
        (until (h-row :replay (h-replay-key st req) st)))
    (cond ((not (and (natp now) (integerp iat)
                     (<= (- now (nfix (h-get :window st))) iat)
                     (<= iat (+ now (nfix (h-get :skew st)))))) :freshness)
          ((and (natp until) (<= now until)) :replay)
          (t nil))))

(defund h-insert (st req now)
  (declare (xargs :guard t))
  (h-put :replay
         (h-put (h-replay-key st req)
                (+ (ifix (h-get :iat req)) (nfix (h-get :window st)))
                (h-prune now (h-get :replay st))) st))

(defthm h-state-insert
  (implies (h-state-p st) (h-state-p (h-insert st req now)))
  :hints (("Goal" :in-theory (enable h-insert))))

(defthm h-insert-only
  (implies (not (equal key :replay))
           (equal (h-get key (h-insert st req now)) (h-get key st)))
  :hints (("Goal" :in-theory (enable h-insert))))

(defthm h-duplicate-in-window
  (implies (not (h-replay-error st req now))
           (equal (h-replay-error (h-insert st req now) req now) :replay))
  :hints (("Goal" :in-theory (enable h-replay-error h-insert h-row h-replay-key)))
  :rule-classes nil)
