(in-package "ACL2")
(include-book "u-state")

;; Auxiliary indexes over the original SP trace. No trace validity needed.
(defun ul-used (tr)
  (if (atom tr) nil
    (let ((e (car tr)) (tail (ul-used (cdr tr))))
      (case (car e)
        ((:establish :send) (cons (caddr e) tail))
        (:close (cons (cadr e) tail))
        (otherwise tail)))))
(defun ul-cache (tr)
  (if (atom tr) nil
    (let ((tail (ul-cache (cdr tr))))
      (if (member-eq (caar tr) '(:request :accept))
          (cons (cadr (sp-insertion (car tr))) tail) tail))))
(defun ul-labels (tr)
  (if (atom tr) nil
    (let ((tail (ul-labels (cdr tr))))
      (if (member-eq (caar tr) '(:request :response))
          (cons (caddar tr) tail) tail))))
(defun ul-no-iv (sid tr)
  (if (atom tr) t
    (and (not (and (eq (caar tr) :send) (equal (caddar tr) sid)))
         (ul-no-iv sid (cdr tr)))))

(defthm ul-new-id
  (implies (not (member-equal sid (ul-used tr)))
           (and (not (sp-record sid tr))
                (not (member-equal (list :close sid) tr))
                (ul-no-iv sid tr)))
  :hints (("Goal" :induct (ul-used tr)
           :in-theory (enable ul-used sp-record ul-no-iv))))

(defthm ul-new-iv
  (implies (ul-no-iv sid tr) (sp-unused-iv sid iv tr))
  :hints (("Goal" :induct (ul-no-iv sid tr) :in-theory (enable sp-unused-iv))))

(defthm ul-new-epk
  (implies (not (member-equal id (ul-labels tr))) (sp-unused-epk id tr))
  :hints (("Goal" :induct (ul-labels tr) :in-theory (enable sp-unused-epk))))

(defthm ul-new-nonce
  (implies (not (member-equal (cadr n) (ul-cache tr)))
           (equal (sp-hits (sp-rid c n) now tr) 0))
  :hints (("Goal" :induct (ul-cache tr)
           :in-theory (enable sp-hits sp-current sp-rid sp-insertion))))

;; The representation invariant is a conclusion of the induction.
;; Active records are related structurally, before testing their lifetime.
(defun ul-active (c sid end tr)
  (let ((rec (car (sp-record sid tr))))
    (and rec (equal (cadr rec) c) (equal (cadddr rec) :sign)
         (equal (nth 4 rec) end) (not (member-equal (list :close sid) tr)))))
(defun ul-sync (s tr)
  (and (equal (ul-time s) (len tr))
       (equal (ul-ids s) (ul-used tr))
       (equal (ul-ns s) (ul-cache tr))
       (equal (ul-eps s) (ul-labels tr))
       (if (eq (ul-at s) :pending)
           (eq (car (sp-phase :c1 tr)) :answered)
         (not (sp-phase :c1 tr)))
       (implies (member-eq (ul-at s) '(:ready :sent))
                (ul-active :c1 (ul-live-id s) (ul-until s) tr))
       (implies (eq (ul-at s) :ready)
                (ul-no-iv (ul-live-id s) tr))))

(defthm ul-base (ul-sync (ul-zero) nil)
  :hints (("Goal" :in-theory (enable sp-phase))))

(defthm ul-current
  (implies (and (ul-draw row s) (ul-clock-ok row clock n))
           (sp-current (r-n row clock) n))
  :hints (("Goal" :in-theory (enable sp-current r-n)))
  :rule-classes nil)
