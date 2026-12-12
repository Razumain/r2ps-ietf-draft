; RFC 9380 sections 5.2, 8.3, and 8.4. Both suites have extension degree one.
(in-package "ACL2")
(include-book "expand-message-xmd")
(include-book "../pkg1/curves/nist-curve-parameters")
(local (include-book "kestrel/arithmetic-light/mod" :dir :system))

(defun r2ps-h2c-os2ip-acc (bytes acc)
  (declare (xargs :guard (natp acc)))
  (if (atom bytes) acc
    (r2ps-h2c-os2ip-acc (cdr bytes) (+ (* 256 acc) (nfix (car bytes))))))

(defthm natp-of-r2ps-h2c-os2ip-acc
  (implies (natp acc) (natp (r2ps-h2c-os2ip-acc bytes acc)))
  :rule-classes (:rewrite :type-prescription)
  :hints (("Goal" :induct (r2ps-h2c-os2ip-acc bytes acc))))

(defun r2ps-h2c-inputp (suite msg dst)
  (declare (xargs :guard t))
  (and (member-eq suite '(:p384 :p521)) (r2ps-h2c-octets-p msg)
       (consp dst) (r2ps-h2c-octets-p dst)
       (r2ps-xmd-sha-inputs-fit-p (if (eq suite :p384) :sha384 :sha512) msg dst)))

(defun r2ps-hash-to-field (suite msg dst)
  (declare (xargs :guard t))
  (if (not (r2ps-h2c-inputp suite msg dst)) :invalid
    (let* ((p384 (eq suite :p384))
           (prime (if p384 *p384-p* *p521-p*))
           (l-bytes (if p384 72 98))
           (uniform (r2ps-expand-message-xmd (if p384 :sha384 :sha512)
                                             msg dst (* 2 l-bytes))))
      (list (mod (r2ps-h2c-os2ip-acc (ec-call (take l-bytes uniform)) 0) prime)
            (mod (r2ps-h2c-os2ip-acc (ec-call (nthcdr l-bytes uniform)) 0) prime)))))

(defthm len-of-r2ps-hash-to-field
  (implies (r2ps-h2c-inputp suite msg dst)
           (equal (len (r2ps-hash-to-field suite msg dst)) 2))
  :hints (("Goal" :in-theory (disable r2ps-h2c-inputp r2ps-expand-message-xmd))))

; Each of the two base-field elements has the range required by simple SWU.
(defthm r2ps-hash-to-field-in-range
  (implies (r2ps-h2c-inputp suite msg dst)
           (let* ((pair (r2ps-hash-to-field suite msg dst))
                  (prime (if (eq suite :p384) *p384-p* *p521-p*)))
             (and (natp (car pair)) (< (car pair) prime)
                  (natp (cadr pair)) (< (cadr pair) prime))))
  :rule-classes nil
  :hints (("Goal" :cases ((eq suite :p384))
           :in-theory (disable r2ps-h2c-inputp r2ps-expand-message-xmd
                               mod r2ps-h2c-os2ip-acc))))
