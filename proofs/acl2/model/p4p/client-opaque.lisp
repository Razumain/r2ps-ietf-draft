; Isolate each development run for the certification time budget.
(in-package "ACL2")
(include-book "client-cases")

(assert-event (cp-demo :opaque '(1 2 3) (hd-init) nil (r4-config (hd-id 3))))
