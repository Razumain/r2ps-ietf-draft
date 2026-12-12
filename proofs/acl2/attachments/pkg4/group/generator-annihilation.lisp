;; Evaluate the published orders against the concrete NIST generators.

(in-package "ACL2")

(include-book "../ec/ec-key")

(defthm r2ps-p384-generator-annihilated-by-n
  (equal (r2ps-ec-mul (r2ps-ec-order :p384) (r2ps-ec-generator :p384) :p384)
         :infinity)
  :rule-classes nil)

(defthm r2ps-p521-generator-annihilated-by-n
  (equal (r2ps-ec-mul (r2ps-ec-order :p521) (r2ps-ec-generator :p521) :p521)
         :infinity)
  :rule-classes nil)

(defthm r2ps-ec-generator-annihilated-by-order
  (implies (r2ps-ec-curve-p curve)
           (equal (r2ps-ec-mul (r2ps-ec-order curve)
                               (r2ps-ec-generator curve)
                               curve)
                  :infinity))
  :rule-classes nil
  :hints (("Goal" :use (r2ps-p384-generator-annihilated-by-n
                         r2ps-p521-generator-annihilated-by-n))))
