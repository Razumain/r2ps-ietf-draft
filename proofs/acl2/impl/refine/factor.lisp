;; G1b from actual byte history, independent of FI/SP clock embedding.
(in-package "ACL2")
(include-book "history")

(defund rh-factor (st req now obs)
  (let* ((run (h-pending st req)) (opaque (h-opaque req))
         (p (h-provider req now obs (if opaque :ke3 :assertion))))
    (and (h-login req) (h-final req)
         (h-current st req run now)
         (h-admit (h-active-slot st req) obs)
         (equal (h-get :id p) (h-get :id run)) (eq (h-get :valid p) t)
         (if opaque
             (and (equal (h-get :ledger run) (h-ledger st req))
                  (h-account :success (h-ledger st req) (h-get :params st)))
           (and (h-live-ceremony st now run p) (eq (h-get :token-ok p) t)
                (equal (h-get :token run) (wp-get "token" (h-pdata req)))
                (h-assertion-ok st req p (wp-get "assertion" (h-pdata req))))))))

(defund rh-opens (d)
  (and (eq (h-get :op d) :finish) (h-get :session (h-get :args d))))

(local
 (defthm rh-stop-closed
   (not (rh-opens (h-stop ledger terminal)))
   :hints (("Goal" :in-theory (enable rh-opens h-plan h-get h-map)))))

(local
 (defthm rh-admit-current
   (implies (rh-opens (h-admission st req now obs run key ledger terminal pdata))
            (and (h-current st req run now) (h-admit (h-active-slot st req) obs)))
   :hints (("Goal" :in-theory (e/d (h-admission h-admission-p) (h-stop))))))

(local (in-theory (disable h-pending h-login h-opaque h-final h-active-slot
                            h-ledger h-pdata h-stop h-explicit-bool)))

(local
 (defthm rh-ke3
   (implies (and (h-login req) (h-opaque req) (h-final req)
                 (rh-opens (h-ke3 st req now obs)))
            (rh-factor st req now obs))
   :hints (("Goal" :in-theory (enable h-ke3 rh-factor)
            :use ((:instance rh-admit-current
             (run (h-pending st req)) (terminal nil) (pdata "null")
             (ledger (h-account :success (h-ledger st req) (h-get :params st)))
             (key (ci-d-opaque-exec :s384 (h-get :secret (h-provider req now obs :ke3))
                      (ci-bytes (wp-binary (h-get :nonce req)))
                      (ci-bytes (h-get :ctx st)) (ci-bytes (h-get :client req))
                      (ci-bytes (h-get :sid (h-pending st req)))))))))
   :rule-classes nil))

(local
 (defthm rh-verified-ceremony
   (implies (and (h-live-ceremony st now run p) (h-assertion-ok st req p a))
            (and (equal (h-get :id p) (h-get :id run)) (eq (h-get :valid p) t)))
   :hints (("Goal" :in-theory (enable h-live-ceremony h-assertion-ok)))
   :rule-classes nil))

(local
 (defthm rh-challenge
   (equal (h-challenge matched valid)
          (cond ((not (eq matched t)) :live) ((eq valid t) :consumed) (t :failed)))
   :hints (("Goal" :use h-challenge-decision))))

(local
 (defthm rh-assertion
   (implies (and (h-login req) (not (h-opaque req)) (h-final req)
                 (rh-opens (h-assertion st req now obs)))
            (rh-factor st req now obs))
   :hints (("Goal" :in-theory (e/d (h-assertion rh-factor)
                                    (ci-point-bytes ci-a-public h-quoted-b64))
            :use ((:instance rh-verified-ceremony (run (h-pending st req))
                        (p (h-provider req now obs :assertion))
                        (a (wp-get "assertion" (h-pdata req))))
                  (:instance rh-admit-current
                     (run (h-pending st req)) (ledger nil) (terminal :consumed)
                     (key (h-fido-key st req (h-pending st req)
                            (h-provider req now obs :assertion)
                            (wp-get "assertion" (h-pdata req))))
                     (pdata (concatenate 'string "{\"server_epub\":"
                              (h-quoted-b64 (ci-point-bytes :s384 (ci-a-public :s384
                                  (h-get :server-scalar (h-provider req now obs :assertion)))))
                              "}"))))))
   :rule-classes nil))

(local
 (defthm rh-no-session
   (not (h-get :session (list (cons :ledger l) (cons :terminal term))))
   :hints (("Goal" :in-theory (enable h-get h-map)))))

(local
 (defthm rh-other
   (and (not (rh-opens (h-start st req now obs)))
        (not (rh-opens (h-installation st req now obs)))
        (not (rh-opens (h-sign st req now obs)))
        (not (rh-opens (h-deny why))))
   :hints (("Goal" :in-theory (e/d (rh-opens h-start h-installation h-sign h-stop)
                                      (h-plan))))))

(defthm rh-decision
  (implies (rh-opens (h-decide st req now obs nil))
           (rh-factor st req now obs))
  :hints (("Goal" :in-theory (e/d (h-decide h-exchange) (h-deny))
           :use (rh-ke3 rh-assertion)))
  :rule-classes nil)

(defund rh-completed (row)
  (rh-factor (h-get :before row) (h-get :req row) (h-get :now row) (h-get :obs row)))

(defthm rh-completion
  (implies (and (r-real row) (rh-admitted sid session row))
           (rh-completed row))
  :hints (("Goal" :use (r-real-projections
                       (:instance rh-decision (st (h-get :before row))
                         (req (h-get :req row)) (now (h-get :now row))
                         (obs (h-get :obs row))))
          :in-theory (enable rh-completed rh-created rh-opens)))
  :rule-classes nil)

(local
 (defthm rh-private-stage
   (implies (equal (h-get :svc req) "private")
            (equal (h-get :sessions (h-stage st req now)) (h-get :sessions st)))
   :hints (("Goal" :in-theory (enable h-stage h-expire h-finish h-delete)))
   :rule-classes nil))

(defund rh-session (row)
  (h-row :sessions (h-get :sid (h-get :req row)) (h-get :pre row)))

(defthm rh-dispatch-session
  (let* ((req (h-get :req row)) (sid (h-get :sid req)) (s (rh-session row)))
    (implies (and (r-real row) (r9-changed row))
             (and (equal (h-get :phase s) :first)
                  (equal (h-get :task s) "sign")
                  (equal (h-get :client s) (h-get :client req))
                  (member-equal (cons sid s) (h-get :sessions (h-get :pre row))))))
  :hints (("Goal" :use (r9-g2-dispatch r-real-projections r9-dispatch-go
                         (:instance rh-private-stage (st (h-get :pre row))
                           (req (h-get :req row)) (now (h-get :now row)))
                         (:instance rh-lookup (field :sessions) (st (h-get :pre row))
                           (k (h-get :sid (h-get :req row)))))
           :in-theory (e/d (h-session-ok h-row rh-session) (h-registered))))
  :rule-classes nil)

(defthm rh-byte-g1b
  (let* ((sid (h-get :sid (h-get :req row))) (session (rh-session row))
         (source (rh-source sid session xs)))
    (implies (and (r-concrete initial (cons (list :rx row) xs)) (r9-changed row))
             (and (member-equal (list :rx source) xs)
                  (r-real source) (rh-admitted sid session source)
                  (rh-completed source))))
  :hints (("Goal" :use (rh-dispatch-session
                  (:instance rh-history (sid (h-get :sid (h-get :req row)))
                    (session (rh-session row)))
                  (:instance rh-completion (sid (h-get :sid (h-get :req row)))
                    (session (rh-session row))
                    (row (rh-source (h-get :sid (h-get :req row)) (rh-session row) xs))))
           :in-theory (disable r-last-state rh-admitted rh-source r9-changed)))
  :rule-classes nil)
