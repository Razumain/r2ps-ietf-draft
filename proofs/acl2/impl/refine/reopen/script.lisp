;; Eliminate the clock and order premises on the requested lifecycle.
;; Entries come only from the actual row classifier. Stutters may
;; occur anywhere, including before an unlock and after a final.
(in-package "ACL2")
(include-book "combined")

(defun wc-select (initial client xs)
  (if (atom xs) nil
    (let ((k (wc-kind client (car xs) (wc-last initial client (cdr xs))))
          (tail (wc-select initial client (cdr xs))))
      (if k (cons (cons k (cadar xs)) tail) tail))))

(defun wc-roll (entries)
  (if (atom entries) (ul-zero)
    (wc-next (caar entries) (cdar entries) (wc-roll (cdr entries)))))
(defun wc-check (entries clock)
  (if (atom entries) t
    (and (wc-ready (caar entries) (cdar entries) (wc-roll (cdr entries)) clock)
         (wc-check (cdr entries) clock))))

(local (defthm wc-ignore
  (and (equal (wc-next nil row s) s) (wc-ready nil row s clock))))
(local (in-theory (disable wc-next wc-ready wc-kind ul-zero wc-last)))

(defthm wc-filter
  (let ((entries (wc-select initial client xs)))
    (and (equal (wc-fold initial client xs) (wc-roll entries))
         (equal (wc-order initial client clock xs) (wc-check entries clock))
         (equal (wc-ops initial client xs) (strip-cars entries))))
  :hints (("Goal" :induct (wc-select initial client xs))))

(defun wc-script (a b c d admin e f)
  (list (cons :success f) (cons :reserve e) (cons :unlock admin)
        (cons :expire d) (cons :reserve c) (cons :failure b) (cons :reserve a)))

(defun wc-fields (a c e f)
  (let ((n (h-get :nonce (h-get :req a)))
        (m (h-get :nonce (h-get :req c)))
        (v (h-get :nonce (h-get :req e)))
        (sid (ul-id f)) (end (ul-end f)))
    (and n m v (not (equal m n)) (not (equal v n)) (not (equal v m))
         (not (equal (ul-a c) (ul-a a)))
         (not (equal (ul-a e) (ul-a a)))
         (not (equal (ul-a e) (ul-a c)))
         (not (equal (ul-b c) (ul-b a)))
         (not (equal (ul-b e) (ul-b a)))
         (not (equal (ul-b e) (ul-b c)))
         (ul-session f) (equal (h-get :task (ul-session f)) "sign")
         (stringp sid) (not (equal sid ""))
         (natp end) (< 16 end))))

(local (defthm wc-disjoint
  (and (not (equal (ul-a r) (ul-b q))) (not (equal (ul-b q) (ul-a r))))
  :hints (("Goal" :in-theory (disable r-header)))))

(local (defthm wc-roll-cons
  (equal (wc-roll (cons (cons k row) xs)) (wc-next k row (wc-roll xs)))))
(local (defthm wc-check-cons
  (equal (wc-check (cons (cons k row) xs) clock)
         (and (wc-ready k row (wc-roll xs) clock)
              (wc-check xs clock)))))
(local (defthm wc-roll-base
  (equal (wc-roll nil) (ul-state nil 0 nil nil nil nil nil))
  :hints (("Goal" :in-theory (enable ul-zero)))))
(local (defthm wc-check-base (wc-check nil clock)))
(local (defthm wc-nil-clock (ul-clock-ok row nil 0)
  :hints (("Goal" :in-theory (enable h-get h-map)))))
(local (defthm wc-nil-clock-all
  (implies (and (natp n) (<= n 100)) (ul-clock-ok row nil n))
  :hints (("Goal" :in-theory (enable h-get h-map)))))

(defthm wc-one-check
  (let ((entries (wc-script a b c d admin e f)))
    (implies (wc-fields a c e f)
             (and (wc-check entries nil)
                  (equal (ul-time (wc-roll entries)) 17)
                  (equal (strip-cars entries) *wc-complete*))))
  :hints (("Goal" :do-not '(preprocess generalize) :in-theory (e/d (wc-next wc-ready ul-next ul-zero ul-open
                                     ul-admit)
                           (wc-roll wc-check ul-clock-ok ul-id ul-session ul-end ul-a ul-b h-get h-map))))
  :rule-classes nil)

(defun wc-one (initial client xs a b c d admin e f)
  (and (wc-concrete initial client xs)
       (wc-nk-calls initial client xs)
       (h-account-params (h-get :params initial))
       (equal (wc-book client initial) (po-init))
       (equal (h-zero) (po-init))
       (equal (wc-select initial client xs) (wc-script a b c d admin e f))
       (wc-fields a c e f)))

(local (in-theory (disable wc-script wc-select wc-fields wc-concrete wc-nk-calls
                           wc-book wc-check wc-roll ul-time wc-alpha wc-public
                           sp-nk-state sp-nk-valid wc-tally wc-covered)))

(defthm wc-one-history
  (implies (wc-one initial client xs a b c d admin e f)
           (and (wc-nk initial client nil xs)
                (equal (ul-time (wc-fold initial client xs)) 17)
                (equal (wc-ops initial client xs) *wc-complete*)))
  :hints (("Goal" :use wc-one-check))
  :rule-classes nil)

(defthm wc-main-simulation
  (let* ((tr (wc-alpha initial client nil xs)) (p (h-get :params initial))
         (st (wc-last initial client xs)))
    (implies (wc-one initial client xs a b c d admin e f)
             (and (wc-nk initial client nil xs)
                  (equal (len tr) 17)
                  (sp-nk-valid tr p)
                  (equal (wc-tally (wc-book client st)) '(1 0 0))
                  (equal (wc-tally (sp-nk-state :c1 tr p)) '(1 0 0))
                  (wc-covered initial client nil xs seed ordinal)
                  (wc-covered initial client nil (nthcdr i xs) seed ordinal))))
  :hints (("Goal" :use (wc-one-history (:instance wc-time (clock nil))
                        (:instance wc-reopened (clock nil) (i 0))
                        (:instance wc-g5o (clock nil))
                        (:instance wc-g5o-prefix (clock nil)))
           :in-theory (disable wc-filter wc-ops wc-order wc-fold)))
  :rule-classes nil)
