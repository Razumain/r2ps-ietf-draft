; G3f. Positive disclosure evidence and the combined later branch.
(in-package "ACL2")
(include-book "forward")

(defun cp-full-disclosure (b post)
  (and (member-equal (list :long-term b :client) post)
       (member-equal (list :long-term b :server) post)
       (member-equal (list :db-leak b) post)))

(defun cp-disclosed (b f)
  (and (member-equal (cp-ake :client b) f)
       (member-equal (cp-ake :server b) f)
       (member-equal (list :oprf-material (nth 2 b)) f)
       (member-equal (list :records (nth 2 b) (nth 3 b)) f)))

(defthm cp-long-term-in-view
  (implies (and (member-equal (list :long-term b role) post)
                (member-eq role '(:client :server)))
           (member-equal (cp-ake role b) (cp-late b fs post)))
  :hints (("Goal" :induct (cp-late b fs post)
           :in-theory (e/d (cp-late) (cp-remaining cp-ake)))))

(defthm cp-records-in-view
  (implies (member-equal (list :db-leak b) post)
           (and (member-equal (list :oprf-material (nth 2 b)) (cp-late b fs post))
                (member-equal (list :records (nth 2 b) (nth 3 b)) (cp-late b fs post))))
  :hints (("Goal" :induct (cp-late b fs post)
           :in-theory (e/d (cp-late) (cp-remaining cp-ake)))))

(defthm cp-late-material
  (implies (cp-full-disclosure b post)
           (cp-disclosed b (cp-late b fs post)))
  :hints (("Goal" :in-theory (disable cp-ake cp-late)))
  :rule-classes nil)

(defthm cp-exposure-after-erase
  (implies (and (cp-tail-ok b post) (member-equal (list :db-leak b) post))
           (cp-both-erased b post))
  :hints (("Goal" :induct (cp-tail-ok b post)
           :in-theory (e/d (cp-tail-ok) (cp-both-erased cp-step cp-order)))
          ("Subgoal *1/2" :use ((:instance cp-later-safe (tr (cdr post)))))))

(in-theory (disable cp-tail-ok cp-erased cp-matched cp-both-erased cp-late
                    sp-frame sp-key ds-derives cp-erasure-chain))

(defthm cp-g3f-exposed
  (implies (and (cp-matched b tr) fs (cp-tail-ok b post)
                (cp-full-disclosure b post))
           (let ((f (cp-extended tr b fs post)))
             (and (cp-erasure-chain :client b post)
                  (cp-erasure-chain :server b post)
                  (cp-disclosed b f)
                  (not (ds-derives (sp-key (car b)) f))
                  (not (ds-derives (cp-message-key (car b) :request) f))
                  (not (ds-derives (cp-message-key (car b) :response) f)))))
  :hints (("Goal" :use (cp-g3f cp-late-material cp-exposure-after-erase
                         (:instance cp-g3f-derived (dir :request))
                         (:instance cp-g3f-derived (dir :response))
                         (:instance cp-erasure-evidence (role :server) (tr post))
                         (:instance cp-erasure-evidence (role :client) (tr post)))
           :in-theory (e/d (cp-both-erased) (cp-erasure-evidence cp-ake cp-exposure-after-erase))))
  :rule-classes nil)
