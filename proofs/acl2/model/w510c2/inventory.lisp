;; Joint comparison at every step. Reconstruct the expected database from
;; the schedule and ordinary transition, independently of the reported tag.
(in-package "ACL2")
(include-book "authority")
(include-book "v-export")
(defconst *c2-alt* '("G5auto/opq"
                    "G5down/opq"
                    "G5other/opq/independent"
                    "G5other/opq/charged"
                    "G5other/opq/refused"))
(defun c2-alt-post (key i x now db)
  (let* ((q *jf-o*) (w (jf-work db)) (r (cadddr (car x)))
         (cache (cons (car db) (cons (j-key q x) (cdr db)))))
    (cond
     ((equal key "G5other/opq/charged")
      (v-work q (g7-close-attempt q r (g7-reserve q r w)) cache))
     ((member-equal key '("G5other/opq/independent" "G5other/opq/refused")) cache)
     ((and (equal key "G5auto/opq") (equal i 3))
      (let ((next (j-next q x now db)))
        (v-work q (g7-put :timed-lock (list :lock q 0 0 102) (jf-work next)) next)))
     ((equal i 6)
      (v-work q (g7-put :timed-lock nil
                        (g7-clear-attempt (list 0 1 2 0 (list 0 1 2 nil)) w)) db))
     ((<= 5 i) db)
     (t (j-next q x now db)))))
(defun c2-alt-states (key rows i db)
  (if (atom rows) t
    (let* ((r (car rows)) (x (cadddr r)) (now (nth 4 r))
           (post (c2-alt-post key i x now db)))
      (and (equal (cadr r) i) (equal (caddr r) *jf-o*)
           (equal (nth 5 r) db) (equal (nth 6 r) post)
           (equal (not (nth 10 r)) (<= 5 i))
           (if (<= 5 i) (not (nth 9 r))
             (and (nth 9 r) (nth 4 x) (equal (nth 2 x) (list (car (nth 2 x)) :nonce i))
                  (equal (nth 3 x) now) (eq (cadr x) :1fa)))
           (c2-alt-states key (cdr rows) (+ 1 i) post)))))
(defun c2-alt-checks (keys)
  (if (atom keys) t
    (let* ((key (car keys)) (rows (v-by-key key)))
      (and (consp rows) (c2-alt-states key rows 1 (wb-init nil))
           (c2-counter-check (c2-log rows) nil) (c2-row-coverage rows)
           (v-file key) (c2-alt-checks (cdr keys))))))
(defthm c2-alt-full-state (c2-alt-checks *c2-alt*) :rule-classes nil)
