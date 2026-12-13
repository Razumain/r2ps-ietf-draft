; W5.10c C3. Device witnesses in the joint installation, GOALS 779-805.
; Both WB scripts contain provisioning only. Reconstruct the complete
; provisioning prefix to retain policy outputs in the combined view.
(in-package "ACL2")
(include-book "../w510b/suite")
(include-book "../w17/snapshot")
(include-book "../p4p/integrated")
(include-book "../p4p/roles")

(defun c3d-prefix (slots)
  (if (atom slots) nil
    (let ((q (car slots)))
      (list* (list :policy q (jf-begin q) 100)
             (list :policy q (jf-final q) 100)
             (c3d-prefix (cdr slots))))))
(defun c3d-inputs (xs)
  (if (atom xs) nil (cons (cdar xs) (c3d-inputs (cdr xs)))))
(defun c3d-roles (tr)
  (if (atom tr) nil
    (cons (cons :role (car tr)) (c3d-roles (cdr tr)))))

(defun c3d-spec (many)
  (assoc-equal (if many "G6b/opq" "G6a/opq") *wb-cases*))
(defun c3d-installed (many)
  (let* ((spec (c3d-spec many)) (rows (wb-case spec)))
    (wb-states rows (wb-init (caddr spec)))))
; Provider directory is an external input. Entries refer to the
; full slot and record ID, not just a generation ordinal.
(defconst *c3d-directory*
  (list (list (g7-id *jf-o* 1) '(1 2) '(3 4) :dedicated)))
(defun c3d-role (q db dir ag)
  (let* ((rec (g7-record (jf-state q db)))
         (entry (assoc-equal (car rec) dir))
         (keys (if ag (caddr entry) (cadr entry))))
    (and entry (equal (car rec) (g7-id q (j-gen q db)))
         (list (caar q) (cadar q) (j-gen q db)
               (car keys) (cdr keys) (cadddr entry)))))
(defun c3d-de (many)
  (c3d-role *jf-o* (c3d-installed many) *c3d-directory* nil))
(defun c3d-ag (many)
  (c3d-role *jf-o* (c3d-installed many) *c3d-directory* t))
(defun c3d-auth (many) (if many '(1 3) nil))
(defun c3d-log (many)
  (let* ((d (c3d-de many))
         (tr (if many (w17-view d) (w17-snapshot d))))
    (append (c3d-prefix *wb-slots*) (c3d-roles (reverse tr)))))
(defun c3d-tr (many) (pr-trace (c3d-log many)))
(defun c3d-view (many)
  (let ((d (c3d-de many)) (a (c3d-ag many)))
    (p4g-view d nil (pp-project (c3d-log many) nil *wb-empty* d a t))))

(defun c3d-bound (many)
  (let* ((q *jf-o*) (spec (c3d-spec many)) (rows (wb-case spec))
         (db (c3d-installed many)) (d (c3d-de many)) (a (c3d-ag many))
         (tr (c3d-tr many)) (i (if many 2 1))
         (x (jf-begin q)) (y (jf-final q)) (middle (jf-do q x *wb-empty*)))
    (and (equal (car spec) (if many "G6b/opq" "G6a/opq"))
         (eq (cadr spec) :joint) (null (caddr spec)) (null (cadddr spec))
         (not rows) (not (wb-inputs rows))
         (equal (j-exec (c3d-inputs (c3d-prefix *wb-slots*)) *wb-empty*) db)
         (not (g7-record (jf-state q *wb-empty*)))
         (not (g7-record (jf-state q middle)))
         (j-ok (j-tag q x 100 *j-map* *wb-empty*))
         (j-ok (j-tag q y 100 *j-map* middle))
         (equal (jf-state q (jf-do q y middle)) (jf-state q db))
         (equal (g7-record (jf-state q db)) (jf-record q))
         (equal (j-gen q db) 1)
         ; There is no old or new session. PD-SEPARATION requires
         ; a replacement and two nonempty PD-RESOLVES witnesses.
         (not (pd-binding q db)) (not (j-old q db))
         (equal d '(:c0 :client0 1 1 (2) :dedicated))
         (equal a '(:c0 :client0 1 3 (4) :dedicated))
         (equal (cp-key d 2) (cp-key d 1))
         (equal (cp-key a 4) (cp-key a 3))
         (pp-inputs (c3d-log many))
         (equal tr (if many (w17-view d) (w17-snapshot d)))
         ; The legacy CP checker fixes :ctx and :c1. Only that check
         ; uses a local renaming of :c0/:client0. No claim that it
         ; accepts the unrenamed joint identifiers.
         (not (w17-disclosed d i tr))
         (let ((s (list* :ctx :c1 (cddr d))))
           (w17-disclosed s i (if many (w17-view s) (w17-snapshot s))))
         (sc6-domain d a i tr (c3d-auth many) '(1 2) '(3 4) '(:m))
         (sc6-apart '(1 2) '(3 4))
         (equal (pr-out tr d a nil t) (sc6b-frame d a nil tr))
         (subsetp-equal (pr-out tr d a nil t) (c3d-view many))
         (member-equal '(:records :c0 1) (c3d-view many))
         (member-equal '(:oprf-material :c0) (c3d-view many))
         (equal (cp-calls d :depwd-op tr) (if many '(:second :first) nil))
         (not (cp-calls a :agreement-op tr))
         (not (cp-entitled d nil (if many (cdddr tr) (cdr tr)))))))

(defthm c3d-installations
  (and (c3d-bound nil) (c3d-bound t))
  :rule-classes nil)

(defthm c3d-controls
  (let* ((d (c3d-de t)) (a (c3d-ag t)) (tr (c3d-tr t)) (db (c3d-installed t)))
    (and (not (c3d-role *jf-o* (wb-init *jf-o*) *c3d-directory* nil))
         (not (c3d-role (wb-slot :other :opaque) db *c3d-directory* nil))
         (not (sc6-apart '(1 2) '(3 2)))
         (not (sc6-domain d a 2 tr '(1 3) '(1) '(3 4) '(:m)))
         (not (sc6-domain d a 2 tr '(1 3) '(1 2) '(3) '(:m)))
         (not (sc6-domain d a 2 tr '(1) '(1 2) '(3 4) '(:m)))
         (not (sc6-domain d a 2 tr '(1 3) '(1 2) '(3 4) '(4)))
         (equal (cp-entitled d nil (cddr tr)) '(:first))
         (equal (cp-entitled d nil (cdr tr)) '(:first))
         (equal (len (cp-entitled d nil tr)) 2)))
  :rule-classes nil)

; Compute the entire combined frame for each witness. There are no
; service packets in these scripts. All enrollment publications,
; output counts, snapshot terms and initial insider facts are present.
(defconst *c3d-one* (c3d-view nil))
(defconst *c3d-two* (c3d-view t))
(local (in-theory (enable dy-synth ds-op dy-dhp derivable-p sc6-secret
                          cp-effective cp-effective-at cp-raw cp-key cp-alias
                          cp-channel cp-channel-at sc6b-channel cp-scope sp-pub)))

(defthm c3d-combined-snapshot
  (let ((d (c3d-de nil)) (a (c3d-ag nil)) (f *c3d-one*))
    (and (not (derivable-p (cp-effective d r) f))
         (not (derivable-p (cp-channel a p) f))
         (not (derivable-p (sc6b-channel a p) f))
         (implies (sc6-secret z) (not (derivable-p z f)))))
  :rule-classes nil)

(defthm c3d-combined-outputs
  (let ((d (c3d-de t)) (a (c3d-ag t)) (f *c3d-two*))
    (and (iff (derivable-p (cp-effective d r) f)
              (member-equal r '(:first :second)))
         (not (derivable-p (cp-channel a p) f))
         (not (derivable-p (sc6b-channel a p) f))
         (implies (sc6-secret z) (not (derivable-p z f)))))
  :rule-classes nil)

; Link the observed calls to the independent authorization positions.
(defthm c3d-source
  (let* ((d (c3d-de t)) (tr (c3d-tr t)))
    (implies (derivable-p (cp-effective d r) *c3d-two*)
             (and (member-equal r (cp-entitled d nil tr))
                  (sc6-permitted d :depwd-op r tr (c3d-auth t) '(:m)))))
  :hints (("Goal" :use (c3d-combined-outputs)
           :in-theory (disable derivable-p cp-effective)))
  :rule-classes nil)

; The projected trace starts with the actual installed generation.
; Existing W17 positions count from that install. No synthetic WB
; command, admission or service row is inserted.
(defun c3d-entry (many)
  (let* ((spec (c3d-spec many)) (db (c3d-installed many)))
    (list (car spec) (wb-case spec) *jf-o* (j-gen *jf-o* db)
          (g7-record (jf-state *jf-o* db))
          (sc6-inventory (c3d-de many)) (sc6-inventory (c3d-ag many))
          (reverse (c3d-tr many)) (c3d-auth many) (c3d-view many))))
(defun c3d-export () (list (c3d-entry nil) (c3d-entry t)))

; Finite label dictionary for the two frames. Preserve every occurrence.
; Input, channel and non-exportable target codes occupy disjoint residues
; 0,1,2 modulo 4 above 100. Only actual outputs have dictionary entries.
(defun c3d-code (d x)
  (cond ((equal x '(:signing-ability :m)) 1)
        ((equal x '(:csk :m)) 2)
        ((equal x '(:private (:public (:cak :m)))) 3)
        ((equal x '(:factor :m)) 4)
        ((equal x '(:public (100 (:fixed :ok nil) nil))) 5)
        ((equal x '(:public (:role-outputs 0))) 6)
        ((equal x '(:public (:role-outputs 1))) 7)
        ((equal x '(:public (:role-outputs 3))) 8)
        ((equal x '(:oprf-material :c0)) 9)
        ((equal x '(:records :c0 1)) 10)
        ((equal x '(:public (:record-labels :c0 1))) 11)
        ((equal x (cp-effective d :first)) 104)
        ((equal x (cp-effective d :second)) 108)
        (t 0)))
(defun c3d-codes (d f)
  (if (atom f) nil (cons (c3d-code d (car f)) (c3d-codes d (cdr f)))))
(defun c3d-numeric (row)
  (let* ((tr (nth 7 row)) (d (cadar tr)) (prior (cadr tr)) (post (cadddr tr))
         (auth (nth 8 row)))
    (append (list (len (cadr row)) (nth 3 row)) (nth 5 row) (nth 6 row)
            (list (len tr) (if (eq (car prior) :depwd-op) (cadr prior) 0)
                  (if (eq (car post) :depwd-op) (cadr post) 0)
                  (nfix (car auth)) (nfix (cadr auth)))
            (c3d-codes d (nth 9 row)))))
(defun c3d-lean ()
  (list (c3d-numeric (car (c3d-export))) (c3d-numeric (cadr (c3d-export)))))
(defthm c3d-exported
  (equal (c3d-lean)
         '((0 1 1 2 3 4 2 0 0 0 0 8 9 10 11 6
            5 5 5 5 5 5 5 5 5 5 5 5 1 2 3 4)
           (0 1 1 2 3 4 4 2 1 1 3 7 108 8 9 10 11 7 104 6
            5 5 5 5 5 5 5 5 5 5 5 5 1 2 3 4)))
  :rule-classes nil)
