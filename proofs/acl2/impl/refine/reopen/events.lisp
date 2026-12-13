;; W7.4c. SP event blocks for one fixed generation and one client.
;; The reopening epoch comes from the actual prefix ledger. The run
;; label is a ghost serial in the same namespace as W7.4b.
(in-package "ACL2")
(include-book "../lifecycle/u-block")
(include-book "../../handlers/maintenance")

(defun wc-chunk (k row ledger clock tr)
  (let ((epoch (nk-epoch ledger))
        (serial (caddr (sp-phase :c1 tr))))
    (case k
      (:reserve
       (let ((n (r-n row clock)) (r (+ 1 (len tr))))
         (list (list :response :c1 (ul-b row) n)
               (list :account :c1 (list :release epoch r t))
               (list :account :c1 (list :evaluate-request epoch r t))
               (list :request :c1 (ul-a row) n))))
      (:failure (list (list :account :c1 (list :fail epoch serial t))))
      (:expire (list (list :account :c1 (list :expire epoch serial t))))
      (:unlock (list (list :account :c1 (list :reopen-admin epoch 0 t))))
      (:success
       (list (list :establish :c1 (ul-id row) :sign (ul-end row)
                   (list :success epoch serial t))
             (list :confirm :c1 serial (cadr (sp-phase :c1 tr)) :ke3-ok)))
      (otherwise nil))))
