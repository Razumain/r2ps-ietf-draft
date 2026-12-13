; DOWN is the W1.9 P1 fixture with an explicitly decreasing budget.
; Non-accounting clauses reuse the base transition. Policy refusal still
; records a verified replay input.
(in-package "ACL2")
(include-book "v-core")

(defun v-down-budget (h)
  (if (zp h) 2 1))

(defun v-down-veto (q x now db)
  (let* ((a (j-count (j-at q db)))
         (tag (j-tag q x now *j-map* db)))
    (case tag
      (:reserve (<= (v-down-budget (po-h a)) (po-c a)))
      (:unlock (< (v-down-budget (+ 1 (po-h a))) (po-c a)))
      (otherwise nil))))

(defun v-down-tag (q x now db)
  (and (not (v-down-veto q x now db)) (j-tag q x now *j-map* db)))

(defun v-down-next (q x now db)
  (if (v-down-veto q x now db) (v-refuse q x now db) (j-next q x now db)))

(defun v-down-bound (q db)
  (let ((a (j-count (j-at q db))))
    (<= (po-c a) (v-down-budget (po-h a)))))

(defthm v-down-preserves
  (implies (j-pair serial (j-reg peer db))
           (j-pair serial (j-reg peer (v-down-next q x now db))))
  :hints (("Goal" :in-theory (disable v-down-veto j-replay j-pair j-reg j-next)))
  :rule-classes nil)

(local
 (defthm v-down-natural
   (implies (j-pair serial (j-reg (car q) db))
            (and (natp (po-c (j-count (j-at q db))))
                 (natp (po-h (j-count (j-at q db))))))
   :hints (("Goal" :use v-at-ok
            :in-theory (e/d (po-shape j-count)
                            (j-at j-reg j-s g7-work g7-budget j-pair nk-aux-ok nk-b
                             po-c po-h))))))

(defthm v-down-joint
  (implies (j-pair serial (j-reg (car q) db))
           (let* ((post (v-down-next q x now db))
                  (tag (v-down-tag q x now db))
                  (a (j-count (j-at q db))) (b (j-count (j-at q post))))
             (and (j-pair serial (j-reg (car q) post)) (j-exact tag a b)
                  (implies (v-down-bound q db) (v-down-bound q post))
                  (implies (j-replay q x now db) (member-equal (j-key q x) (cdr post)))
                  (if (v-down-veto q x now db)
                      (equal (car post) (car db))
                    (v-base serial q x now db)))))
  :hints (("Goal" :use (v-base-conforms v-down-natural
                        (:instance v-down-preserves (peer (car q)))
                        (:instance j-a2 (modes *j-map*) (k nil))
                        (:instance j-counters (modes *j-map*)))
           :in-theory (e/d (j-next j-exact j-at)
                          (v-base j-tag j-commit j-pair j-reg j-replay j-key j-count
                           j-row j-gate j-current-frame j-other-frame j-write po-c po-h po-i))))
  :rule-classes nil)
