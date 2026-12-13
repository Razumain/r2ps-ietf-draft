; Isolate each development run for the certification time budget.
(in-package "ACL2")
(include-book "client-cases")

; Interleave two local namespaces, each at entry zero. The other
; owner's route, control operations and failures cannot move this index.
(assert-event
 (let* ((xs (reverse '((:a :send :opaque 1 72)
                       (:b :send :registration 9 100)
                       (:a :deliver :b "bad")
                       (:b :lost)
                       (:a :tick 72)
                       (:a :timeout)
                       (:a :deliver :late "bad"))))
        (a (cp-history-of :a xs)) (b (cp-history-of :b xs)))
   (and (cp-scheduled :a nil xs) (cp-scheduled :b nil xs)
        (rx-valid t nil a) (rx-valid t nil b)
        (eq (car (ra-at 0 a)) :send) (eq (car (ra-at 0 b)) :send)
        (not (equal (sc4-id :a 0) (sc4-id :b 0)))
        (equal (ra-at 1 a) '(:deliver :client :b "bad"))
        (ra-pending 0 (ra-before 3 a))
        (equal (ra-at 3 a) '(:timeout 72 0))
        (equal (ra-at 4 a) '(:deliver :client :late "bad"))
        (equal (ra-at 1 b) '(:lost 0 0))
        (ra-closed 0 a) (ra-closed 0 b))))
