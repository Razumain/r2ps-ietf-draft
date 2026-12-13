; Continuous S384 nonvacuity cases, split to bound certification time.
(in-package "ACL2")
(include-book "client-cases")

(assert-event (cp-demo :fido2 '(31 32 33 35) (hfd-init) nil nil))
(assert-event (cp-demo :fido2 '(31 32 33 36) (hfd-init) nil nil))
