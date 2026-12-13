; P2, GOALS 724 and 1338. Relate the handoff proof to actual receipts.
(in-package "ACL2")
(include-book "retention")
(include-book "../w510/view")

; Private requests in this branch have no unrelated reservation to sweep.
; Compare the same session, replay label, timestamp and decision time.
(defun ph-receipt (row)
  (let ((req (h-get :req row)))
    (and (r-real row) (eq (h-get :op row) :sign)
         (equal (h-get :svc req) "private")
         (not (h-pending (h-get :pre row) req)))))
(defun ph-matched (a b)
  (let ((x (h-get :req a)) (y (h-get :req b)))
    (and (ph-receipt a) (ph-receipt b)
         (equal (h-get :pre a) (h-get :pre b))
         (equal (h-get :now a) (h-get :now b))
         (equal (h-get :sid x) (h-get :sid y))
         (equal (h-get :client x) (h-get :client y))
         (equal (h-get :nonce x) (h-get :nonce y))
         (equal (h-get :iat x) (h-get :iat y)))))

(local (in-theory (disable ph-clear ph-after ph-args h-pending h-refuse h-deny)))
(local
 (defthm ph-private
   (implies (and (eq (h-get :op (h-decide st req now obs nil)) :sign)
                 (equal (h-get :svc req) "private"))
            (equal (h-decide st req now obs nil) (h-sign st req now obs)))
   :hints (("Goal" :in-theory (enable h-decide h-exchange h-refuse h-deny)))
   :rule-classes nil))

(defthm ph-real-state
  (let* ((req (h-get :req row)) (st (h-get :pre row)) (now (h-get :now row))
         (s (h-insert st req now)) (obs (h-get :obs row)) (post (h-get :post row)))
    (implies (ph-receipt row)
             (and (equal (h-get :before row) s)
                  (equal (h-get :plan row) (h-sign s req now obs))
                  (eq (h-get :op (h-sign s req now obs)) :sign)
                  (equal post (ph-after s req now obs))
                  (equal post (h-put :dispatch (ph-args req)
                                     (h-delete :sessions (h-get :sid req) s))))))
  :hints (("Goal" :use (r-real-projections r-real-commit
                         (:instance h-no-expiry-no-other-effect
                           (st (h-get :pre row)) (req (h-get :req row)) (now (h-get :now row)))
                         (:instance ph-private (st (h-get :before row)) (req (h-get :req row))
                                    (now (h-get :now row)) (obs (h-get :obs row)))
                         (:instance ph-sign-exact (st (h-get :before row)) (req (h-get :req row))
                                    (now (h-get :now row)) (obs (h-get :obs row))))
           :in-theory (enable ph-after)))
  :rule-classes nil)

(defthm ph-real-pair
  (let ((s (h-get :post a)) (z (h-get :post b)))
    (implies (ph-matched a b)
             (and (equal (ph-clear s) (ph-clear z))
                  (equal (h-get :dispatch s) (ph-args (h-get :req a)))
                  (equal (h-get :dispatch z) (ph-args (h-get :req b)))
                  (implies (not (equal key :dispatch)) (equal (h-get key s) (h-get key z))))))
  :hints (("Goal" :use ((:instance ph-real-state (row a)) (:instance ph-real-state (row b)))
           :in-theory (e/d (h-insert h-replay-key) (ph-receipt))))
  :rule-classes nil)

; Compare W5.10a's projected data-independence with actual handler
; retention. No claim that the one-shot L3 server and the reusable
; policy service have identical request lifecycles.
(defun ph-policy-call (q g session row)
  (let ((r (h-get :req row)))
    (j-call q g session (wp-get "value" (h-get :data r))
            (h-get :nonce r) (h-get :iat r) t)))
(defthm ph-handoff-refinement
  (let* ((s (h-get :post a)) (z (h-get :post b)) (now (h-get :now a))
         (x (ph-policy-call q g session a)) (y (ph-policy-call q g session b)))
    (implies (ph-matched a b)
             (and (equal (j-next q x now db) (j-next q y now db))
                  (equal (ph-clear s) (ph-clear z))
                  (equal (ph-run s xs) (ph-run z xs))
                  (equal (ph-source s role) (ph-source z role))
                  (equal (ph-releases s sid client slot fs history ec es at)
                         (ph-releases z sid client slot fs history ec es at))
                  (implies (and consumed (not retained))
                           (equal (ph-final s consumed retained) (ph-final z consumed retained))))))
  :hints (("Goal" :use ((:instance ph-real-pair (key nil))
                         (:instance ph-all-future (a (h-get :post a)) (b (h-get :post b)))
                         (:instance ph-snapshots (a (h-get :post a)) (b (h-get :post b))
                                    (erased-c ec) (erased-s es)))
           :in-theory (disable j-next j-call ph-receipt ph-source ph-releases ph-run)))
  :rule-classes nil)
