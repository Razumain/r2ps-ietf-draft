;; W7.4c. An order over concrete operations, independent of the SP
;; scheduler and the NK automaton. UL indexes track nonce and header
;; freshness and the single pending login.
(in-package "ACL2")
(include-book "events")
(include-book "rows")

(defun wc-ready (k row s clock)
  (case k
    (:reserve (ul-open row s clock))
    (:success (ul-admit row s))
    ((:failure :expire) (eq (ul-at s) :pending))
    (:unlock (not (ul-at s)))
    (otherwise (not k))))

(defun wc-next (k row s)
  (case k
    (:reserve (ul-next :start row s))
    (:success (ul-state nil (+ 2 (ul-time s)) (cons (ul-id row) (ul-ids s))
                        (ul-ns s) (ul-eps s) nil nil))
    ((:failure :expire :unlock)
     (ul-state nil (+ 1 (ul-time s)) (ul-ids s) (ul-ns s) (ul-eps s) nil nil))
    (otherwise s)))

(defun wc-fold (initial client xs)
  (if (atom xs) (ul-zero)
    (let ((k (wc-kind client (car xs) (wc-last initial client (cdr xs)))))
      (wc-next k (cadar xs) (wc-fold initial client (cdr xs))))))

(defun wc-order (initial client clock xs)
  (if (atom xs) t
    (let* ((x (car xs)) (st (wc-last initial client (cdr xs)))
           (k (wc-kind client x st)))
      (and (wc-ready k (cadr x) (wc-fold initial client (cdr xs)) clock)
           (wc-order initial client clock (cdr xs))))))

(defun wc-alpha (initial client clock xs)
  (if (atom xs) nil
    (let* ((x (car xs)) (st (wc-last initial client (cdr xs)))
           (k (wc-kind client x st))
           (tr (wc-alpha initial client clock (cdr xs))))
      (append (wc-chunk k (cadr x) (wc-book client st) clock tr) tr))))

(defun wc-history (initial client clock xs)
  (and (wc-concrete initial client xs) (wc-order initial client clock xs)))
(defun wc-nk (initial client clock xs)
  (and (wc-history initial client clock xs)
       (equal (wc-book client initial) (po-init))
       (wc-nk-calls initial client xs)))

(local (in-theory (e/d
 (sp-phase sp-insertion sp-record sp-shape r-opaque-window
  r-common-window r-schedule r-local-checks r-fresh sp-account-step
  sp-client sp-honest ul-sync wc-chunk)
 (ul-id ul-end ul-session ul-sid r-label r-header r-iv sp-rid sp-hits
  sp-unused-epk sp-unused-iv sp-current sp-box h-pending po-i h-ledger
  h-provider r-fido-window nk-epoch))))

(local
 (defthm wc-reserve-step
   (let ((block (wc-chunk :reserve row ledger clock tr)))
     (implies (and (ul-sync s tr) (ul-open row s clock))
              (and (r-local-checks "opaque" block tr)
                   (ul-sync (wc-next :reserve row s) (append block tr)))))
   :hints (("Goal" :use ((:instance ul-current (n (len tr)))
                          (:instance ul-new-nonce (n (r-n row clock)) (c :c1)
                                     (now (len tr))))
            :in-theory (enable ul-open ul-a ul-b r-n)))
   :rule-classes nil))

(local
 (defthm wc-final-step
   (let ((block (wc-chunk :success row ledger clock tr)))
     (implies (and (ul-sync s tr) (ul-admit row s))
              (and (r-local-checks "opaque" block tr)
                   (ul-sync (wc-next :success row s) (append block tr)))))
   :hints (("Goal" :use ((:instance ul-new-id (sid (ul-id row))))
            :in-theory (enable ul-admit)))
   :rule-classes nil))

(defthm wc-enabled
  (let ((block (wc-chunk k row ledger clock tr)))
    (implies (and (ul-sync s tr) (wc-ready k row s clock))
             (and (r-local-checks "opaque" block tr)
                  (ul-sync (wc-next k row s) (append block tr)))))
  :hints (("Goal" :use (wc-reserve-step wc-final-step)
           :in-theory (disable ul-open ul-admit)))
  :rule-classes nil)
