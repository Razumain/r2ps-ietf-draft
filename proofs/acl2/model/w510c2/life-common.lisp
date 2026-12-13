;; Table facts for the additional serialized handler transitions.
(in-package "ACL2")
(include-book "../../impl/refine/p4h/end-history")

(defthm c2-life-empty-get
  (not (h-get field nil))
  :hints (("Goal" :in-theory (enable h-get h-map))))

(defthm c2-life-row-delete
  (implies (alistp (h-get field st))
           (equal (h-row field key (h-delete field removed st))
                  (if (equal key removed) nil (h-row field key st))))
  :hints (("Goal" :in-theory (enable h-row h-delete))))

(defthm c2-life-delete-frame
  (implies (not (equal field other))
           (equal (h-row other key (h-delete field removed st))
                  (h-row other key st)))
  :hints (("Goal" :in-theory (enable h-row h-delete))))

(defthm c2-life-pending-after-drop
  (implies (not (h7-pending-sid sid rows))
           (not (h7-pending-sid sid (h-drop key rows))))
  :hints (("Goal" :induct (h-drop key rows)
           :in-theory (enable h-drop))))

(defthm c2-life-pending-after-purge
  (implies (not (h7-pending-sid sid rows))
           (not (h7-pending-sid sid (h-purge slot rows))))
  :hints (("Goal" :induct (h-purge slot rows)
           :in-theory (enable h-purge))))

(defthm c2-life-get-purged
  (implies (and (alistp rows) (not (equal (h-get :slot (h-get id rows)) slot)))
           (equal (h-get id (h-purge slot rows)) (h-get id rows)))
  :hints (("Goal" :induct (h-purge slot rows)
           :in-theory (enable h-purge h-get h-map))))

(local
 (defthm c2-life-purge-keys
   (implies (and (alistp rows) (not (member-equal key (strip-cars rows))))
            (not (member-equal key (strip-cars (h-purge slot rows)))))
   :hints (("Goal" :induct (h-purge slot rows) :in-theory (enable h-purge)))))

(local
 (defthm c2-life-assoc-keys
   (implies (alistp rows)
            (iff (assoc-equal id rows) (member-equal id (strip-cars rows))))))

(local
 (defthm c2-life-assoc-absent-after-purge
   (implies (and (alistp rows) (not (member-equal key (strip-cars rows))))
            (not (consp (assoc-equal key (h-purge slot rows)))))
   :hints (("Goal" :use (c2-life-purge-keys
                         (:instance c2-life-assoc-keys (id key) (rows (h-purge slot rows))))
            :in-theory (disable c2-life-purge-keys c2-life-assoc-keys)))))

(defthm c2-life-get-target-purged
  (implies (and (h-t-map-p rows)
                (equal (h-get :slot (h-get id rows)) slot))
           (not (h-get id (h-purge slot rows))))
  :hints (("Goal" :induct (h-purge slot rows)
           :in-theory (enable h-purge h-t-map-p h-get h-map))))
