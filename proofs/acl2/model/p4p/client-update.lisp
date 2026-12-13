; Isolate each development run for the certification time budget.
(in-package "ACL2")
(include-book "client-cases")

(assert-event (cp-demo :opaque '(5 6 7 8) (hd-init) nil (r4-config (hd-id 7))))
