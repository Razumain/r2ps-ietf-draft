; W3.2 R2PS, slice only. PLAN 5, GOALS draft 61b1cd6, PI a1137cc.
; Newest event first. Public labels are sorted separately from terms.
; One ctx and server. SID is the fresh name of a session, not its key.
(in-package "ACL2")
(include-book "deduction")
(include-book "channel")

(defun sp-honest (c) (or (eq c :c1) (eq c :c2)))
(defun sp-client (c) (or (sp-honest c) (eq c :m)))
(defun sp-pub (x) (list :public x))
(defun sp-key (sid) (list :key sid))
(defun sp-cek (sid) (mi-cek (sp-key sid)))
(defun sp-cap (c) (list :signing-ability c))
(defun sp-data (sid d)
  (if (and (consp d) (eq (car d) :public)) d (list :data sid d)))
(defun sp-hash (h) (list :hash (sp-pub h) (sp-pub :unit)))
(defun sp-h1 (c epk) (list :r2ps-1fa epk :kid-s c :ctx))
(defun sp-h2 (sid) (list :r2ps-2fa :dir sid))
(defun sp-sig1 (c epk n)
  (list :sig (sp-cap c)
        (list :pair (sp-pub (list :create-session :ideal-ke1 n))
              (sp-hash (sp-h1 c epk)))))
(defun sp-first (c epk n)
  (list :aenc (sp-pub :kid-s) (sp-sig1 c epk n) (sp-h1 c epk)))
(defun sp-cak (c) (sp-pub (list :cak c)))
(defun sp-rsig (c epk n)
  (list :sig '(:ssk :s)
        (list :pair (sp-pub (list :response :ideal-ke2 n))
              (sp-hash (list :r2ps-1fa epk (sp-cak c) :ctx c)))))
(defun sp-response (c epk n)
  (list :aenc (sp-cak c) (sp-rsig c epk n)
        (list :r2ps-1fa epk (sp-cak c) :ctx c)))
(defun sp-input (c sid d n)
  (list :pair (sp-pub (list :jws-request :suite (list :csk c) :sign n))
        (list :pair (sp-data sid d) (sp-hash (sp-h2 sid)))))
(defun sp-sig (c sid d n)
  (list :sig (sp-cap c) (sp-input c sid d n)))
(defun sp-box (c sid d n iv)
  (list :aead (sp-cek sid) (sp-sig c sid d n) iv (sp-h2 sid)))

; Establishment is an ideal authenticated contract. Exposures are
; abstract facts. A matched outcome is attached only to a paid release.
(defun sp-release-match (e)
  (and (eq (car e) :account) (eq (caaddr e) :release)
       (eq (cadddr e) :matched)))
(defun sp-prior-match (c tr)
  (if (atom tr) nil
    (or (and (sp-release-match (car tr)) (equal (cadar tr) c))
        (sp-prior-match c (cdr tr)))))
(defun sp-owner (sid tr)
  (if (atom tr) nil
    (let ((e (car tr)))
      (if (and (eq (car e) :establish) (equal (caddr e) sid))
          (cadr e) (sp-owner sid (cdr tr))))))
(defun sp-before (sid tr)
  (if (atom tr) nil
    (let ((e (car tr)))
      (if (and (eq (car e) :establish) (equal (caddr e) sid))
          (sp-prior-match (cadr e) (cdr tr)) (sp-before sid (cdr tr))))))
(defun sp-lost (sid tr)
  (or (eq (sp-owner sid tr) :m)
      (member-equal (list :reveal-session sid) tr)
      (member-equal '(:server-control :ctx) tr)
      (sp-before sid tr)))

; The frame includes public labels implicitly. Expose old traffic at the
; current disclosure status. Neither a signing operation nor extraction
; alone reveals the session key. A signing capability abstracts the API,
; distinct from disclosure of the key material on extraction.
(defun sp-view (e tr)
  (let ((c (cadr e)) (id (caddr e)) (d (cadddr e))
        (n (nth 4 e)) (iv (nth 5 e)))
    (case (car e)
      (:request
       (cons (sp-first c id d)
             (and (member-equal '(:server-control :ctx) tr)
                  (list (sp-sig1 c id d)))))
      (:response
       (cons (sp-response c id d) (and (eq c :m) (list (sp-rsig c id d)))))
      (:establish (and (sp-lost id tr) (list (sp-key id))))
      (:send
       (cons (sp-box c id d n iv)
             (and (sp-lost id tr)
                  (list (sp-sig c id d n) (sp-data id d)))))
      (:sign-access (list (sp-cap c)))
      (:extract-device (list (sp-cap c) (list :csk c)))
      (:leak-factor (list (list :factor c)))
      (:server-control (list (list :private (sp-pub :kid-s)) '(:ssk :s)))
      (otherwise nil))))
(defun sp-views (xs tr)
  (if (atom xs)
      '((:signing-ability :m) (:csk :m) (:private (:public (:cak :m))) (:factor :m))
    (append (sp-view (car xs) tr) (sp-views (cdr xs) tr))))
(defun sp-frame (tr) (sp-views tr tr))

(defthm sp-member-append
  (iff (member-equal x (append a b))
       (or (member-equal x a) (member-equal x b))))
(defthm sp-ready-append
  (equal (ds-all-ready (append a b) f)
         (and (ds-all-ready a f) (ds-all-ready b f))))
(defthm sp-key-source
  (implies (not (sp-lost sid tr))
           (not (member-equal (sp-key sid) (sp-views xs tr))))
  :hints (("Goal" :in-theory (disable sp-lost))))
(defthm sp-data-source
  (implies (and (not (sp-lost sid tr)) (not (eq (car d) :public)))
           (not (member-equal (sp-data sid d) (sp-views xs tr))))
  :hints (("Goal" :in-theory (disable sp-lost))))

; Well-formed disclosure events have their exact arities. These are
; shape requirements only, independent of deductions and policy.
(defun sp-shape (e)
  (case (car e)
    (:server-control (equal e '(:server-control :ctx)))
    ((:sign-access :extract-device :leak-factor :reveal-session :close)
     (equal e (list (car e) (cadr e))))
    (otherwise t)))
(defun sp-shapes (xs)
  (if (atom xs) t (and (sp-shape (car xs)) (sp-shapes (cdr xs)))))

(defthm sp-private-source
  (implies (and (sp-shapes xs)
                (not (member-equal '(:server-control :ctx) xs)))
           (not (member-equal '(:private (:public :kid-s)) (sp-views xs tr))))
  :hints (("Goal" :in-theory (disable sp-lost))))

(defthm sp-cak-source
  (implies (not (eq c :m))
           (not (member-equal (list :private (sp-cak c)) (sp-views xs tr))))
  :hints (("Goal" :in-theory (disable sp-lost))))

(defun sp-keys-ok (f tr)
  (implies (not (member-equal '(:server-control :ctx) tr))
           (not (member-equal '(:private (:public :kid-s)) f))))

(defthm sp-cek-absent
  (not (member-equal (sp-cek sid) (sp-views xs tr)))
  :hints (("Goal" :in-theory (disable sp-lost))))
(defthm sp-ready-one
  (implies (and (sp-keys-ok f tr)
                (implies (not (eq (cadr e) :m))
                         (not (member-equal (list :private (sp-cak (cadr e))) f)))
                (subsetp-equal (sp-view e tr) f)
                (not (member-equal (sp-cek (caddr e)) f))
                (implies (not (sp-lost (caddr e) tr))
                         (not (member-equal (sp-key (caddr e)) f))))
           (ds-all-ready (sp-view e tr) f))
  :hints (("Goal" :in-theory (disable sp-lost)))
  :rule-classes nil)

(defthm sp-subset-extend
  (implies (subsetp-equal x b) (subsetp-equal x (append a b))))
(defthm sp-subset-first
  (implies (subsetp-equal x a) (subsetp-equal x (append a b))))
(defthm sp-subset-member
  (implies (and (subsetp-equal a b) (member-equal e a))
           (member-equal e b)))
(defthm sp-subset-self (subsetp-equal xs xs)
  :hints (("Goal" :induct (len xs))
          ("Subgoal *1/1" :use ((:instance sp-subset-extend (x (cdr xs))
                                   (a (list (car xs))) (b (cdr xs)))))))
(defthm sp-shared-view
  (implies (member-equal e xs)
           (subsetp-equal (sp-view e tr) (sp-views xs tr)))
  :hints (("Goal" :induct (sp-views xs tr)
           :in-theory (disable sp-view))))
(defthm sp-all-ready
  (implies (and (sp-shapes tr) (subsetp-equal xs tr))
           (ds-all-ready (sp-views xs tr) (sp-frame tr)))
  :hints (("Goal" :induct (sp-views xs tr)
           :in-theory (disable sp-cek sp-view sp-lost sp-key sp-data sp-shapes sp-cak))
          ("Subgoal *1/2" :use ((:instance sp-ready-one
                                   (e (car xs)) (f (sp-frame tr)))))))
(defthm sp-frame-ready
  (implies (sp-shapes tr)
           (ds-all-ready (sp-frame tr) (sp-frame tr)))
  :hints (("Goal" :use ((:instance sp-all-ready (xs tr)))
           :in-theory (disable sp-shapes sp-views))))

(defthm sp-decision
  (implies (sp-shapes tr)
           (iff (ds-check x (sp-frame tr)) (ds-derives x (sp-frame tr))))
  :hints (("Goal" :use ((:instance ds-iff (frame (sp-frame tr))))
           :in-theory (disable sp-frame ds-check ds-derives)))
  :rule-classes nil)

(defthm sp-nondisclosure
  (implies (and (sp-shapes tr) (not (sp-lost sid tr)))
           (and (not (ds-derives (sp-key sid) (sp-frame tr)))
                (implies (not (eq (car d) :public))
                         (not (ds-derives (sp-data sid d) (sp-frame tr))))))
  :hints (("Goal" :in-theory (disable sp-lost ds-derives)
           :use ((:instance sp-decision (x (sp-key sid)))
                 (:instance sp-decision (x (sp-data sid d)))
                 (:instance sp-key-source (xs tr))
                 (:instance sp-data-source (xs tr)))))
  :rule-classes nil)
