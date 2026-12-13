; W7.4. Compare the L1 write with independent store and notification
; observations from the real handler, including on transmission failure.
(in-package "ACL2")
(include-book "install-view")

(local (in-theory (disable h-pending h-active-slot h-current-id h-update
                           g7-write g7-change g7-observed-write g7-work
                           g7-token g7-authority g7-spent r7-record)))

; Extract actual bytes/terms from the slot and the :install notice
; separately. Only the logical numbering of this generation is supplied.
(defund r7-store-view (row g)
  (let* ((req (h-get :req row)) (q (r7-target (h-get :before row) req))
         (slot (h-row :slots (h-current-id req) (h-get :post row))))
    (list q g (+ 1 g) (r7-record q (+ 1 g) (h-get :gen slot) (h-get :record slot)))))

(defund r7-notice-view (row g)
  (let* ((req (h-get :req row)) (q (r7-target (h-get :before row) req))
         (event (h-get :install (h-get :post row))))
    (list q g (+ 1 g) (r7-record q (+ 1 g) (nth 3 event) (nth 4 event)))))

(defthm r7-postconditions
  (let* ((st (h-get :before row)) (req (h-get :req row))
         (slot (h-current-id req)) (run (h-pending st req))
         (gen (h-get :new-gen run))
         (args (h-get :args (h-get :plan row))) (value (h-get :value args))
         (post (h-get :post row)))
    (implies (r7-event row)
             (and (h-generation gen)
                  (not (equal gen (h-get :gen (h-active-slot st req))))
                  (equal (h-row :slots slot post) (h-slot gen value))
                  (equal (h-get :install post)
                         (list (h-get :client req) (h-get :mech req)
                               (h-get :gen (h-active-slot st req)) gen value))
                  (equal (h-row :policy slot post) (h-zero))
                  (h-no-authority slot (h-get :sessions post))
                  (h-no-authority slot (h-get :runs post))
                  (h-no-authority slot (h-get :challenges post))
                  (implies (not (h-update req))
                           (equal (h-row :spent (r7-serial req) post) t)))))
  :hints (("Goal"
           :use (r7-install-facts
                 (:instance h-installation-predecessor
                     (st (h-get :before row)) (req (h-get :req row))
                     (now (h-get :now row)))
                 (:instance h-atomic-write
                     (st (h-get :before row)) (req (h-get :req row))
                     (record (h-get :args (h-get :plan row))) (other nil)))
           :in-theory (enable h-live-grant r7-serial)))
  :rule-classes nil)

(local
 (defthm r7-slot-fields
   (and (equal (h-get :gen (h-slot gen value)) gen)
        (equal (h-get :record (h-slot gen value)) value))
   :hints (("Goal" :in-theory (enable h-slot h-get h-map)))))

(defthm r7-byte-install
  (let* ((v (r7-view row g)) (q (car v)) (e (cadr v))
         (now (caddr v)) (s (cadddr v))
         (next (g7-step q e now s)) (notice (g7-change q e now s)))
    (implies (r7-cut row g)
             (and (g7-authorized q e now s)
                  notice
                  (equal (g7-write q s next) (r7-store-view row g))
                  (equal (g7-observed-write notice) (r7-notice-view row g))
                  (equal (r7-store-view row g) (r7-notice-view row g))
                  (equal (car (g7-spent next)) (g7-token (g7-authority e)))
                  (not (g7-work next)))))
  :hints (("Goal"
           :use (r7-postconditions r7-model-projection
                 (:instance g7-commit-state
                     (q (car (r7-view row g))) (e (cadr (r7-view row g)))
                     (now (caddr (r7-view row g))) (s (cadddr (r7-view row g)))))
           :in-theory (e/d (r7-store-view r7-notice-view r7-cut) (h-slot))))
  :rule-classes nil)

; Coverage is by a change in the actual table, even when no response is
; delivered. The prior representation invariant is not needed here.
(defthm r7-table-change
  (implies (and (r-real row)
                (not (equal (h-get :slots (h-get :post row))
                            (h-get :slots (h-get :pre row)))))
           (r7-event row))
  :hints (("Goal"
           :use (r-real-projections
                 (:instance h-byte-install (st (h-get :pre row))
                   (wire (h-get :wire row)) (now (h-get :now row))
                   (obs (h-get :obs row)) (expected nil)))
           :in-theory (enable h-handle r7-event r-enter wp-at)))
  :rule-classes nil)
