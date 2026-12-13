; W4.7 canonical symbolic algebra. Reuse W3.2 operator tags, public
; metadata convention, private-key selector and certificate syntax.
(in-package "ACL2")
(include-book "../spike/deduction")
; Unary and binary free functions use public domain labels, never an
; extra secret operand. Structured operands are public pairs of terms.
(defun dy-free (label x y) (list :kdf x y label))
(defun dy-unit () '(:public :unit))
(defun dy-pk (scalar group) (dy-free (list :pk group) scalar (dy-unit)))
(defun dy-h2c (m group dst) (dy-free (list :h2c group dst) m (dy-unit)))
(defun dy-row (x y) (list :pair x y))
(defun dy-hash (h x) (list :hash x (dy-unit) h))
(defun dy-hkdf (h label ikm salt info)
  (dy-free (list :hkdf h label) ikm (dy-row salt info)))
(defun dy-concat (z info) (dy-free '(:concat :sha256) z info))
(defun dy-device (suite operation input)
  (dy-free (list :depwd suite) operation input))
; On validated abstract points with known public-key form the sole
; DH equation is oriented by ACL2's total order. All other validated
; point actions (including h2c) are free, without a scalar projection.
(defun dy-point-action (scalar point group)
  (dy-free (list :point-action group) scalar point))
(defun dy-dh (a b group)
  (let ((x (dy-pk a group)) (y (dy-pk b group)))
    (if (lexorder a b) (list :dh x y group) (list :dh y x group))))
(defthm dy-dh-commutes
  (equal (dy-dh b a group) (dy-dh a b group))
  :hints (("Goal" :in-theory (disable dy-pk))))
(defun dy-dhp (x)
  (and (eq (car x) :dh)
       (equal x (dy-dh (cadadr x) (cadr (caddr x)) (cadddr x)))))
(defthm dy-dh-canonical
  (dy-dhp (dy-dh a b group)))
; No algebraic collapse across groups or KDF domains.
(defthm dy-dh-group
  (implies (equal (dy-dh a b g) (dy-dh x y h)) (equal g h))
  :rule-classes nil)
(defthm dy-label-separation
  (not (equal (dy-concat z info) (dy-hkdf h purpose x salt more))))
(defun dy-parts (x)
  (if (or (ds-op x) (eq (car x) :dh))
      (cons x (append (dy-parts (cadr x)) (dy-parts (caddr x))))
    (list x)))
; Judgement. A proof may use projections or openings above any
; construction. DH needs a scalar and the other public point.
(defun dy-proof (x pf frame)
  (case (car pf)
    (:given (if (member-equal x frame) t nil))
    (:public (eq (car x) :public))
    (:compose (and (ds-op x)
                   (dy-proof (cadr x) (cadr pf) frame)
                   (dy-proof (caddr x) (caddr pf) frame)))
    (:left (and (dy-dhp x)
                (dy-proof (cadadr x) (cadr pf) frame)
                (dy-proof (caddr x) (caddr pf) frame)))
    (:right (and (dy-dhp x)
                 (dy-proof (cadr x) (cadr pf) frame)
                 (dy-proof (cadr (caddr x)) (caddr pf) frame)))
    (:first (let ((y (cadr pf)))
              (and (eq (car y) :pair) (equal (cadr y) x)
                   (dy-proof y (caddr pf) frame))))
    (:read (let ((y (cadr pf)))
             (and (member-eq (car y) '(:pair :sig)) (equal (caddr y) x)
                  (dy-proof y (caddr pf) frame))))
    (:open (let ((y (cadr pf)))
             (and (member-eq (car y) '(:aenc :aead)) (equal (caddr y) x)
                  (dy-proof y (caddr pf) frame)
                  (dy-proof (ds-key y) (cadddr pf) frame))))
    (otherwise nil)))
(defun-sk dy-derives (x frame)
  (exists pf (dy-proof x pf frame)))
(defthm dy-extends-ds
  (implies (ds-proof x pf frame) (dy-proof x pf frame))
  :hints (("Goal" :induct (ds-proof x pf frame)
           :in-theory (disable ds-op ds-key dy-dhp)))
  :rule-classes nil)
