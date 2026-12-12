; Exercise SEC 1 uncompressed decoding and the actual ECDH operation together.
(in-package "ACL2")
(include-book "../ec/ecdh")
(include-book "../../pkg1/curves/sec1-uncompressed")
(include-book "kestrel/utilities/hex-string-to-bytes" :dir :system)

(defun r2ps-ecdh-kat (suite private encoded-peer expected)
  (declare (xargs :guard t))
  (let ((peer (case suite (:p384 (p384-sec1-decode encoded-peer))
                         (:p521 (p521-sec1-decode encoded-peer))
                         (otherwise nil))))
    (equal (r2ps-ecdh private peer suite) expected)))
