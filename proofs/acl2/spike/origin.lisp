; W3.2 slice only. GOALS 61b1cd6 G1a. No session secrecy premise.
(in-package "ACL2")
(include-book "observations")

; An occurrence is its nonempty suffix of the newest-first trace. The
; commit position is the length of its strict past, independent of labels.
(defun sp-q (c sid d n)
  (list :ctx c :s (list :registration c) (list :csk c) sid
        :2fa :sign n (sp-data sid d) (sp-hash (sp-h2 sid))
        (sp-input c sid d n)))
(defun sp-event-q (e)
  (sp-q (cadr e) (caddr e) (cadddr e) (nth 4 e)))
(defun sp-find (q xs)
  (if (atom xs) nil
    (if (and (eq (caar xs) :send) (equal (sp-event-q (car xs)) q))
        xs (sp-find q (cdr xs)))))
(defun sp-occurs (occ xs)
  (and (consp xs) (or (equal xs occ) (sp-occurs occ (cdr xs)))))
(defthm sp-find-exact
  (implies (sp-find q xs)
           (and (sp-occurs (sp-find q xs) xs)
                (consp (sp-find q xs))
                (equal (caar (sp-find q xs)) :send)
                (equal (sp-event-q (car (sp-find q xs))) q)
                (< (len (cdr (sp-find q xs))) (len xs))))
  :hints (("Goal" :induct (sp-find q xs)
           :in-theory (disable sp-event-q)))
  :rule-classes nil)

(defun sp-protected (c tr)
  (and (sp-honest c)
       (not (member-equal (list :sign-access c) tr))
       (not (member-equal (list :extract-device c) tr))))

(defthm sp-no-ability
  (implies (and (sp-shapes xs) (sp-protected c xs))
           (not (member-equal (sp-cap c) (sp-views xs tr))))
  :hints (("Goal" :induct (sp-views xs tr)
           :in-theory (disable sp-lost))))

(defthm sp-signature-source
  (implies (or (member-equal (sp-sig c sid d n) (sp-views xs tr))
               (member-equal (sp-box c sid d n iv) (sp-views xs tr)))
           (sp-find (sp-q c sid d n) xs))
  :hints (("Goal" :induct (sp-views xs tr)
           :in-theory (disable sp-lost)))
  :rule-classes nil)

(defthm sp-unforgeable
  (implies (and (sp-shapes tr) (sp-protected c tr)
                (ds-check (sp-box c sid d n iv) (sp-frame tr)))
           (sp-find (sp-q c sid d n) tr))
  :hints (("Goal" :use ((:instance sp-signature-source (xs tr))
                        (:instance sp-no-ability (xs tr)))
           :in-theory (disable sp-views sp-find sp-q sp-input sp-protected
                               sp-shapes sp-h2)))
  :rule-classes nil)

(defthm sp-origin
  (implies (and (sp-shapes tr) (sp-protected c tr)
                (ds-derives (sp-box c sid d n iv) (sp-frame tr)))
           (let* ((q (sp-q c sid d n)) (occ (sp-find q tr)))
             (and (sp-occurs occ tr) (consp occ)
                  (equal (caar occ) :send)
                  (equal (sp-event-q (car occ)) q)
                  (< (len (cdr occ)) (len tr)))))
  :hints (("Goal" :use (sp-unforgeable
                        (:instance sp-decision (x (sp-box c sid d n iv)))
                        (:instance sp-find-exact (q (sp-q c sid d n)) (xs tr)))
           :in-theory (disable sp-frame ds-check ds-derives sp-box
                               sp-q sp-protected sp-find sp-occurs
                               sp-event-q sp-shapes)))
  :rule-classes nil)
