; W4.7. Typed views of model values, not blanket publication of
; simulation state. A frame selects which views are actually observed.
(in-package "ACL2")
(include-book "dy-rules")
(include-book "ctx-envelope")
(include-book "opa-interface")
(include-book "g7-transition")
(include-book "g9-enforce")

; Only the opaque provider output crosses the ideal OPAQUE interface.
; Retransmission maps to the identical atom. The audit ticket and
; associated key reference are not components available by projection.
(defun dy-oa (s event)
  (let ((result (oa-emission s event)))
    (and result (dy-opaque :provider-output result))))
(defthm dy-oa-repeated
  (implies (oa-emission s e)
           (equal (dy-oa s (list :redeliver (oa-emission s e))) (dy-oa s e))))
(defthm dy-oa-key-private
  (implies (dy-oa s e)
           (equal (dy-parts (dy-oa s e)) (list (dy-oa s e))))
  :hints (("Goal" :in-theory (e/d (ds-op) (oa-emission)))))
(defun dy-disclosure (s)
  (list (dy-opaque :seed (cadr (oa-exposure s)))
        (dy-opaque :record (caddr (oa-exposure s)))))
(defun dy-g7-round (p)
  (if (g7-opaque (g7-target p))
      (dy-opaque :provider-output (cadr (g7-offer p)))
    (dy-public-label (cadr (g7-offer p)))))
(defun dy-g7-final (q e now s iv header)
  (and (g7-output q e now s)
       (dy-seal (dy-opaque :task-key (g7-authority e)) iv header
                (dy-opaque :final-response (g7-output q e now s)))))
(defthm dy-no-extra-final
  (implies (not (g7-authorized q e now s))
           (not (dy-g7-final q e now s iv header))))
; Use the checked envelope as a typed provider value. Do not publish
; the key fields. A signing reference represents an operation capability.
(defun dy-cx-inner (inner)
  (dy-sign (dy-opaque :signer (cadr inner))
           (dy-row (dy-public-label (list (nth 2 inner) (nth 3 inner)))
                   (dy-row (dy-opaque :message (list (nth 4 inner)
                                (nth 5 inner) (nth 6 inner)))
                           (if (nth 7 inner)
                               (dy-hash :sha256 (dy-public-label (cadr (nth 7 inner))))
                             (dy-unit))))))
(defun dy-cx-box (box iv)
  (let ((ad (car box)) (ch (cadr box)) (body (dy-cx-inner (caddr box))))
    (if (eq (car ch) :dir)
        (dy-seal (dy-opaque :session-key (cadr ch)) iv ad body)
      (dy-wrap (dy-public-label (cadr ch)) ad body))))
(defthm dy-cx-direct
  (let ((box (cx-envelope :2fa kind c x sid f run epk n data)))
    (equal (dy-cx-box box iv)
           (dy-seal (dy-opaque :session-key (cx-cek c x f run)) iv
                    (car box) (dy-cx-inner (caddr box)))))
  :hints (("Goal" :in-theory (e/d (cx-envelope cx-channel) (dy-cx-inner)))))
(defthm dy-cx-first
  (let ((box (cx-envelope :1fa kind c x sid f run epk n data)))
    (equal (dy-cx-box box iv)
           (dy-wrap (dy-public-label (cx-agreement (eq kind :request) c x))
                    (car box) (dy-cx-inner (caddr box)))))
  :hints (("Goal" :in-theory (e/d (cx-envelope cx-channel) (dy-cx-inner)))))
; Profiling and configuration are trusted observations. The operation
; label is public when declared. It confers no provider permission.
(defun dy-suite-view (row)
  (dy-public-label (list (car row) (nth 5 row) (nth 8 row) (nth 9 row))))
(defthm dy-suite-checked
  (implies (member-equal row (g9-log p cfg outer inner rows))
           (equal (dy-suite-view row)
                  (dy-suite-view (g9-expected (car row) p cfg))))
  :hints (("Goal" :use ((:instance g9-each-success (actual row)))
           :in-theory (disable dy-suite-view)))
  :rule-classes nil)
