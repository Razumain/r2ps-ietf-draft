;; Combine receipt obligations across arbitrary interleavings. Metadata
;; is indexed by chronological position. It supplies the trusted map,
;; provider observations and generation number, never a model decision.
(in-package "ACL2")
(include-book "boundary")
(include-book "coverage")
(include-book "route-factor")
(include-book "local-transfer")

(defun rt-write (row)
  (not (equal (h-get :slots (h-get :post row)) (h-get :slots (h-get :pre row)))))

(defun rt-governed (row)
  (not (member-eq (h-get :op row) '(:early :deny))))

(defun rt-assumptions (row xs c clock meta)
  (let ((cfg (h-get :map meta)))
    (and (implies (r9-changed row)
                  (and (rr-clocks (h-get :now row) xs) (rx-crypto row xs c clock)
                       (rx-fresh-draws row xs) (rx-bindings row xs)))
         (implies (rt-write row)
                  (r7-represented (h-get :before row) (h-get :req row) (h-get :g meta)))
         (implies (rt-governed row) (r9-bind row cfg))
         (implies (r9-completion row)
                  (and (r9-factor-map row cfg)
                       (r9-profile-evidence row (h-get :evidence meta)))))))

(defun rt-sign (row xs)
  (let* ((req (h-get :req row)) (session (rh-session row))
         (source (rx-completion row xs)))
    (and (r9-verified row) (eq (h-get :mode req) :2fa)
         (equal (r9-sp row) :sign-handler)
         (h-session-ok (h-get :before row) req (h-get :now row))
         (r-earlier (rx-mech row) (rx-actor row) row xs)
         (not (rr-seen (r-label row) xs))
         (member-equal (list :rx source) xs)
         (r-real source) (rh-admitted (rx-sid row) session source)
         (rh-completed source)
         (rx-l1-result row xs :platform) (rx-l1-result row xs :managed))))

(defun rt-install (row g)
  (let* ((v (r7-view row g)) (q (car v)) (e (cadr v))
         (now (caddr v)) (s (cadddr v)))
    (and (g7-authorized q e now s)
         (g7-change q e now s)
         (equal (g7-write q s (g7-step q e now s)) (r7-store-view row g))
         (equal (r7-store-view row g) (r7-notice-view row g)))))

(defun rt-route (row id cfg evidence)
  (let ((seen (r9-observed row id cfg)))
    (and (implies (rt-governed row)
                  (and (consp seen)
                       (equal (g9-log (r9-p row id) cfg (h-get :wire row)
                                      (r9-inner-bytes row) seen) seen)))
         (implies (r9-completion row)
                  (nth 6 (r9-receipt row id cfg (r9-factor-items row id cfg evidence)))))))

(defun rt-post (row xs meta)
  (and (implies (r9-changed row) (rt-sign row xs))
       (implies (rt-write row) (rt-install row (h-get :g meta)))
       (implies (rc-release row) (rc-payment row))
       (implies (not (rr-enter row)) (equal (h-get :post row) (h-get :pre row)))
       (implies (eq (h-get :op row) :deny)
                (equal (h-get :post row) (h-get :before row)))
       (rt-route row (len xs) (h-get :map meta) (h-get :evidence meta))))

(local (in-theory (disable r-real r9-changed rr-clocks rx-fresh-draws rx-bindings
                            r9-completion r9-bind r9-factor-map r9-profile-evidence
                            g9-log r9-observed g7-change g7-step g7-write g7-authorized
                            r7-store-view r7-notice-view r7-view r7-represented
                            r9-verified r9-sp h-session-ok r-earlier rr-seen rh-source
                            rh-admitted rh-completed rx-l1-result r-last-state
                            r9-receipt r9-factor-items r9-p rr-enter rc-release rc-payment
                            rx-crypto r-concrete)))

(local
 (defthm rt-sign-step
   (implies (rx-good initial row xs c clock) (rt-sign row xs))
   :hints (("Goal" :use (rx-g1-transfer rr-dispatch-safe r9-g2-dispatch)
            :in-theory (e/d (rx-crypto rh-session r-concrete)
                        (r-accept-prefix sp-protected r-envelope))))
   :rule-classes nil))

(local
 (defthm rt-slot-step
   (implies (and (r-real row) (rt-write row)
                 (r7-represented (h-get :before row) (h-get :req row) g))
            (rt-install row g))
   :hints (("Goal" :use (r7-byte-install r7-table-change)
            :in-theory (enable r7-cut)))
   :rule-classes nil))

(local
 (defthm rt-complete-governed
   (implies (r9-completion row) (rt-governed row))
   :hints (("Goal" :in-theory (enable r9-completion r9-go)))
   :rule-classes nil))

(local
 (defthm rt-route-step
   (implies (and (r-real row) id
                 (implies (rt-governed row) (r9-bind row cfg))
                 (implies (r9-completion row)
                          (and (r9-factor-map row cfg) (r9-profile-evidence row evidence))))
            (rt-route row id cfg evidence))
   :hints (("Goal" :use (rt-complete-governed r9-transport-log
                         r9-complete-receipt)
            :in-theory (enable r9-go)))
   :rule-classes nil))

(defthm rt-one-receipt
  (implies (and (r-concrete initial (cons (list :rx row) xs))
                (rt-assumptions row xs c clock meta))
           (rt-post row xs meta))
  :hints (("Goal" :use (rt-sign-step re-early re-deny rc-accounted
                       (:instance rt-slot-step (g (h-get :g meta)))
                       (:instance rt-route-step (id (len xs)) (cfg (h-get :map meta))
                                   (evidence (h-get :evidence meta))))
           :in-theory (e/d (r-concrete)
                      (rt-sign rt-install rt-route rt-write rt-governed r-block))))
  :rule-classes nil)

(defun rt-good (xs c clock table)
  (if (atom xs) t
    (and (implies (eq (caar xs) :rx)
                  (rt-assumptions (cadar xs) (cdr xs) c clock (nth (len (cdr xs)) table)))
         (rt-good (cdr xs) c clock table))))

(defun rt-violation (xs table)
  (if (atom xs) nil
    (or (and (eq (caar xs) :rx)
             (not (rt-post (cadar xs) (cdr xs) (nth (len (cdr xs)) table))))
        (rt-violation (cdr xs) table))))

(defthm rt-all-receipts
  (implies (and (r-concrete initial xs) (rt-good xs c clock table))
           (not (rt-violation xs table)))
  :hints (("Goal" :induct (rt-violation xs table)
           :in-theory (e/d (r-concrete) (rt-assumptions rt-post)))
          ("Subgoal *1/2" :use ((:instance rt-one-receipt
                (row (cadar xs)) (xs (cdr xs)) (meta (nth (len (cdr xs)) table))))))
  :rule-classes nil)
