; W5.10c C3b, GOALS 708-722,1338. Keep the actual CX publications
; in the observer at all times. Compare only the symbolic disclosures.
(in-package "ACL2")
(include-book "../w510c3/pairs")
(include-book "../w510c3/frame")

; The challenge alternatives here are single ASCII octets. This is
; service-field length only. The CX model has no physical JOSE lengths,
; IVs or authentication tags. Preserve every non-box output verbatim.
; The protected class is checked separately, never exposed by this map.
(defun c3bo-label (x)
  (if (eq (car x) :aead)
      (let ((v (caddr (caddr (caddr (caddr x))))))
        (list :protected (nth 3 x) (nth 4 x) (if (stringp v) (length v) 0)))
    x))
(defun c3bo-project (xs)
  (if (atom xs) nil
    (cons (c3bo-label (car xs)) (c3bo-project (cdr xs)))))
(defun c3bo-observe (rows)
  (c3bo-project (p4g-view nil nil (c3-tape rows))))

; Compute the expected metadata independently from each WB publication.
; C3P-FRAME contains the class as well. That component stays private.
(defun c3bo-wire (wire dir i)
  (and wire
       (let* ((fr (c3p-frame wire)) (iv (list :iv-ref dir i)))
         (list (sp-pub (list :header (car fr)))
               (sp-pub iv)
               (list :protected iv (car fr) (caddr fr))))))
(defun c3bo-meta (rows policy)
  (if (atom rows) nil
    (let* ((r (car rows)) (i (cadr r)) (p (nth 8 r)) (a (nth 11 r)))
      (append (list (sp-pub (list :at i (nth 4 r) (nth 6 p))))
              (c3bo-wire (car p) :request i)
              (list (car policy)
                    (sp-pub (list :reply (if a t nil) (caddr a))))
              (c3bo-wire (car a) :reply i)
              (c3bo-meta (cdr rows) (cdr policy))))))

; WB-EVENTS can change internal service annotations across renderers.
; Equality here is between each world's published wires and its own
; server run. No selection using ServiceAccepted or case outcomes.
(defun c3bo-packets (rows)
  (if (atom rows) nil
    (let* ((r (car rows)) (w (c3p-req r)) (a (c3p-res r)))
      (append (and w (list w)) (and a (list a))
              (c3bo-packets (cdr rows))))))

(defun c3bo-world (rows)
  (let* ((db (wb-init nil)) (inputs (wb-inputs rows))
         (policy (pv-run inputs db)) (setup (c3-setup))
         (actual (tx-frame (wb-events rows 1)))
         (meta (append setup (c3bo-meta rows policy))))
    (and (c3-sources rows db)
         (equal actual (c3bo-packets rows))
         (equal (len inputs) (len rows))
         (equal (len policy) (len rows))
         (equal (pv-column 0 policy) (pv-clock inputs))
         (equal (pv-column 1 policy) (j-follow inputs db))
         (equal (pv-column 1 setup)
                (j-follow (c3d-inputs (c3d-prefix *wb-slots*)) *wb-empty*))
         (equal (len meta) (len (c3-tape rows)))
         (equal (c3bo-observe rows)
                (append (reverse meta) (p4g-view nil nil nil))))))

; Tapes are newest first. Recompute the full Phase 4 P view, including
; the initial view, for every chronological prefix. Include cuts inside
; an exchange, inside installation and on the no-packet revocation.
(defun c3bo-cuts (l r)
  (and (equal (c3bo-project (p4g-view nil nil l))
              (c3bo-project (p4g-view nil nil r)))
       (if (atom l) (and (null l) (null r))
         (and (consp r) (c3bo-cuts (cdr l) (cdr r))))))

(local
 (defun c3bo-cut-induction (i l r)
   (if (or (zp i) (atom l)) r
     (c3bo-cut-induction (1- i) (cdr l) (cdr r)))))
(defthm c3bo-at-cut
  (implies (c3bo-cuts l r)
           (equal (c3bo-project (p4g-view nil nil (nthcdr i l)))
                  (c3bo-project (p4g-view nil nil (nthcdr i r)))))
  :hints (("Goal" :induct (c3bo-cut-induction i l r)
           :in-theory (e/d (nthcdr) (c3bo-project p4g-view))
           :expand ((c3bo-cuts l r))))
  :rule-classes nil)

(defun c3bo-pair (schedule)
  (let* ((l (wb-case (assoc-equal (caar schedule) *wb-cases*)))
         (r (wb-case (assoc-equal (cadar schedule) *wb-cases*)))
         (left (c3-tape l)) (right (c3-tape r)))
    (and (c3bo-world l) (c3bo-world r)
         (equal (c3p-projection l) (c3p-projection r))
         (not (equal (p4g-view nil nil left) (p4g-view nil nil right)))
         (equal (len left) (len right))
         (c3bo-cuts left right))))
(defun c3bo-pairs (schedules)
  (if (atom schedules) t
    (and (c3bo-pair (car schedules)) (c3bo-pairs (cdr schedules)))))
(defthm c3bo-all
  (and (equal (len *c3p-schedules*) 14)
       (equal (strip-cars *c3p-schedules*) *wb-pairs*)
       (c3bo-pairs *c3p-schedules*))
  :rule-classes nil)

(defthm c3bo-controls
  (let* ((s (car *c3p-schedules*))
         (rs (wb-case (assoc-equal (caar s) *wb-cases*)))
         (w (c3p-req (car rs))) (box (c3-seal w))
         (tape (c3-tape rs))
         (extra (pp-effects (list (sp-pub :extra-output)))))
    (and (equal (c3bo-label box) (caddr (c3bo-wire w :request 1)))
         (not (equal (c3bo-label box) (c3bo-label (update-nth 3 :changed box))))
         (not (equal (c3bo-label box) (c3bo-label (update-nth 4 :changed box))))
         (not (c3bo-cuts tape (cdr tape)))
         (not (c3bo-cuts tape (append extra (cdr tape))))))
  :rule-classes nil)
