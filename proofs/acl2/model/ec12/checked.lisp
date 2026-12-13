; B3. Relate the fixed-profile lifecycle projection to the 18a input
; check. The initial installed credential is an input to this slice.
(in-package "ACL2")
(include-book "export")
(include-book "../sym-a/ga-lifecycle")

; The projected commands never select an installation identifier.
; This holds for every prior issue table, including an occupied slot.
(defthm ec12-checked-input
  (implies (member-eq (car cmd) '(:reserve :close :unlock :open :revoke))
           (and (equal (ga-input q cmd id issued) cmd)
                (equal (cdr (ga-step q cmd id now st)) (cdr st))))
  :hints (("Goal" :in-theory (e/d (ga-input ga-begin ga-step)
                                   (gg-step g7-begin g7-current ga-fresh ga-issue))))
  :rule-classes nil)

; The accepted G7 lift's concrete record comparison and the generic
; run-checked credential frame are independent of any event label.
(defthm ec12-checked-lift-frame
  (let* ((cmd (w17-lift q)) (s (car st))
         (post (car (ga-step q cmd id now st)))
         (concrete (g7-step q (ga-input q cmd id (cdr st)) now s)))
    (and (equal (g7-record post) (g7-record s))
         (equal (g7-g post) (g7-g s))
         (equal (g7-record concrete) (g7-record s))
         (equal (g7-g concrete) (g7-g s))))
  :hints (("Goal"
           :use ((:instance ga-checked-pure-policy-preserves-credential
                    (life (w17-lift q)))
                 (:instance ec12-checked-input (cmd (w17-lift q)) (issued (cdr st)))
                 (:instance g7-no-install (e (w17-lift q)) (s (car st)))
                 (:instance g7-authorized-shape (e (w17-lift q)) (s (car st))))
           :in-theory (disable g7-record g7-g ga-input ga-step g7-step g7-authorized)))
  :rule-classes nil)

; The late input actually passed to the fixed-profile transition equals
; the same command after run checking. Neither receipt needs an issue ID.
(defthm ec12-checked-late-step
  (implies (member-eq (car cmd) '(:open :unlock))
           (equal (car (ec12-decision q cmd now before))
                  (g7-step q (ga-input q cmd id issued) now before)))
  :hints (("Goal" :use ec12-checked-input
           :in-theory (disable ga-input ga-step g7-step g7-request-ok)))
  :rule-classes nil)
