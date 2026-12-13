;; G8a. Execute the local receiver against only the lookup results.
;; The cache starts empty and has no access to the original database.
(in-package "ACL2")
(include-book "isolation")

(defun sb-cache (log)
  (if (atom log) nil
    (let ((row (car log)))
      (cons (cons (cadr row) (cons (car row) (cadddr row))) (sb-cache (cdr log))))))

(defthm sb-cache-read
  (equal (cx-read c cell (sb-cache (sb-lookups c reg cells db)))
         (if (member-equal cell cells) (cx-read c cell db) nil))
  :hints (("Goal" :induct (sb-lookups c reg cells db)
           :in-theory (enable cx-read))))

(defthm sb-receipt-log-sufficient
  (let* ((calls (sb-receipt-cells x m kind sid nonce))
         (cache (sb-cache (sb-lookups c x calls db))))
    (equal (cx-receive c x m kind sid f run epk nonce data packet cache)
           (cx-receive c x m kind sid f run epk nonce data packet db)))
  :hints (("Goal" :in-theory (e/d (sb-receipt-cells cx-receive cx-exchange cx-ready cx-live)
                                  (sb-cache sb-lookups cx-envelope cx-factorp cx-pending))))
  :rule-classes nil)

(defund sb-store-calls (x sid create)
  (list* (cx-cell :registration x) (cx-cell :policy x)
         (cx-cell :session sid) (cx-cell :credential x)
         (if create (list (cx-cell :challenge x) (cx-cell :reservation x)) nil)))

(defthm sb-store-log-sufficient
  (let* ((a (sb-cache (sb-lookups c x (sb-store-calls x sid t) db)))
         (b (sb-cache (sb-lookups c x (sb-store-calls x sid nil) db))))
    (and (equal (cx-establish c x sid f run proof a)
                (cx-establish c x sid f run proof db))
         (equal (cx-change c x sid f run proof b)
                (cx-change c x sid f run proof db))))
  :hints (("Goal" :in-theory (e/d (sb-store-calls cx-establish cx-change cx-ready cx-live)
                                  (sb-cache sb-lookups cx-factorp))))
  :rule-classes nil)

;; Removing other contexts' commits preserves every returned row, so
;; it also preserves the entire local write list and the post-state view.
(defthm sb-receipt-interleaved
  (let* ((all (cx-apply batch db)) (own (cx-apply (cx-keep c batch) db))
         (cells (sb-receipt-cells x m kind sid nonce))
         (log (sb-lookups c x cells all))
         (writes (cx-receive c x m kind sid f run epk nonce data packet (sb-cache log))))
    (and (equal log (sb-lookups c x cells own))
         (equal writes (cx-receive c x m kind sid f run epk nonce data packet own))
         (equal (cx-project c (cx-commit c writes all))
                (cx-project c (cx-commit c writes own)))
         (implies (not (equal c d))
                  (equal (cx-project d (cx-commit c writes all)) (cx-project d all)))))
  :hints (("Goal" :use (cx-g8-decisions-interleaved
                         (:instance sb-call-interleaving (reg x)
                           (cells (sb-receipt-cells x m kind sid nonce)))
                         (:instance sb-receipt-log-sufficient (db (cx-apply batch db))))
           :in-theory (disable cx-apply cx-keep sb-lookups sb-cache cx-commit)))
  :rule-classes nil)
