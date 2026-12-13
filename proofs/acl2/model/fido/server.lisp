; W4.1. GOALS b7ae03c L690. G1b FIDO2 branch for the V1 slice.
(in-package "ACL2")
(include-book "evidence")
(include-book "single-use")

(in-theory (disable fi-step fi-valid fi-ceremony fi-authenticated fi-created
                    fi-log-head fi-state fi-log fi-ch fi-run fi-op
                    sp-occurs sp-record sp-accept-ok sp-owner sp-box
                    sp-frame sp-new sp-current sp-hits sp-rid sp-verify
                    sp-earlier ds-check))

; Explicit occurrence and state evidence. Each creation consumes the
; factor at the same commit, strictly before the service acceptance.
(defun fi-chain (c sid tr)
  (let* ((r (sp-record sid tr)) (e (car r)) (past (cdr r)) (ch (fi-ch e)))
    (and (sp-occurs r tr) (equal (car e) :establish) (fi-created e)
         (equal (cadr e) c) (equal (sp-owner sid tr) c)
         (equal (caddr e) sid) (eq (cadddr e) :sign)
         (not (sp-record sid past)) (< (len past) (len tr))
         (< (len tr) (nth 4 e)) (not (member-equal (list :close sid) tr))
         (fi-ceremony e past)
         (equal (fi-factor e) (list :factor-completed :ctx c :fido (fi-run e) ch))
         (fi-ka-ok c ch (fi-run e) sid (nth 6 (nth 5 e)))
         (equal (fi-state ch (fi-log r)) :consumed)
         (equal (fi-state ch (fi-log tr)) :consumed))))

(defthm fi-created-is-factor
  (implies (fi-created e) (fi-authenticated e))
  :hints (("Goal" :in-theory (enable fi-authenticated))))
(defthm fi-creation-pulse
  (implies (and (fi-valid tr) (sp-occurs r tr) (fi-created (car r)))
           (and (fi-ceremony (car r) (cdr r))
                (equal (fi-state (fi-ch (car r)) (fi-log r)) :consumed)
                (equal (fi-state (fi-ch (car r)) (fi-log tr)) :consumed)))
  :hints (("Goal" :use ((:instance fi-at-occurrence (occ r))
                         (:instance fi-verified-completion (e (car r)) (tr (cdr r)))
                         (:instance fi-consumption (e (car r)) (tr (cdr r)))
                         (:instance fi-auth-stays-consumed (occ r)))))
  :rule-classes nil)

(defthm fi-live-chain
  (implies (and (fi-valid tr) (sp-live c sid tr)
                (fi-created (car (sp-record sid tr))))
           (fi-chain c sid tr))
  :hints (("Goal" :use (sp-record-source
                         (:instance fi-at-occurrence (occ (sp-record sid tr)))
                         (:instance fi-creation-pulse (r (sp-record sid tr)))
                         (:instance fi-agreement-bound
                          (e (car (sp-record sid tr))) (tr (cdr (sp-record sid tr)))))
           :in-theory (enable sp-live)))
  :rule-classes nil)

(defthm fi-shared-insertion
  (implies (and (fi-step e tr) (eq (car e) :accept))
           (let ((rid (sp-rid (cadr e) (nth 4 e))))
             (and (sp-current (nth 4 e) (len tr))
                  (equal (sp-hits rid (len tr) (fi-cache tr)) 0)
                  (equal (sp-hits rid (len tr) (fi-cache (cons e tr))) 1))))
  :hints (("Goal" :use (fi-accept-step (:instance sp-one-insertion (tr (fi-cache tr))))
           :expand (fi-cache (cons e tr))
           :in-theory (enable sp-new fi-authenticated fi-created)))
  :rule-classes nil)

(defthm fi-g1b-fido2
  (implies (and (fi-valid tr) (fi-step e tr) (eq (car e) :accept)
                (fi-created (car (sp-record (caddr e) tr))))
           (let ((c (cadr e)) (sid (caddr e)) (n (nth 4 e)) (pkt (nth 6 e)))
             (and (fi-chain c sid tr)
                  (member-equal (list :received pkt) tr)
                  (ds-check pkt (sp-frame tr))
                  (sp-verify pkt c sid (cadddr e) n (nth 5 e))
                  (sp-current n (len tr))
                  (equal (sp-hits (sp-rid c n) (len tr) (fi-cache tr)) 0)
                  (equal (sp-hits (sp-rid c n) (len tr) (fi-cache (cons e tr))) 1)
                  (not (sp-earlier c n tr)))))
  :hints (("Goal" :use (fi-accept-step sp-accept-verified fi-shared-insertion
                         (:instance sp-fresh-input (c (cadr e)) (n (nth 4 e)))
                         (:instance fi-live-chain (c (cadr e)) (sid (caddr e))))
           :in-theory (e/d (sp-verify) (fi-chain sp-live))))
  :rule-classes nil)

(defthm fi-g1b-at-occurrence
  (implies (and (fi-valid xs) (sp-occurs occ xs) (eq (caar occ) :accept)
                (fi-created (car (sp-record (caddar occ) (cdr occ)))))
           (fi-chain (cadar occ) (caddar occ) (cdr occ)))
  :hints (("Goal" :use ((:instance fi-at-occurrence (tr xs))
                         (:instance fi-g1b-fido2 (e (car occ)) (tr (cdr occ))))
           :in-theory (disable fi-chain)))
  :rule-classes nil)

; Both methods allocate from one sid namespace. In particular later
; OPAQUE activity cannot change which factor a prior record refers to.
(defthm fi-establish-fresh
  (implies (and (fi-step e tr) (eq (car e) :establish))
           (not (sp-record (caddr e) tr)))
  :hints (("Goal" :use fi-agreement-bound
           :in-theory (e/d (fi-step fi-authenticated fi-spike-step)
                           (sp-step-p))))
  :rule-classes nil)

(defthm fi-record-stable
  (implies (and (fi-step e tr) (sp-record sid tr))
           (equal (sp-record sid (cons e tr)) (sp-record sid tr)))
  :hints (("Goal" :use fi-establish-fresh
           :expand (sp-record sid (cons e tr))))
  :rule-classes nil)

(defthm fi-record-persists
  (implies (and (fi-valid tr) (sp-occurs occ tr) (sp-record sid occ))
           (equal (sp-record sid tr) (sp-record sid occ)))
  :hints (("Goal" :induct (sp-occurs occ tr)
           :in-theory (enable fi-valid sp-occurs))
          (and stable-under-simplificationp
               '(:use ((:instance fi-record-stable (e (car tr)) (tr (cdr tr)))))))
  :rule-classes nil)
