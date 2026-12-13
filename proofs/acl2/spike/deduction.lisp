; W3.2, provisional R2PS symbolic slice. PLAN 5.1, GOALS a1137cc.
; Values are free tagged terms. Constructor operands occupy slots 1 and 2.
; Any envelope suffix (header, IV) is a public label, not a secret operand.
; Hash uses the public unit for operand 2. Keys and payload atoms have no
; introduction rule. A frame explicitly lists observations after analysis.
(in-package "ACL2")

(defun ds-op (x)
  (if (member-eq (car x) '(:pair :sig :aenc :aead :hash :kdf)) t nil))

(defun ds-key (x)
  (if (eq (car x) :aenc) (list :private (cadr x)) (cadr x)))

; Declarative judgement with an explicit finite proof tree. It permits
; projections and decryptions at any height, including after synthesis.
(defun ds-proof (x pf frame)
  (case (car pf)
    (:given (if (member-equal x frame) t nil))
    (:public (eq (car x) :public))
    (:compose (and (ds-op x)
                   (ds-proof (cadr x) (cadr pf) frame)
                   (ds-proof (caddr x) (caddr pf) frame)))
    (:first (let ((y (cadr pf)))
              (and (eq (car y) :pair) (equal (cadr y) x)
                   (ds-proof y (caddr pf) frame))))
    (:read (let ((y (cadr pf)))
             (and (member-eq (car y) '(:pair :sig)) (equal (caddr y) x)
                  (ds-proof y (caddr pf) frame))))
    (:open (let ((y (cadr pf)))
             (and (member-eq (car y) '(:aenc :aead)) (equal (caddr y) x)
                  (ds-proof y (caddr pf) frame)
                  (ds-proof (ds-key y) (cadddr pf) frame))))
    (otherwise nil)))

; Executable decision procedure. Only recurses on a strictly smaller
; term. It neither enumerates potential proof trees nor takes a fuel limit.
(defun ds-check (x frame)
  (cond ((eq (car x) :public) t)
        ((member-equal x frame) t)
        ((ds-op x) (and (ds-check (cadr x) frame)
                        (ds-check (caddr x) frame)))
        (t nil)))

(defun ds-certificate (x frame)
  (cond ((eq (car x) :public) '(:public))
        ((member-equal x frame) '(:given))
        ((ds-op x) (list :compose (ds-certificate (cadr x) frame)
                         (ds-certificate (caddr x) frame)))
        (t nil)))

(defthm ds-sound
  (implies (ds-check x frame)
           (ds-proof x (ds-certificate x frame) frame))
  :hints (("Goal" :induct (ds-check x frame))))

; The analysis obligation is decidable, not an oracle. A trace projection
; below proves this for its frames, including when a key becomes public.
(defun ds-ready (x frame)
  (case (car x)
    (:pair (and (ds-check (cadr x) frame) (ds-check (caddr x) frame)))
    (:sig (ds-check (caddr x) frame))
    ((:aenc :aead) (implies (ds-check (ds-key x) frame)
                           (ds-check (caddr x) frame)))
    (otherwise t)))
(defun ds-all-ready (xs frame)
  (if (atom xs) t
    (and (ds-ready (car xs) frame) (ds-all-ready (cdr xs) frame))))

(defthm ds-member-ready
  (implies (and (ds-all-ready xs frame) (member-equal x xs))
           (ds-ready x frame))
  :hints (("Goal" :in-theory (disable ds-ready))))

(defthm ds-known-ready
  (implies (and (ds-all-ready frame frame) (ds-check x frame))
           (ds-ready x frame))
  :hints (("Goal" :use ((:instance ds-member-ready (xs frame)))
           :expand (ds-check x frame)))
  :rule-classes nil)

(defthm ds-first
  (implies (and (ds-all-ready frame frame) (ds-check y frame)
                (equal (car y) :pair))
           (ds-check (cadr y) frame))
  :hints (("Goal" :use ((:instance ds-known-ready (x y)))))
  :rule-classes nil)
(defthm ds-read
  (implies (and (ds-all-ready frame frame) (ds-check y frame)
                (member-eq (car y) '(:pair :sig)))
           (ds-check (caddr y) frame))
  :hints (("Goal" :use ((:instance ds-known-ready (x y)))))
  :rule-classes nil)
(defthm ds-open
  (implies (and (ds-all-ready frame frame) (ds-check y frame)
                (member-eq (car y) '(:aenc :aead))
                (ds-check (ds-key y) frame))
           (ds-check (caddr y) frame))
  :hints (("Goal" :use ((:instance ds-known-ready (x y)))))
  :rule-classes nil)

(defthm ds-complete
  (implies (and (ds-all-ready frame frame) (ds-proof x pf frame))
           (ds-check x frame))
  :hints (("Goal" :induct (ds-proof x pf frame)
           :in-theory (disable ds-key ds-all-ready ds-op)
           :expand (ds-check x frame))
          (and stable-under-simplificationp
               '(:use ((:instance ds-first (y (cadr pf)))
                       (:instance ds-read (y (cadr pf)))
                       (:instance ds-open (y (cadr pf)))))))
  :rule-classes nil)

(defun-sk ds-derives (x frame)
  (exists pf (ds-proof x pf frame)))
(defthm ds-iff
  (implies (ds-all-ready frame frame)
           (iff (ds-check x frame) (ds-derives x frame)))
  :hints (("Goal" :in-theory (disable ds-proof ds-check ds-derives ds-all-ready)
           :use (ds-sound
                 (:instance ds-derives-suff (pf (ds-certificate x frame)))
                 (:instance ds-complete (pf (ds-derives-witness x frame)))
                 (:instance ds-derives))))
  :rule-classes nil)

; Independent positive tests of projection, visible signed input, both
; opening rules, and composition of a free KDF and hash.
(assert-event
 (let ((f '((:atom d) (:sk c) (:private (:public s)) (:key sid)
            (:aead (:key sid) (:atom d) iv hdr)
            (:aenc (:public s) (:atom d) hdr)
            (:sig (:sk c) (:atom d)) (:pair (:atom d) (:public b)))))
   (and (ds-all-ready f f)
        (ds-proof '(:atom d) '(:read (:sig (:sk c) (:atom d)) (:given)) f)
        (ds-proof '(:atom d) '(:first (:pair (:atom d) (:public b)) (:given)) f)
        (ds-proof '(:atom d) '(:open (:aead (:key sid) (:atom d) iv hdr)
                                    (:given) (:given)) f)
        (ds-proof '(:atom d) '(:open (:aenc (:public s) (:atom d) hdr)
                                    (:given) (:given)) f)
        (ds-check '(:kdf (:hash (:atom d) (:public unit)) (:public use)) f))))
