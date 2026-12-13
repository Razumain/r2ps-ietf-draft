; G7, GOALS L808, L816 and L824: abstract run provenance.
(in-package "ACL2")
(include-book "../g7gen/origin")

; The independently projected notice retains the run. The whole stored
; record is the value validated for the earlier offer on that same run.
(defthm ga-installed-record-from-earlier-offer
  (let* ((s (gg-exec q xs 0 (g7-empty)))
         (p (cadddr e)) (a (g7-authority e))
         (after (gg-step q e now s)) (notice (gg-change q e now s)))
    (implies (gg-authorized q e now s)
             (and (gg-earlier :offers
                              (list (g7-offer p) (and (eq (car p) :update) a))
                              q xs 0 (g7-empty))
                  (equal (nth 3 notice) (g7-run p))
                  (equal (nth 6 notice) (g7-record after))
                  (equal (nth 6 e) (g7-check p (g7-record after))))))
  :hints (("Goal" :use (gg-both-rounds
                       (:instance gg-preconditions (s (gg-exec q xs 0 (g7-empty))))
                       (:instance gg-commit-state (s (gg-exec q xs 0 (g7-empty)))))
           :in-theory (e/d (gg-change g7-check)
                           (g7-branch g7-has-round g7-before g7-valid-task
                            g7-valid-grant g7-recordp g7-empty gg-exec))))
  :rule-classes nil)

; Negative control for the legacy projection. Even with an identifier
; in the payload, g7-recordp only checks the generation label. Compare
; ga-run-sensitive-store in ga-store and the crossed fixture in ga-handler-witness.
(defthm ga-generation-label-loses-run
  (let* ((first (g7-plan :enrol q old run-a until))
         (second (g7-plan :enrol q old run-b until))
         (record (list (g7-id q (+ 1 old)) (list identifier payload))))
    (implies (and (g7-opaque q) identifier payload (not (equal run-a run-b)))
             (and (g7-recordp first record)
                  (g7-recordp second record)
                  (not (equal (cadr (g7-offer first))
                              (cadr (g7-offer second)))))))
  :hints (("Goal" :use ((:instance g7-offer-run-separated
                         (p (g7-plan :enrol q old run-a until))
                         (p2 (g7-plan :enrol q old run-b until))))))
  :rule-classes nil)
