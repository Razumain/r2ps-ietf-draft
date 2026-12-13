; G3s. Use the actual protected CX values and the exact deduction
; predicate at every prefix. Export chronological events. Model frames
; are newest first. Identifiers are scoped to one trace.
(in-package "ACL2")
(include-book "witnesses")
(defun tx-note (at name actor args facts)
  (tx-event name actor "c0" args facts "ok" nil at nil))
(defun tx-profile (mode)
  (cond ((equal mode "platform") :platform) ((equal mode "managed") :managed)
        ((equal mode "opq") :opq) (t :one)))
(defun tx-private-facts (target prefix)
  (list "depth" (len prefix) "derivable" (tx-bool (derivable-p target prefix))))
(defun tx-flow-events (xs pre target selected n)
  (if (atom xs) nil
    (let* ((packet (car xs)) (post (cons packet pre)) (k (mod n 4))
           (request (< k 2)) (ctx (if (or (equal k 0) (equal k 3)) "c0" "c1"))
           (at (+ 1 (* 2 n))) (id (+ 2 (* 2 n)))
           (send (tx-event (if request "ClientSend" "ServerResponseSent")
                           (if request "client" "server") ctx
                           (if request (list at nil nil)
                             (list (- id (if (equal k 2) 1 5)) at nil nil))
                           (append (tx-private-facts target post)
                                   (list "selected" (tx-bool (equal packet selected))
                                         "known" (tx-bool (derivable-p packet post))))
                           "ok" nil at (list packet)))
           (rx (tx-event (if request "RequestReceived" "ResponseReceived")
                         (if request "server" "client") ctx
                         (list (if request "server0" "client0") "route0" nil)
                         nil "ok" nil (1+ at) nil)))
      (list* send rx (tx-flow-events (cdr xs) post target selected (+ n 1))))))
(defun tx-flow (spec)
  (let* ((f (not (equal (nth 2 spec) "opq"))) (request (equal (nth 3 spec) "request"))
         (frames (if f (fw-flows) (w17-flows)))
         (kind (if request :request :success))
         (packet (if f (fw-envelope "c0" :2fa kind :service)
                   (w17-envelope "c0" :2fa kind :service)))
         (selected (if request (nth 3 frames) (car frames)))
         (target (if (equal (cadr spec) "G3cek") (ds-key selected)
                   (nth 6 (caddr packet)))))
    (cons (tx-note 0 "ConfigBound" "client" '("client0" 1 1 1 1 1)
                   (append (tx-private-facts target nil)
                           (list "targetClass" (if (equal (cadr spec) "G3cek") "cek" "data")
                                 "direction" (if request "request" "response"))))
          (tx-flow-events (reverse frames) nil target selected 0))))
; Fixed denotation, independent of selected target and of the input file.
(defun tx-cx-table () (append (w17-flows) (fw-flows)))
(defun tx-read-view (lines table)
  (reverse (tx-symbols (tx-public (cdr lines)) table)))
(defthm tx-flow-projection
  (equal (tx-frame (tx-flow-events xs pre target selected n))
         (true-list-fix xs))
  :hints (("Goal" :induct (tx-flow-events xs pre target selected n)
           :in-theory (disable tx-private-facts derivable-p mod))))
(defthm tx-cx-exact
  (equal (tx-read-view (tx-export key (tx-flow spec) (tx-cx-table)) (tx-cx-table))
         (if (equal (nth 2 spec) "opq") (w17-flows) (fw-flows)))
  :hints (("Goal" :in-theory (e/d (tx-flow tx-note tx-read-view)
                                  (derivable-p tx-private-facts ds-key fw-envelope
                                   w17-envelope tx-flow-events tx-export tx-symbols
                                   tx-public)))
          (and stable-under-simplificationp
               '(:use ((:instance tx-export-faithful
                        (events (tx-flow spec)) (table (tx-cx-table)))))))
  :rule-classes nil)
