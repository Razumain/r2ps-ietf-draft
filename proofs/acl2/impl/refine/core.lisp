;; One concrete receipt. Everything except the four inputs is computed.
;; This row retains the pre-state for proof and is not a public log.
(in-package "ACL2")
(include-book "../handlers/dispatch")

(defund r-enter (st req now)
  (declare (xargs :guard t))
  (and (h-state-p st) (natp now) (consp req)
       (not (h-replay-error st req now))))

(defund r-step (st wire now obs)
  (declare (xargs :guard t))
  (let* ((req (h-read st wire now obs))
         (enter (r-enter st req now))
         (before (if enter (h-stage st req now) st))
         (plan (and enter (h-decide before req now obs nil)))
         (out (h-handle st wire now obs)))
    (list (cons :pre st) (cons :wire wire) (cons :now now) (cons :obs obs)
          (cons :req req) (cons :before before) (cons :plan plan)
          (cons :op (if enter (h-get :op plan) :early))
          (cons :post (wp-at 0 out)) (cons :reply (wp-at 1 out)))))

(defund r-real (row)
  (declare (xargs :guard t))
  (equal row (r-step (h-get :pre row) (h-get :wire row)
                     (h-get :now row) (h-get :obs row))))

(defund r-chain (st rows)
  (declare (xargs :guard t))
  (if (atom rows) (not rows)
    (and (r-real (car rows)) (equal (h-get :pre (car rows)) st)
         (r-chain (h-get :post (car rows)) (cdr rows)))))
