;; G2. Project raw receipts independently from handler outputs. The parser
;; table is keyed by received bytes. Its entries are the duplicate-free
;; flag followed by all candidates. A failed parse has no candidate.
(in-package "ACL2")
(include-book "decisions")

(defun sb-project-inputs (packets parser)
  (if (atom packets) nil
    (let* ((delivery (car packets)) (wire (cdr delivery))
           (parse (cdr (assoc-equal wire parser))) (options (cdr parse)))
      (cons (list (car delivery)
                  (and (car parse) (consp options) (null (cdr options)) (car options) t)
                  (car options) wire)
            (sb-project-inputs (cdr packets) parser)))))

(defthm sb-parsed-alist
  (alistp (sb-project-inputs packets parser)))

(defthm sb-first-packet
  (implies (and (alistp xs) (not (assoc-equal id box)))
    (equal (assoc-equal id (sb-inbox xs box)) (assoc-equal id xs)))
  :hints (("Goal" :induct (sb-inbox xs box))))

(defthm sb-parsed-packet
  (let* ((event (assoc-equal id packets)) (wire (cdr event))
         (parse (cdr (assoc-equal wire parser))) (options (cdr parse)))
    (implies (alistp packets)
      (equal (assoc-equal id (sb-project-inputs packets parser))
             (and event (list id (and (car parse) (consp options) (null (cdr options))
                                      (car options) t) (car options) wire)))))
  :hints (("Goal" :induct (sb-project-inputs packets parser))))

;; Configuration is a trusted schedule indexed by actual decision time.
;; No fallback to a preceding dispatch snapshot on absence.
(defund sb-at (kind id time packets parser schedule proofs)
  (let ((cfg (cdr (assoc-equal time schedule))))
    (and (alistp packets) cfg (sb-gate kind id (sb-inbox (sb-project-inputs packets parser) nil)
                      cfg (cdr (assoc-equal time proofs))))))

(defthm sb-decode-at
  (let* ((out (sb-at kind id time packets parser schedule proofs))
         (q (nth 3 out)) (event (assoc-equal id packets))
         (parse (cdr (assoc-equal (cdr event) parser)))
         (cfg (cdr (assoc-equal time schedule))))
    (implies out
       (and event (car parse) (equal (cdr parse) (list q))
            cfg (equal (caddr out) (cadr cfg))
            (member-equal (list id (cadr cfg) q) (cdr (assoc-equal time proofs)))
            (equal (nth 4 out) (cdr (assoc-equal (cadddr q) (caddr cfg))))
            (member-equal (caddr q) (cdr (assoc-equal (cadddr q) (cadddr cfg)))))))
  :hints (("Goal" :use ((:instance sb-gate-evidence
                          (box (sb-inbox (sb-project-inputs packets parser) nil))
                          (cfg (cdr (assoc-equal time schedule)))
                          (verified (cdr (assoc-equal time proofs)))))
           :in-theory (e/d (sb-at) (sb-inbox sb-project-inputs))))
  :rule-classes nil)

(defthm sb-config-rotation
  (let ((first (sb-at :dispatch id i packets parser schedule proofs))
        (last (sb-at :accept id j packets parser schedule proofs)))
    (implies (and first last)
             (and (equal (nth 3 first) (nth 3 last))
                  (equal (caddr first) (caddr (assoc-equal i schedule)))
                  (equal (caddr last) (caddr (assoc-equal j schedule))))))
  :hints (("Goal" :use ((:instance sb-decode-at (kind :dispatch) (time i))
                         (:instance sb-decode-at (kind :accept) (time j)))))
  :rule-classes nil)

(defthm sb-two-modes
  (let* ((q '(:c :alice :1fa :create-session nil :signed :digest))
         (bad '(:c :alice :1fa :sign :sid :signed :digest))
         (unknown '(:c :alice :1fa :other nil :signed :digest))
         (packets '((:rx . :wire)))
         (sch (list (cons 1 (sb-slice-config :c :v1 nil))))
         (verified (list (list 1 (list :rx :v1 q) (list :rx :v1 bad) (list :rx :v1 unknown)))))
    (and (sb-at :dispatch :rx 1 packets (list (list :wire t q)) sch verified)
         (not (sb-at :accept :rx 1 packets (list (list :wire t q q)) sch verified))
         (not (sb-at :dispatch :rx 1 packets (list (list :wire nil q)) sch verified))
         (not (sb-at :dispatch :rx 1 packets (list (list :wire t bad)) sch verified))
         (not (sb-at :dispatch :rx 1 packets (list (list :wire t unknown)) sch verified))))
  :rule-classes nil)
