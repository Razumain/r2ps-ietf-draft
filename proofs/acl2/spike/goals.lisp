; W3.2 slice only, GOALS 61b1cd6. Prefix and policy quantification.
(in-package "ACL2")
(include-book "server")

; Every chronological prefix is an nthcdr in the newest-first encoding.
(defthm sp-valid-at
  (implies (sp-valid tr p) (sp-valid (nthcdr i tr) p))
  :hints (("Goal" :induct (nthcdr i tr)
           :in-theory (disable sp-valid sp-trace-p sp-conform))))
(defthm sp-valid-at-trace
  (implies (sp-valid tr p) (sp-trace-p (nthcdr i tr)))
  :hints (("Goal" :use sp-valid-at
           :in-theory (disable sp-valid-at sp-trace-p sp-conform))))

(defun sp-ordinary (sid xs)
  (and (sp-honest (sp-owner sid xs))
       (not (member-equal (list :reveal-session sid) xs))
       (not (member-equal '(:server-control :ctx) xs))
       (not (sp-before sid xs))))

(defthm sp-prefix-secrecy
  (implies (and (sp-valid tr p) (sp-ordinary sid (nthcdr i tr)))
           (not (ds-derives (sp-key sid) (sp-frame (nthcdr i tr)))))
  :hints (("Goal" :use ((:instance sp-g3s-slice (tr (nthcdr i tr))))
           :in-theory (disable sp-valid ds-derives sp-key sp-frame
                               sp-owner sp-before sp-honest sp-trace-p)))
  :rule-classes nil)

; The result for each commit combines correspondence, replay, session
; evidence and policy payment. It is intentionally independent of the
; concrete parameter values. Registration and server are fixed in V1.
(defun sp-commit-evidence (e xs)
  (let ((c (cadr e)) (sid (caddr e)) (n (nth 4 e)) (occ (sp-select e xs)))
    (implies (eq (car e) :accept)
             (and (sp-chain c sid xs)
                  (sp-current n (len xs))
                  (equal (sp-hits (sp-rid c n) (len xs) xs) 0)
                  (equal (sp-hits (sp-rid c n) (len xs) (cons e xs)) 1)
                  (sp-verify (nth 6 e) c sid (cadddr e) n (nth 5 e))
                  (implies (sp-target e xs)
                           (and (sp-occurs occ xs)
                                (< (len (cdr occ)) (len xs))
                                (equal (caar occ) :send)
                                (equal (sp-event-q (car occ)) (sp-event-q e))
                                (equal (sp-record sid (cdr occ))
                                       (sp-record sid xs))))))))

(in-theory (disable sp-event-q sp-select sp-step-p sp-trace-p sp-box
                    sp-rid sp-record sp-target sp-current sp-hits sp-chain
                    sp-occurs sp-earlier sp-frame ds-check ds-derives))
(defthm sp-commit-safe
  (implies (and (sp-trace-p xs) (sp-step-p e xs))
           (sp-commit-evidence e xs))
  :hints (("Goal" :use ((:instance sp-g1a-agreement-slice (tr xs))
                        (:instance sp-g1a-record-slice (tr xs))
                        (:instance sp-g1b-slice (tr xs))))))
(in-theory (disable sp-commit-evidence))

(defthm sp-prefix-commit
  (implies (and (sp-valid tr p) (consp (nthcdr i tr)))
           (let ((xs (nthcdr i tr)))
             (sp-commit-evidence (car xs) (cdr xs))))
  :hints (("Goal" :use sp-valid-at-trace
           :in-theory (disable sp-valid sp-valid-at-trace)
           :expand (sp-trace-p (nthcdr i tr))))
  :rule-classes nil)

; One instance of the whole admitted trace property, in addition to
; pkg9's functional instantiation of the numerical endpoint bound.
(defthm sp-generic-obligations
  (implies (sp-valid tr p)
           (and (no-duplicatesp-equal (sp-map tr))
                (implies (consp (nthcdr i tr))
                         (sp-commit-evidence (car (nthcdr i tr)) (cdr (nthcdr i tr))))
                (implies (sp-ordinary sid (nthcdr i tr))
                         (not (ds-derives (sp-key sid) (sp-frame (nthcdr i tr)))))))
  :hints (("Goal" :use (sp-prefix-commit sp-prefix-secrecy
                       (:instance sp-g1a-injective-slice))
           :in-theory (disable sp-conform sp-ordinary sp-map sp-key)))
  :rule-classes nil)

(defthm sp-nk-obligations
  (implies (sp-nk-valid tr p)
           (and (no-duplicatesp-equal (sp-map tr))
                (implies (consp (nthcdr i tr))
                         (sp-commit-evidence (car (nthcdr i tr)) (cdr (nthcdr i tr))))
                (implies (sp-ordinary sid (nthcdr i tr))
                         (not (ds-derives (sp-key sid) (sp-frame (nthcdr i tr)))))))
  :hints (("Goal"
           :use ((:functional-instance sp-generic-obligations
                  (po-b nk-b) (po-admit nk-admit) (po-update nk-update)
                  (po-aux-ok nk-aux-ok) (po-step nk-step)
                  (sp-state sp-nk-state) (sp-filter sp-allow)
                  (sp-permits sp-nk-permits) (sp-conform sp-nk-conform)
                  (sp-valid sp-nk-valid)))
           :in-theory (e/d (po-shape) (sp-ordinary sp-map sp-key))
           :expand ((sp-nk-state c tr p) (sp-nk-conform tr p) (nk-step e s p))))
  :rule-classes nil)
