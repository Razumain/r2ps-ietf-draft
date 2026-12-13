;; History-only archive, keyed by zero-based command occurrences. There
;; is no physical retention or delivery guarantee. Delayed observations
;; name an earlier output, never a new provider execution.
(in-package "ACL2")
(include-book "ac-release")
(include-book "ac-buckets")
(include-book "../../../model/sym-a/sa-delivery")
(defun ph-archive (slot initial xs)
  (if (atom xs) nil
    (let ((offer (ph-offer slot (car xs) (ph-run initial (cdr xs))))
          (past (ph-archive slot initial (cdr xs))))
      (if offer (acons (len (cdr xs)) (car offer) past) past))))
(defun ph-pairs (slot initial xs)
  (if (atom xs) nil
    (let* ((x (car xs)) (prior (cdr xs))
           (offer (ph-offer slot x (ph-run initial prior)))
           (event (cond (offer (cons (len prior) (car offer)))
                        ((eq (car x) :deliver)
                         (assoc-equal (cadr x) (ph-archive slot initial prior)))))
           (past (ph-pairs slot initial prior)))
      (if event (cons event past) past))))
(defun ph-matches (pairs book)
  (if (atom pairs) t
    (and (consp (car pairs))
         (equal (car pairs) (assoc-equal (caar pairs) book))
         (ph-matches (cdr pairs) book))))
(local
 (defthm ph-lookup
   (implies (and (ph-matches pairs book) (assoc-equal id pairs))
            (equal (assoc-equal id pairs) (assoc-equal id book)))
   :hints (("Goal" :induct (assoc-equal id pairs)))
   :rule-classes nil))
(defthm ph-matched-consistent
  (implies (ph-matches pairs book) (sa-consistent pairs))
  :hints (("Goal" :induct (ph-matches pairs book))
          (and stable-under-simplificationp
               '(:use ((:instance ph-lookup (pairs (cdr pairs)) (id (caar pairs)))))))
  :rule-classes nil)
(local
 (defthm ph-matched-extended
   (implies (and (ph-matches pairs book) (not (assoc-equal id book)))
            (ph-matches pairs (cons (cons id data) book)))
   :hints (("Goal" :induct (ph-matches pairs book)))))
(defthm ph-unissued
  (implies (<= (len xs) id) (not (assoc-equal id (ph-archive slot initial xs))))
  :hints (("Goal" :induct (ph-archive slot initial xs))))
(defthm ph-alist (alistp (ph-archive slot initial xs)))
(local
 (defthm ph-lookup-key
   (implies (and (alistp book) (assoc-equal id book))
            (and (consp (assoc-equal id book)) (equal (car (assoc-equal id book)) id)))))
(defthm ph-matched-history
  (ph-matches (ph-pairs slot initial xs) (ph-archive slot initial xs))
  :hints (("Goal" :induct (ph-archive slot initial xs))))
(defthm ph-pairs-consistent
  (sa-consistent (ph-pairs slot initial xs))
  :hints (("Goal" :use ((:instance ph-matched-consistent (pairs (ph-pairs slot initial xs))
                                   (book (ph-archive slot initial xs)))))))
(defthm ph-stream-length
  (equal (len (ph-stream slot initial xs)) (len xs)))

(defun ph-bin (id ops)
  (if (atom ops) nil
    (if (equal id (len (cdr ops)))
        (and (eq (car ops) :reserve) (cons (ph-gen (cdr ops)) (ph-int (cdr ops))))
      (ph-bin id (cdr ops)))))
(defthm ph-archive-issued
  (iff (assoc-equal id (ph-archive slot initial xs))
       (ph-bin id (ph-stream slot initial xs)))
  :hints (("Goal" :induct (ph-archive slot initial xs))))
(defthm ph-no-future
  (implies (<= (len ops) id) (not (member-equal id (ph-occ k g a ops))))
  :hints (("Goal" :induct (len ops))))
(defthm ph-sole-bin
  (iff (member-equal id (ph-occ :reserve g a ops))
       (equal (ph-bin id ops) (cons g a)))
  :hints (("Goal" :induct (len ops))))
