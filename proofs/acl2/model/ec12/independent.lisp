; An accepted OA registration evaluation. The key field is an internal
; reference. Only the same opaque provider output as v1.1 is published.
(in-package "ACL2")
(include-book "../ec/export")

(defun ec12-independent-row (s e past at slots runs keys)
  (and (eq (cadr s) :c0)
       (eq (car e) :registration-evaluate)
       (oa-transition s e past)
       (let* ((out (oa-emission s e))
              (slot (caddr s))
              (run (caddr out))
              (key (cadr out)))
         (and (member-equal slot slots)
              (member-equal run runs)
              (member-equal key keys)
              (tx-event "IndependentEvaluation" "server" "c0"
                        (list (tx-handle slot slots)
                              (tx-handle run runs)
                              (tx-handle key keys)
                              "registration")
                        (list "distinct" (tx-bool (not (equal key (oa-key s))))
                              "next" (tx-bool (equal key (oa-key (oa-replacement s nil run))))
                              "charged" (cadr (oa-count s (cons e past))))
                        "ok" nil at (list (dy-oa s e)))))))

(defthm ec12-independent-row-origin
  (let* ((row (ec12-independent-row s e past at slots runs keys))
         (out (oa-emission s e))
         (args (nth 3 row)))
    (implies row
             (and (oa-transition s e past)
                  (equal (car e) :registration-evaluate)
                  (equal (car out) :independent-evaluation)
                  (equal (caddr out) (cadr e))
                  (equal (cadr out) (oa-key (oa-replacement s nil (cadr e))))
                  (not (equal (cadr out) (oa-key s)))
                  (equal (car row) "IndependentEvaluation")
                  (equal (nth 7 row) at)
                  (equal (nth 8 row) (list (dy-oa s e)))
                  (equal (nth (1- (car args)) slots) (caddr s))
                  (equal (nth (1- (cadr args)) runs) (cadr e))
                  (equal (nth (1- (caddr args)) keys) (cadr out))
                  (equal (cadddr args) "registration"))))
  :hints (("Goal"
           :use ((:instance tx-denotes (x (caddr s)) (table slots))
                 (:instance tx-denotes (x (cadr e)) (table runs))
                 (:instance tx-denotes (x (cadr (oa-emission s e))) (table keys)))
           :in-theory (e/d (oa-emission)
                           (oa-transition tx-handle dy-oa oa-key oa-replacement
                            oa-count oa-subject))
           :expand ((oa-reg-eval s (cadr e)))))
  :rule-classes nil)

(defun ec12-other ()
  (let* ((s (w17-subject :other))
         (e '(:registration-evaluate :new0 :verified-1fa))
         (out (oa-emission s e))
         (row (ec12-independent-row s e nil 1
                                     (list (caddr s))
                                     (list (caddr out))
                                     (list (oa-key s) (cadr out)))))
    (and row (list row))))

; Keep the observer handle and the ordered metadata of the existing
; fixture. The event is replaced because it had no charge to report.
(defthm ec12-other-replaces-one-row
  (let* ((xs (ec12-other)) (row (car xs)) (old (car (tx-other))))
    (and (equal (len xs) 1)
         (equal (car row) "IndependentEvaluation")
         (equal (nth 3 row) '(1 1 2 "registration"))
         (equal (nth 4 row) (nth 4 old))
         (equal (nth 7 row) (nth 7 old))
         (equal (tx-frame xs) (tx-frame (tx-other)))))
  :hints (("Goal" :use w17-g5other-independent
           :in-theory (e/d (tx-handle oa-emission oa-transition oa-nk-valid
                                      oa-trace-p oa-protocol-p)
                           (w17-setup dy-oa oa-key oa-replacement oa-count)))))
