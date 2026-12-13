;; Equality is for the conservative release-site stream. An attempted
;; reply lost in transport still has a committed output. This does not
;; assert that the client obtained any reply.
(in-package "ACL2")
(include-book "ac-horizon")
(local
 (defthm ph-fresh-pair
   (not (member-equal (cons (len xs) out) (ph-pairs slot initial xs)))
   :hints (("Goal" :use ((:instance ph-owns (pair (cons (len xs) out))))
            :in-theory (disable ph-archive-issued ph-archive ph-pairs ph-bin
                                ph-stream ph-occ ph-sole-bin)))))
(local
 (defthm ph-all-archived
   (implies (assoc-equal id (ph-archive slot initial xs))
            (member-equal (assoc-equal id (ph-archive slot initial xs))
                          (ph-pairs slot initial xs)))
   :hints (("Goal" :induct (ph-archive slot initial xs)
            :in-theory (disable ph-archive-issued)))))
(local
 (defthm ph-ignore-future
   (implies (ph-matches pairs book)
            (implies (not (assoc-equal id book))
                     (equal (sa-delivered (cons id tickets) pairs)
                            (sa-delivered tickets pairs))))
   :hints (("Goal" :induct (ph-matches pairs book)))
   :rule-classes nil))
(local
 (defthm ph-old-deliveries
   (equal (sa-delivered (cons (len xs) tickets) (ph-pairs slot initial xs))
          (sa-delivered tickets (ph-pairs slot initial xs)))
   :hints (("Goal" :use ((:instance ph-ignore-future (pairs (ph-pairs slot initial xs))
                                    (book (ph-archive slot initial xs)) (id (len xs))))
            :in-theory (disable ph-archive-issued ph-pairs ph-archive)))))
(defthm ph-exact-issued
  (equal (ph-results slot initial xs g a)
         (ph-occ :reserve g a (ph-stream slot initial xs)))
  :hints (("Goal" :induct (ph-stream slot initial xs)
           :in-theory (disable ph-archive-issued ph-sole-bin ph-bin ph-archive
                               ph-gen ph-int ph-run))
          (and stable-under-simplificationp
               '(:expand ((ph-archive slot initial xs)))))
  :rule-classes nil)
(defthm ph-redelivery-neutral
  (equal (ph-results slot initial (cons (list :deliver id) xs) g a)
         (ph-results slot initial xs g a))
  :hints (("Goal" :use (ph-exact-issued
                         (:instance ph-exact-issued (xs (cons (list :deliver id) xs)))
                         (:instance ph-late (k :reserve)))
           :in-theory (disable ph-results ph-stream ph-occ ph-pairs ph-archive ph-run)))
  :rule-classes nil)
