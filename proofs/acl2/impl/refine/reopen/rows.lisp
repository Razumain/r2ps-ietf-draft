;; W7.4c. One fixed registration. Add the existing W7.3 maintenance
;; call to the byte history. The caller supplies its local permit,
;; never a projected event, ledger value or decision.
(in-package "ACL2")
(include-book "events")
(include-book "../coverage")
(include-book "../boundary")

(defun wc-book (client st)
  (h-row :policy (h-slot-id client "opaque") st))
(defun wc-post (client x st)
  (case (car x)
    (:rx (h-get :post (cadr x)))
    (:unlock (h-unlock st client (cadr x) (caddr x)))
    (otherwise st)))
(defun wc-last (initial client xs)
  (if (atom xs) initial
    (wc-post client (car xs) (wc-last initial client (cdr xs)))))
(defun wc-l3-step (x st)
  (let ((row (cadr x)))
    (case (car x)
      (:rx (and (equal x (list :rx row)) (r-real row) (equal (h-get :pre row) st)))
      (:unlock (equal x (list :unlock (cadr x) (caddr x))))
      (otherwise nil))))
(defun wc-concrete (initial client xs)
  (if (atom xs) (and (null xs) (r-initial initial))
    (and (wc-concrete initial client (cdr xs))
         (wc-l3-step (car xs) (wc-last initial client (cdr xs))))))

(defun wc-scope (client req)
  (and (h-login req) (h-opaque req) (equal (h-get :client req) client)))
(defun wc-valid (row)
  (eq (h-get :valid (h-provider (h-get :req row) (h-get :now row)
                               (h-get :obs row) :ke3)) t))

;; Single-effect receipts. An expiration with simultaneous replacement
;; needs two blocks and is outside this fragment. Policy refusal with
;; unchanged ledger and early rejections are genuine stutters.
(defund wc-rx-kind (client row)
  (let* ((req (h-get :req row)) (op (h-get :op row)))
    (cond ((eq op :early) nil)
          ((not (wc-scope client req)) :outside)
          ((ul-lapse row) (if (eq op :deny) :expire :outside))
          ((eq op :deny) nil)
          ((and (eq op :start) (equal (h-get :phase req) "evaluate")) :reserve)
          ((and (eq op :finish) (h-final req))
           (cond ((ul-session row) :success)
                 ((not (wc-valid row)) :failure)
                 (t :outside)))
          (t :outside))))
(defun wc-kind (client x st)
  (case (car x)
    (:rx (wc-rx-kind client (cadr x)))
    (:unlock (and (not (equal (wc-post client x st) st)) :unlock))
    (otherwise :outside)))

(defun wc-physical (client x st)
  (let ((k (wc-kind client x st)))
    (if k (h-account k (wc-book client st) (h-get :params st))
      (wc-book client st))))
(defun wc-domain (client x st)
  (and (wc-l3-step x st) (not (eq (wc-kind client x st) :outside))))

;; The N/K contract is separate from L3 execution and from the service
;; scheduling proof. The stronger equation below is only required for
;; the policy call made at the selected transition.
(defun wc-nk-call (k ledger p)
  (implies k (equal (h-account k ledger p) (h-budget-nk k ledger p))))
(defun wc-nk-calls (initial client xs)
  (if (atom xs) t
    (let ((st (wc-last initial client (cdr xs))))
      (and (wc-nk-call (wc-kind client (car xs) st) (wc-book client st)
                       (h-get :params st))
           (wc-nk-calls initial client (cdr xs))))))
