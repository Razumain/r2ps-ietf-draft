;; Connect arbitrary recorded rows back to the four-input byte entry.
(in-package "ACL2")
(include-book "core")

(local
 (defthm r-fields
   (let* ((row (r-step st wire now obs)) (req (h-read st wire now obs))
          (ok (r-enter st req now)) (before (if ok (h-stage st req now) st))
          (plan (and ok (h-decide before req now obs nil))))
     (and (equal (h-get :pre row) st) (equal (h-get :wire row) wire)
          (equal (h-get :obs row) obs) (equal (h-get :now row) now)
          (equal (h-get :req row) req) (equal (h-get :before row) before)
          (equal (h-get :plan row) plan)
          (equal (h-get :op row) (if ok (h-get :op plan) :early))
          (equal (h-get :post row) (wp-at 0 (h-handle st wire now obs)))
          (equal (h-get :reply row) (wp-at 1 (h-handle st wire now obs)))))
   :hints (("Goal" :in-theory (enable h-map h-get r-step)))))

(defthm r-step-real
  (r-real (r-step st wire now obs))
  :hints (("Goal" :in-theory (enable r-real))))

(defthm r-real-projections
  (let* ((st (h-get :pre row)) (wire (h-get :wire row))
         (now (h-get :now row)) (obs (h-get :obs row))
         (req (h-get :req row)) (ok (r-enter st req now))
         (before (h-get :before row)) (plan (h-get :plan row)))
    (implies (r-real row)
             (and (equal req (h-read st wire now obs))
                  (equal before (if ok (h-stage st req now) st))
                  (equal plan (and ok (h-decide before req now obs nil)))
                  (equal (h-get :op row) (if ok (h-get :op plan) :early))
                  (equal (h-get :post row) (wp-at 0 (h-handle st wire now obs)))
                  (equal (h-get :reply row) (wp-at 1 (h-handle st wire now obs))))))
  :hints (("Goal" :in-theory (e/d (r-real) (r-fields))
           :use ((:instance r-fields (st (h-get :pre row)) (wire (h-get :wire row))
                            (obs (h-get :obs row)) (now (h-get :now row))))))
  :rule-classes nil)

(local
 (defthm r-post
   (let* ((row (r-step st wire now obs)))
     (equal (h-get :post row)
            (if (r-enter st (h-read st wire now obs) now)
                (h-commit (h-get :before row) (h-get :req row) (h-get :plan row))
              st)))
   :hints (("Goal" :in-theory (enable r-enter h-handle h-handle-as h-process wp-at)))))

(defthm r-real-commit
  (implies (and (r-real row) (not (equal (h-get :op row) :early)))
           (equal (h-get :post row)
                  (h-commit (h-get :before row) (h-get :req row) (h-get :plan row))))
  :hints (("Goal" :in-theory (e/d (r-real) (r-post r-fields))
           :use (r-real-projections
                 (:instance r-post (st (h-get :pre row)) (wire (h-get :wire row))
                            (obs (h-get :obs row)) (now (h-get :now row))))))
  :rule-classes nil)
