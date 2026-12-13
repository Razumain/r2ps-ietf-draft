; W3.2 slice only, GOALS 61b1cd6 G1b. Includes insider registrations.
(in-package "ACL2")
(include-book "agreement")

(defun sp-confirmation (c xs)
  (if (atom xs) nil
    (if (and (eq (caar xs) :confirm) (equal (cadar xs) c))
        xs (sp-confirmation c (cdr xs)))))

(defthm sp-confirm-in-phase
  (implies (eq (car (sp-phase c xs)) :confirmed)
           (let ((occ (sp-confirmation c xs)))
             (and (sp-occurs occ xs)
                  (equal (caar occ) :confirm)
                  (equal (cadar occ) c)
                  (equal (caddar occ) (caddr (sp-phase c xs))))))
  :hints (("Goal" :induct (sp-phase c xs)))
  :rule-classes nil)

(defthm sp-step-of-occ
  (implies (and (sp-trace-p xs) (sp-occurs occ xs))
           (and (sp-step-p (car occ) (cdr occ))
                (sp-trace-p (cdr occ))
                (consp occ)
                (< (len (cdr occ)) (len xs))))
  :hints (("Goal" :induct (sp-occurs occ xs)))
  :rule-classes nil)

(defthm sp-confirmed-only-if-checked
  (implies (and (sp-step-p e tr) (eq (car e) :confirm))
           (and (eq (nth 4 e) :ke3-ok)
                (equal (car (sp-phase (cadr e) tr)) :answered)
                (equal (caddr e) (caddr (sp-phase (cadr e) tr)))
                (equal (cadddr e) (cadr (sp-phase (cadr e) tr)))))
  :hints (("Goal" :in-theory (e/d (sp-step-p) (sp-phase))))
  :rule-classes nil)

(defthm sp-record-source
  (implies (sp-record sid tr)
           (let ((r (sp-record sid tr)))
             (and (sp-occurs r tr)
                  (equal (caar r) :establish)
                  (equal (caddar r) sid)
                  (equal (sp-owner sid tr) (cadar r)))))
  :hints (("Goal" :induct (sp-record sid tr)))
  :rule-classes nil)

; Evidence is recovered by looking up actual trace occurrences. It is
; not stored as a flag in an acceptance event.
(defun sp-chain (c sid tr)
  (let* ((r (sp-record sid tr)) (prior (cdr r))
         (v (sp-confirmation c prior)))
    (and (sp-occurs r tr) (eq (caar r) :establish)
         (equal (cadar r) c) (equal (caddar r) sid)
         (equal (sp-owner sid tr) c)
         (not (sp-record sid prior))
         (eq (cadddr (car r)) :sign) (< (len tr) (nth 4 (car r)))
         (not (member-equal (list :close sid) tr))
         (sp-occurs v prior) (eq (caar v) :confirm)
         (equal (cadar v) c) (eq (nth 4 (car v)) :ke3-ok)
         (equal (caddar v) (caddr (nth 5 (car r))))
         (< (len (cdr v)) (len prior)) (< (len prior) (len tr)))))

(in-theory (disable sp-phase sp-record sp-confirmation sp-owner sp-occurs
                    sp-trace-p sp-protected sp-create-evidence))
(defthm sp-confirmation-chain
  (implies (and (sp-trace-p xs) (eq (car (sp-phase c xs)) :confirmed))
           (let ((v (sp-confirmation c xs)))
             (and (sp-occurs v xs)
                  (eq (caar v) :confirm)
                  (equal (cadar v) c)
                  (eq (nth 4 (car v)) :ke3-ok)
                  (equal (caddar v) (caddr (sp-phase c xs)))
                  (< (len (cdr v)) (len xs)))))
  :hints (("Goal" :use (sp-confirm-in-phase
                        (:instance sp-step-of-occ (occ (sp-confirmation c xs)))
                        (:instance sp-confirmed-only-if-checked
                          (e (car (sp-confirmation c xs)))
                          (tr (cdr (sp-confirmation c xs)))))))
  :rule-classes nil)

(defthm sp-live-chain
  (implies (and (sp-trace-p tr) (sp-live c sid tr))
           (sp-chain c sid tr))
  :hints (("Goal" :in-theory (enable sp-create-ok)
           :use (sp-record-source
                 (:instance sp-step-of-occ (xs tr) (occ (sp-record sid tr)))
                 (:instance sp-create-evidence (e (car (sp-record sid tr)))
                            (tr (cdr (sp-record sid tr))))
                 (:instance sp-confirmation-chain (xs (cdr (sp-record sid tr)))))))
  :rule-classes nil)

(defthm sp-g1b-slice
  (implies (and (sp-trace-p tr) (sp-step-p e tr) (eq (car e) :accept))
           (let ((c (cadr e)) (sid (caddr e)) (n (nth 4 e)))
             (and (sp-chain c sid tr)
                  (member-equal (list :received (nth 6 e)) tr)
                  (sp-verify (nth 6 e) c sid (cadddr e) n (nth 5 e))
                  (sp-current n (len tr))
                  (equal (sp-hits (sp-rid c n) (len tr) tr) 0)
                  (equal (sp-hits (sp-rid c n) (len tr) (cons e tr)) 1)
                  (not (sp-earlier c n tr)))))
  :hints (("Goal" :use (sp-accept-verified sp-one-insertion
                        (:instance sp-fresh-input (c (cadr e)) (n (nth 4 e)))
                        (:instance sp-live-chain (c (cadr e)) (sid (caddr e))))
           :in-theory (disable sp-box sp-live sp-current sp-hits sp-chain
                               sp-earlier sp-rid ds-check sp-frame)))
  :rule-classes nil)

; Prefix stability of an immutable session record. Both sender and
; receiver consult this same ideal authenticated session binding.
(defthm sp-record-preserved
  (implies (and (sp-trace-p tr) (sp-step-p e tr) (sp-record sid tr))
           (equal (sp-record sid (cons e tr)) (sp-record sid tr)))
  :hints (("Goal" :use sp-create-evidence :in-theory (enable sp-record sp-create-ok))))

; A sender selects the same immutable creation as the eventual receiver.
(defthm sp-record-through-occ
  (implies (and (sp-trace-p xs) (sp-occurs occ xs)
                (sp-record sid (cdr occ)))
           (equal (sp-record sid xs) (sp-record sid (cdr occ))))
  :hints (("Goal" :induct (sp-occurs occ xs)
           :in-theory (enable sp-occurs sp-trace-p))
          (and stable-under-simplificationp
               '(:use ((:instance sp-record-preserved
                         (tr (cdr xs)) (e (car xs)))))))
  :rule-classes nil)
(defthm sp-send-has-record
  (implies (and (sp-step-p e tr) (eq (car e) :send))
           (sp-record (caddr e) tr))
  :hints (("Goal" :in-theory (enable sp-step-p)))
  :rule-classes nil)
(defthm sp-g1a-record-slice
  (implies (and (sp-trace-p tr) (sp-step-p e tr) (sp-target e tr))
           (let ((past (cdr (sp-select e tr))) (sid (caddr e)))
             (and (sp-record sid past)
                  (equal (sp-record sid past) (sp-record sid tr)))))
  :hints (("Goal" :use (sp-g1a-agreement-slice
                        (:instance sp-step-of-occ (xs tr) (occ (sp-select e tr)))
                        (:instance sp-send-has-record (e (car (sp-select e tr)))
                                   (tr (cdr (sp-select e tr))))
                        (:instance sp-record-through-occ (xs tr)
                                   (occ (sp-select e tr)) (sid (caddr e))))
           :in-theory (disable sp-select sp-target sp-box sp-data sp-hash
                               sp-input sp-h2)))
  :rule-classes nil)
