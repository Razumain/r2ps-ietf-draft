(in-package "ACL2")
(include-book "provider")

(defthm wc-suite-matrix
  (and (wc-profile-keys '(
    "G9envelope/one/success/s384"
    "G9envelope/one/error/s384"
    "G9envelope/opq/success/s384"
    "G9envelope/opq/error/s384"
    "G9envelope/platform/success/s384"
    "G9envelope/platform/error/s384"
    "G9envelope/managed/success/s384"
    "G9envelope/managed/error/s384"
    "G9factor/opq/s384"
    "G9factor/platform/s384"
    "G9factor/managed/s384") nil)
       (wc-profile-keys '(
    "G9envelope/one/success/mixed"
    "G9envelope/one/error/mixed"
    "G9envelope/opq/success/mixed"
    "G9envelope/opq/error/mixed"
    "G9envelope/platform/success/mixed"
    "G9envelope/platform/error/mixed"
    "G9envelope/managed/success/mixed"
    "G9envelope/managed/error/mixed"
    "G9factor/opq/mixed"
    "G9factor/platform/mixed"
    "G9factor/managed/mixed") t))
  :rule-classes nil)

(defthm wc-bad-inner
  (let* ((r (car (wb-by-key "G9reject/one")))
         (x (wc-observe-suite r nil nil)) (out (wc-terminal x)))
    (and (nth 9 r) (not (nth 10 r)) (not (nth 7 r)) (not (nth 11 r))
         (equal (nth 5 r) (nth 6 r))
         (equal (cadr out) *g9-primary*)
         (equal (caddr out) :reject) (equal (len (cadddr out)) 3)
         (equal (sb-finish (list x x) nil) (list out))))
  :rule-classes nil)
