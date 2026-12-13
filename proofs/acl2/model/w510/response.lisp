; W5.10a, GOALS 745,1370. Extra sensitivity control outside the case keys.
(in-package "ACL2")
(include-book "../sym-c/g4")

; Factor the exact client acceptance predicate at FIX=T. The local
; deadline comparison is the only check left outside this conjunction.
(defun w5r-other-checks (cfg e tr)
  (let* ((d (ra-at (cadr e) tr)) (id (caddr e)) (a (cadddr e))
         (q (cadr (ra-at id tr))) (p (car q)))
    (and (true-listp e) (equal (len e) 5) (eq (car e) :accept)
         (ra-disposition e tr) (ra-pending id tr)
         (natp (nth 4 e)) (equal (nth 4 e) (ra-now tr))
         (eq (car d) :deliver) (equal (cadr d) (caddr p))
         a (equal a (ra-open t p (nth 2 q) (nth 3 q) (cadddr d)))
         (ra-configured cfg a) (equal (nth 2 a) (nth 2 q))
         (equal (cadr q) (cadr a)) (ra-schema q (nth 4 a)))))

(defthm w5r-decision
  (implies (eq (car e) :accept)
           (equal (ra-step t cfg e tr)
                  (and (w5r-other-checks cfg e tr)
                       (< (nth 4 e) (caddr (ra-at (caddr e) tr))))))
  :hints (("Goal" :in-theory (enable ra-step ra-client)))
  :rule-classes nil)

; A test observation (verdict . resulting history). Do not insert a
; rejected acceptance into the protocol trace. Cleanup is separate.
(defun w5r-observe (cfg e tr)
  (if (ra-step t cfg e tr)
      (cons :accept (cons e tr))
    (cons :reject tr)))

; Replay the same Package C delivery. Only the local tick and its
; corresponding decision timestamp move, from 2 to the deadline 4.
(defconst *w5r-early* (ra-before 8 *sc4-history*))
(defconst *w5r-due*
  (list* (car *w5r-early*) '(:tick 4) (cddr *w5r-early*)))
(defconst *w5r-pass*
  (w5r-observe *ra-cfg* (ra-at 8 *sc4-history*) *w5r-early*))
(defconst *w5r-rejection*
  (w5r-observe *ra-cfg* (list :accept 7 0 *ra-a1* 4) *w5r-due*))

(defthm w5r-expired-control
  (let* ((early *w5r-early*) (due *w5r-due*)
         (e (ra-at 8 *sc4-history*)) (d (list :accept 7 0 *ra-a1* 4))
         (after (cdr *w5r-rejection*))
         (cleanup (cons '(:timeout 4 0) after)))
    (and (ra-valid t *ra-cfg* early) (ra-valid t *ra-cfg* due)
         (equal (cadr early) '(:tick 2)) (equal (cadr due) '(:tick 4))
         (equal (ra-at 0 early) (list :send *ra-q1* 4))
         (equal (ra-at 0 due) (ra-at 0 early))
         (equal (ra-at 7 due) (ra-at 7 early))
         (equal e (list :accept 7 0 *ra-a1* 2))
         (w5r-other-checks *ra-cfg* e early)
         (w5r-other-checks *ra-cfg* d due)
         (ra-checked t *ra-cfg* e early) (ra-checked t *ra-cfg* d due)
         (ra-eligible 0 *ra-a1* 2 early)
         (ra-local-result t *ra-cfg* e early)
         (eq (car *w5r-pass*) :accept)
         (ra-valid t *ra-cfg* (cdr *w5r-pass*))
         (ra-closed 0 (cdr *w5r-pass*))
         (ra-pending 0 due) (not (ra-eligible 0 *ra-a1* 4 due))
         (eq (car *w5r-rejection*) :reject)
         (equal after due) (not (ra-closed 0 after))
         (ra-valid t *ra-cfg* cleanup)
         (ra-closed 0 cleanup) (ra-pending 2 cleanup)))
  :rule-classes nil)
