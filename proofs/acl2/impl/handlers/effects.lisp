;; Rejection, transmission failure and independent committed effects.
(in-package "ACL2")
(include-book "total")

(defthm h-op-of-plan
  (equal (h-get :op (h-plan op args body)) op)
  :hints (("Goal" :in-theory (enable h-get h-map))))

(defthm h-args-of-plan
  (equal (h-get :args (h-plan op args body)) args)
  :hints (("Goal" :in-theory (enable h-get h-map))))

(defthm h-body-of-plan
  (equal (h-get :body (h-plan op args body)) body)
  :hints (("Goal" :in-theory (enable h-get h-map))))

(in-theory (disable h-plan))

(defthm h-reject-before-s1
  (let ((req (h-read st wire now obs)))
    (implies (or (not (h-state-p st)) (not (natp now)) (not (consp req))
                 (h-replay-error st req now))
             (equal (car (h-handle-as st wire now obs expected)) st)))
  :hints (("Goal" :in-theory (enable h-handle-as)))
  :rule-classes nil)

;; The post-state has no dependency on T, even for an abandoned reply.
(defthm h-post-s1
  (let* ((req (h-read st wire now obs)) (pre (h-stage st req now))
         (plan (h-decide pre req now obs expected)))
    (implies (and (h-state-p st) (natp now) (consp req) (not (h-replay-error st req now)))
             (equal (h-handle-as st wire now obs expected)
                    (list (h-commit pre req plan) (h-reply st req now obs plan)))))
  :hints (("Goal" :in-theory (enable h-handle-as h-process)))
  :rule-classes nil)

(defthm h-refused-commit
  (implies (equal (h-get :op plan) :deny)
           (equal (h-commit st req plan) st))
  :hints (("Goal" :in-theory (enable h-commit))))

(defthm h-s2-or-s3-refusal
  (implies (or (h-authority-error st req now (if (eq expected :error) nil expected))
               (eq expected :error) (not (h-allowed st req obs)))
           (equal (h-commit st req (h-decide st req now obs expected)) st))
  :hints (("Goal" :in-theory (enable h-decide))))

(defthm h-reject-after-s1
  (let* ((req (h-read st wire now obs)) (pre (h-stage st req now)))
    (implies (and (h-state-p st) (natp now) (consp req)
                  (not (h-replay-error st req now))
                  (or (h-authority-error pre req now (if (eq expected :error) nil expected))
                      (eq expected :error) (not (h-allowed pre req obs))))
             (equal (car (h-handle-as st wire now obs expected)) pre)))
  :hints (("Goal" :in-theory (enable h-handle-as h-process h-decide)))
  :rule-classes nil)

(defthm h-no-expiry-no-other-effect
  (let ((end (h-get :expires (h-pending st req))))
    (implies (or (not (h-pending st req)) (h-future now end))
             (equal (h-stage st req now) (h-insert st req now))))
  :hints (("Goal" :in-theory (enable h-stage h-expire h-row)))
  :rule-classes nil)

(defthm h-stage-frame
  (implies (member-eq name '(:slots :grants :spent :regs :install :dispatch
                             :used-gens :used-ids :used-runs :replay))
           (equal (h-get name (h-stage st req now))
                  (h-get name (h-insert st req now))))
  :hints (("Goal" :in-theory (enable h-stage h-expire h-finish h-delete)))
  :rule-classes nil)

(defthm h-late-effects-retain-replay
  (equal (h-get :replay (h-commit st req plan)) (h-get :replay st))
  :hints (("Goal" :in-theory (enable h-commit h-save h-finish h-swap h-evict h-delete))))

(defthm h-run-reserved
  (let ((post (h-save st req run)))
    (and (equal (h-pending post req) run)
         (equal (h-row :used-runs (h-get :id run) post) t)
         (implies (h-get :ledger run)
                  (equal (h-row :policy (h-current-id req) post) (h-get :ledger run)))
         (implies (h-get :new-gen run)
                  (equal (h-row :used-gens (h-get :new-gen run) post) t))))
  :hints (("Goal" :in-theory (enable h-save)))
  :rule-classes nil)

(defthm h-settled
  (let* ((post (h-finish st req args)) (id (h-get :id (h-pending st req))))
    (and (implies (alistp (h-get :runs st)) (not (h-pending post req)))
         (implies (h-get :ledger args)
                  (equal (h-row :policy (h-current-id req) post) (h-get :ledger args)))
         (implies (h-get :terminal args)
                  (equal (h-get :status (h-row :challenges id post))
                         (h-get :terminal args)))
         (implies (and (alistp (h-get :sessions st)) (not (h-get :session args)) (h-update req))
                  (not (h-row :sessions (h-get :sid req) post)))
         (implies (and (not (h-get :session args)) (not (h-update req)))
                  (equal (h-get :sessions post) (h-get :sessions st)))))
  :hints (("Goal" :in-theory (enable h-finish h-delete h-row)))
  :rule-classes nil)
