;; R2PS W6.5 transcript fixtures and framing counterexamples.
(in-package "ACL2")

(include-book "transcripts")
(include-book "fido-framing")

;; RFC 7518 Appendix C. A128GCM is the published example, not the
;; draft's A256GCM profile. This checks parsing of the published input.
(defconst *r2ps-transcript-rfc7518*
  '(0 0 0 1
    158 86 217 29 129 113 53 211 114 131 66 131 191 132 38 156
    251 49 110 163 218 128 106 72 246 218 167 121 140 254 144 196
    0 0 0 7 65 49 50 56 71 67 77 0 0 0 5 65 108 105 99 101
    0 0 0 3 66 111 98 0 0 0 128))

(assert-event
 (equal (mv-list 2 (r2ps-parse-jose-hash-input *r2ps-transcript-rfc7518* 32 16))
        (list t '((158 86 217 29 129 113 53 211 114 131 66 131 191 132 38 156
                 251 49 110 163 218 128 106 72 246 218 167 121 140 254 144 196)
                (65 49 50 56 71 67 77) (65 108 105 99 101) (66 111 98)))))

;; Derived negative fixtures: wrong expected length, trailing byte and
;; wrong round counter. All subsequent tests are locally constructed.
(assert-event
 (equal (mv-list 2 (r2ps-parse-jose-hash-input *r2ps-transcript-rfc7518* 32 32))
        (list nil nil)))
(assert-event
 (equal (mv-list 2 (r2ps-parse-jose-hash-input (append *r2ps-transcript-rfc7518* '(0)) 32 16))
        (list nil nil)))
(assert-event
 (equal (mv-list 2 (r2ps-parse-jose-hash-input (cons 1 (cdr *r2ps-transcript-rfc7518*)) 32 16))
        (list nil nil)))

;; DE-PWD info with the Appendix C names as sample identifiers.
(assert-event
 (equal (mv-list 2 (r2ps-de-pwd-info '(65 108 105 99 101) '(66 111 98)))
        (list t '(0 0 0 5 65 108 105 99 101 0 0 0 3 66 111 98))))
(assert-event
 (equal (mv-list 2 (r2ps-de-pwd-info '(256) '(66))) (list nil nil)))

;; Task/signature ambiguity is present even with *syntactically*
;; DER-shaped signatures. The short SEQUENCE has r=s=1. The long
;; SEQUENCE has r=1 and a positive eight-octet INTEGER s whose bytes
;; are the entire short SEQUENCE. The task extension is all ASCII
;; (including controls, escapable in JSON). No claim that these are
;; valid signatures for a key or authorized application tasks.
(defconst *r2ps-short-seq* '(48 6 2 1 1 2 1 1))
(defconst *r2ps-long-seq* '(48 13 2 1 1 2 8 48 6 2 1 1 2 1 1))
(defconst *r2ps-short-task* '(65))
(defconst *r2ps-long-task* '(65 48 13 2 1 1 2 8))

;; Independent of any choice of mode or encoded public keys.
(defthm r2ps-fido-task-sig-boundary-witness
  (and (not (equal *r2ps-short-task* *r2ps-long-task*))
       (not (equal *r2ps-short-seq* *r2ps-long-seq*))
       (equal (r2ps-fido-raw m c s *r2ps-short-task* *r2ps-long-seq*)
              (r2ps-fido-raw m c s *r2ps-long-task* *r2ps-short-seq*)))
  :rule-classes nil
  :hints (("Goal" :in-theory (enable r2ps-fido-raw))))

;; Synthetic 04-prefixed strings for field-boundary tests only.
;; Their coordinates are deliberately not asserted to be on a curve.
(defconst *r2ps-shape97* (make-list 97 :initial-element 4))
(defconst *r2ps-shape133* (make-list 133 :initial-element 4))

(assert-event
 (let ((m '(50)) (c *r2ps-shape97*) (s *r2ps-shape97*))
   (and (equal (r2ps-fido-raw m c s *r2ps-short-task* *r2ps-long-seq*)
               (r2ps-fido-raw m c s *r2ps-long-task* *r2ps-short-seq*))
        (not (equal (r2ps-fido-lp-task m c s *r2ps-short-task* *r2ps-long-seq*)
                    (r2ps-fido-lp-task m c s *r2ps-long-task* *r2ps-short-seq*))))))

;; If individual widths are not known to the parser, a leading 04
;; and the two possible widths alone do not mark the split.
(assert-event
 (let ((m '(50)) (x *r2ps-shape97*) (y *r2ps-shape133*)
       (a *r2ps-short-task*) (b *r2ps-short-seq*))
   (and (r2ps-fido-epub-shapep x 97)
        (r2ps-fido-epub-shapep y 133)
        (not (equal x y))
        (equal (r2ps-fido-raw m x y a b) (r2ps-fido-raw m y x a b))
        (not (equal (mv-list 2 (r2ps-fido-lp-all m x y a b))
                    (mv-list 2 (r2ps-fido-lp-all m y x a b)))))))
