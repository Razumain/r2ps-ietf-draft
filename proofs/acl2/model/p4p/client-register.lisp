; Isolate each development run for the certification time budget.
(in-package "ACL2")
(include-book "client-cases")

(assert-event (cp-demo :registration '(9 10) (hr-start) nil nil))
