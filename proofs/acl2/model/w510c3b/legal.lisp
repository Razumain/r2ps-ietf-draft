; W5.10c C3b. GOALS 708-722, 1337-1339. A finite input language,
; fixed before execution. No result, success bit or observer argument.
(in-package "ACL2")
(include-book "../w510c3/export")

(defun c3bl-slot (s)
  (if (member-eq (cadr s) '(:managed :platform)) *jf-f* *jf-o*))

; The decoded scope includes registration, factor, operation, run,
; delivery/error choice and response direction. The test only fills
; the single selected hole. Both JSON alternatives have one octet.
(defun c3bl-plan (s value)
  (let* ((q (c3bl-slot s)) (one (eq (cadr s) :one))
         (op (if one :public :private)) (run (if one 0 1))
         (req (eq (caddr s) :request)))
    (append
     (and (not one) (list (list q :reserve 1 nil 100 nil nil)
                          (list q :open 1 nil 100 nil nil)))
     (list (list q op run (and req value) 100
                 (and (eq (cadddr s) :error) :error) (and (not req) value)))
     (case (nth 4 s)
       (:follow (list (list q op run nil 100 nil nil)))
       (:displace (list (list q :reserve 2 nil 100 nil nil)
                        (list q :replace 2 nil 100 nil nil)))
       (:revoke (list (list q :revoke 1 nil 100 nil nil)))))))

; Authorization concerns query kind and canonical object. A directory
; maps aliases at either endpoint to one object. Unknown handles fail
; closed. Directory completeness and provider correctness are external.
(defun c3bl-permit (op handle directory protected)
  (let ((obj (cdr (assoc-equal handle directory))))
    (case op
      (:reveal (and obj (not (member-equal obj protected))))
      (:plaintext nil)
      (otherwise (member-eq op '(:deliver :delay :duplicate :concurrent
                                 :other-registration :insider :protected-error
                                 :reserve :open :replace :public :private :revoke))))))
(defthm c3bl-no-alias
  (implies (member-equal (cdr (assoc-equal handle directory)) protected)
           (not (c3bl-permit :reveal handle directory protected))))
(defthm c3bl-no-return
  (not (c3bl-permit :plaintext handle directory protected)))

; Include both directions, actual recipient agreement and wrapping
; channels, and both representations of direct session-key material.
(defun c3bl-protected (r)
  (let ((p (c3p-req r)) (a (c3p-res r)))
    (append (list (c3-key p) (c3-key a) (cadr p) (cadr a))
            (if (eq (caadr p) :dir)
                (list (c3-root p) (c3-root a) (cadadr p) (cadadr a))
              (list (cadadr p) (cadadr a))))))
(defun c3bl-aliases (objects i)
  (if (atom objects) nil
    (list* (cons (list :client i) (car objects))
           (cons (list :server i) (car objects))
           (c3bl-aliases (cdr objects) (1+ i)))))
(defun c3bl-denied (handles directory protected)
  (if (atom handles) t
    (and (not (c3bl-permit :reveal (caar handles) directory protected))
         (not (c3bl-permit :plaintext (caar handles) directory protected))
         (c3bl-denied (cdr handles) directory protected))))
(defun c3bl-ops (plan)
  (if (atom plan) t
    (and (c3bl-permit (cadar plan) nil nil nil)
         (c3bl-ops (cdr plan)))))

; Inspect the entire public output list including provisioning,
; admin operations and every continuation. Do not descend into boxes.
; This tests direct returns, not derivability or arbitrary bit leakage.
(defun c3bl-direct (r rs)
  (let* ((protected (c3bl-protected r))
         (dir (c3bl-aliases protected 1))
         (view (p4g-view nil nil (c3-tape rs))))
    (and (c3bl-denied dir dir protected)
         (not (intersectp-equal (append protected
                  (list "A" "B" (sp-pub "A") (sp-pub "B")
                        '(:opaque :data "A") '(:opaque :data "B")
                        (c3p-data (c3p-req r)) (c3p-data (c3p-res r)))) view)))))

(defun c3bl-world (s spec v)
  (let* ((plan (c3bl-plan s v)) (rows (wb-case spec))
         (r (nth (1- (c3p-target s)) rows)))
    (and (equal (cadddr spec) plan) (c3bl-ops plan)
         (equal rows (wb-run (caar s) 1 plan (wb-init nil) nil))
         (equal (len rows) (len plan))
         (equal (len (wb-inputs rows)) (len plan))
         (c3bl-direct r rows))))
(defun c3bl-check (s)
  (let* ((l (assoc-equal (caar s) *wb-cases*))
         (r (assoc-equal (cadar s) *wb-cases*))
         (k (1- (c3p-target s))))
    (and (c3p-check s)
         (c3bl-world s l "A") (c3bl-world s r "B")
         (equal (c3bl-protected (nth k (wb-case l)))
                (c3bl-protected (nth k (wb-case r)))))))
(defun c3bl-all (ss)
  (if (atom ss) t (and (c3bl-check (car ss)) (c3bl-all (cdr ss)))))
(defthm c3bl-all-pairs
  (c3bl-all *c3p-schedules*) :rule-classes nil)
(defthm c3bl-controls
  (let ((d '((:request . :target) (:server-copy . :target) (:other . :unrelated))))
    (and (c3bl-permit :reveal :other d '(:target))
         (not (c3bl-permit :reveal :server-copy d '(:target)))
         (not (c3bl-permit :reveal :missing d '(:target)))
         (not (c3bl-ops '((:home :plaintext))))
         (not (c3bl-world (car *c3p-schedules*)
                          (assoc-equal "G3p/one/request/right" *wb-cases*) "A"))))
  :rule-classes nil)
