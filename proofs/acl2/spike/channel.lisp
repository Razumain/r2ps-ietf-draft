; Ideal HKDF. The profile fixes the label, hash, salt and transcript
; encoding per factor. The root is a private session reference.
(in-package "ACL2")
(defun mi-cek (root)
  (declare (xargs :guard t))
  (list :kdf root '(:public (:hkdf :r2ps-2fa :a256gcm 32 :factor-profile))))
(defthm mi-cek-injective
  (equal (equal (mi-cek x) (mi-cek y)) (equal x y)))
(defthm mi-cek-separate
  (and (not (equal (mi-cek x) x))
       (not (equal (mi-cek x) (list :export-key y))))
  :rule-classes nil)
