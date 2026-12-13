; GOALS 747. Optional origin bridge. The caller supplies independent
; C1/C2 evidence for an earlier server computation in the same schedule.
; This does not claim that every acceptance supplies such a computation.
(in-package "ACL2")
(include-book "client-id")
(include-book "../../impl/refine/l1ext/transfer")
(include-book "../../impl/refine/rows")

; A separate trusted namespace supplies the four server inputs. The row
; and response are computed, never supplied by the accepting client.
(defund cp-server (args)
  (r-step (car args) (cadr args) (caddr args) (cadddr args)))
(defthm cp-real-row
  (r-real (cp-server args))
  :hints (("Goal" :in-theory (enable cp-server))))

(local (in-theory (disable cp-scheduled cp-project cp-synced cp-log cp-history
                           cp-flight cp-progress cp-receive cp-entry cp-pos
                           ra-at-preserved rx-peer-result rx-local-result
                           rx-match ra-same-request cp-accept)))
(local (defthm cp-origin
  (let* ((x (cp-delivery f reply now)) (row (cp-server args)))
    (implies (and x (r-enter (h-get :pre row) (h-get :req row) (h-get :now row))
                  (stringp (h-get :reply row))
                  (r4-scope row x) (r4-c2 row x) (r4-c1 row x))
             (and (equal (rx-server-answer row) (rx-delivered x))
                  (equal (r4-protected (h-get :reply row)) (r4-protected reply))
                  (equal (r2ps-jws-signing-input (r4-server-inner row))
                         (r2ps-jws-signing-input (h-get :inner x)))
                  (implies (rx-request-binding row x)
                           (equal (h-get :wire row) (nth 5 (cp-query f)))))))
  :hints (("Goal" :use ((:instance rx-agreement (kind (car f)) (n (cadr f))
                                   (prior (caddr f)) (limit (cadddr f)) (row (cp-server args)))
                         (:instance r4-c2-octets (row (cp-server args))
                                    (x (cp-delivery f reply now)))
                         (:instance rx-accepted-shape (kind (car f)) (n (cadr f))
                                   (prior (caddr f)) (limit (cadddr f))) cp-concrete)
           :in-theory (enable cp-delivery r4-server rx-request-binding)))
  :rule-classes nil))

; Compare the selected server reply with the client acceptance and
; recover the posted request wire at the actual earlier send position
; only under the separate request-binding predicate.
(defthm cp-linked-accept
  (let* ((s (cp-project owner xs)) (tr (cp-log s)) (f (cp-flight s))
         (x (cp-delivery f reply (ra-now tr)))
         (y (ra-at j xs)) (row (cp-server (cdr y)))
         (post (cp-history-of owner (cons (list owner :deliver route reply) xs)))
         (e (ra-at (+ 1 (len tr)) post)))
    (implies (and (cp-scheduled owner cfg xs)
                  f (cp-native f reply (ra-now tr))
                  y (equal (car y) server) (not (equal owner server))
                  (r-enter (h-get :pre row) (h-get :req row) (h-get :now row))
                  (stringp (h-get :reply row))
                  (r4-scope row x) (r4-c2 row x) (r4-c1 row x))
             (and (< j (len xs))
                  (eq (car e) :accept) (equal (cadr e) (len tr))
                  (equal (caddr e) (cp-pos f))
                  (equal (cadddr e) (rx-server-answer row))
                  (equal (r4-protected (h-get :reply row)) (r4-protected reply))
                  (equal (r2ps-jws-signing-input (r4-server-inner row))
                         (r2ps-jws-signing-input (h-get :inner x)))
                  (implies (rx-request-binding row x)
                           (equal (h-get :wire row)
                                  (nth 5 (cadr (ra-at (caddr e) tr))))))))
  :hints (("Goal"
           :use (cp-history
                 (:instance cp-received (s (cp-project owner xs)))
                 (:instance ra-at-index (i j) (tr xs))
                 (:instance cp-origin (args (cdr (ra-at j xs)))
                            (f (cp-flight (cp-project owner xs)))
                            (now (ra-now (cp-log (cp-project owner xs))))))
           :expand ((cp-project owner (cons (list owner :deliver route reply) xs)))
           :in-theory (enable cp-progress cp-synced cp-entry)))
  :rule-classes nil)
