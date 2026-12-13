; Continuous S384 nonvacuity cases, split to bound certification time.
(in-package "ACL2")
(include-book "client-cases")

(assert-event (cp-demo :fido2 '(31 32 33 34 37 38) (hfd-init) nil (r4-config *hfd-sid*)))
