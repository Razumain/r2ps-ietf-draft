; W7.4. Detect changes from concrete pre/post generation observations.
; A fresh OPAQUE installation supplies a zero-counter base for G5o.
(in-package "ACL2")
(include-book "install-transfer")
(include-book "ledger-transfer")

(local (in-theory (disable h-pending h-current-id h-active-slot h-ledger)))

(local
 (defthm r7-frame
   (implies (r-real row)
            (equal (h-get :slots (h-get :before row))
                   (h-get :slots (h-get :pre row))))
   :hints (("Goal" :use (r-real-projections
                         (:instance h-stage-frame (name :slots)
                           (st (h-get :pre row)) (req (h-get :req row))
                           (now (h-get :now row))))
            :in-theory (enable h-insert)))))

(local
 (defthm r7-slot-generation
   (equal (h-get :gen (h-slot gen value)) gen)
   :hints (("Goal" :in-theory (enable h-slot h-get h-map)))))

(defthm r7-generation-step
  (let* ((req (h-get :req row)) (pre (h-get :pre row)) (post (h-get :post row))
         (gen (h-get :gen (h-active-slot post req))))
    (implies (r7-event row)
             (and (h-generation gen)
                  (not (equal gen (h-get :gen (h-active-slot pre req))))
                  (equal (nth 2 (h-get :install post)) (h-get :gen (h-active-slot pre req)))
                  (equal (nth 3 (h-get :install post)) gen)
                  (equal (h-ledger post req) (h-zero)))))
  :hints (("Goal" :use (r7-postconditions r7-frame)
           :in-theory (e/d (r7-event h-active-slot h-row h-ledger)
                           (r7-frame h-slot))))
  :rule-classes nil)

(defthm r7-change-iff
  (implies (r-real row)
           (iff (r7-event row)
                (not (equal (h-get :slots (h-get :post row))
                            (h-get :slots (h-get :pre row))))))
  :hints (("Goal" :use (r7-table-change r7-generation-step)
           :in-theory (enable h-active-slot h-row)))
  :rule-classes nil)

; No assumption of the projected G5o ledger. A newly committed slot
; starts at the initial ledger. The caller supplies the seed namespace.
(defthm r7-fresh-ledger
  (let* ((req (h-get :req row)) (post (h-get :post row))
         (slot (h-current-id req)) (gen (h-get :gen (h-active-slot post req)))
         (s (list seed (h-get :ctx post) slot gen (+ 1 g) (list :record-ref slot gen)))
         (p (h-get :params post)))
    (implies (and (r7-cut row g) (h-opaque req) (h-account-params p))
             (r5-linked s nil p (h-ledger post req))))
  :hints (("Goal" :use r7-generation-step :in-theory (enable r7-cut)))
  :rule-classes nil)
