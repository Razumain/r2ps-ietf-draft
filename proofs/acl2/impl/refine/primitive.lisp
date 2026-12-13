;; Separate failure conditions at the free-term boundary. An intact CEK
;; requires an observed box. An exposed CEK permits repackaging, but still
;; needs either a visible signature or signing capability with known input.
(in-package "ACL2")
(include-book "../../model/w46b/agreement")
(include-book "../../spike/goals")

(defun r-no-aead-forgery (key box frame)
  (or (member-equal box frame) (ds-check key frame)))

(defun r-no-forgery (signer input sig box frame)
  (or (member-equal box frame) (member-equal sig frame)
      (and (ds-check signer frame) (ds-check input frame))))

(defun r-envelope (e tr)
  (let* ((c (cadr e)) (sid (caddr e)) (d (cadddr e))
         (n (nth 4 e)) (iv (nth 5 e)) (box (nth 6 e)) (f (sp-frame tr)))
    (and (equal box (sp-box c sid d n iv))
         (r-no-aead-forgery (sp-cek sid) box f)
         (r-no-forgery (sp-cap c) (sp-input c sid d n) (sp-sig c sid d n) box f))))

(local
 (defthm r-available
   (let ((box (sp-box c sid d n iv)))
     (implies (and (r-no-aead-forgery (sp-cek sid) box f)
                   (r-no-forgery (sp-cap c) (sp-input c sid d n)
                                 (sp-sig c sid d n) box f))
              (ds-check box f)))
   :hints (("Goal" :in-theory (e/d (sp-box sp-sig ds-op)
                                     (sp-input sp-cek sp-cap sp-h2))
            :expand ((:free (x y) (ds-check (list :aead x y iv (sp-h2 sid)) f))
                     (:free (x y) (ds-check (list :sig x y) f)))))
   :rule-classes nil))

(defthm r-network-knowledge
  (implies (r-envelope e tr) (ds-check (nth 6 e) (sp-frame tr)))
  :hints (("Goal" :use ((:instance r-available
                   (c (cadr e)) (sid (caddr e)) (d (cadddr e)) (n (nth 4 e))
                   (iv (nth 5 e)) (f (sp-frame tr))))
           :in-theory (disable r-no-aead-forgery r-no-forgery sp-cek sp-cap
                               sp-box sp-frame sp-sig sp-input ds-check)))
  :rule-classes nil)

;; Logical clock synchronization and key eligibility, separated from
;; cryptographic origins. Deadlines are exclusive. Cache is shared in FI.
(defun r-eligible (c sid tr)
  (let ((rec (car (sp-record sid tr))))
    (and rec (equal (cadr rec) c) (equal (cadddr rec) :sign)
         (< (len tr) (nth 4 rec)) (not (member-equal (list :close sid) tr)))))

(defun r-fresh (c n cache)
  (and (sp-current n (len cache))
       (equal (sp-hits (sp-rid c n) (len cache) cache) 0)))

(defun r-iv-unique (sid iv tr) (sp-unused-iv sid iv tr))

(defun r-receipt (e tr)
  (let ((c (cadr e)) (sid (caddr e)) (nonce (nth 4 e)))
    (and (equal (car tr) (list :received (nth 6 e))) (consp tr)
         (r-eligible c sid tr) (r-fresh c nonce tr)
         (r-envelope e tr))))

(defthm r-enabled-receipt
  (implies (r-receipt e tr) (sp-accept-ok e tr))
  :hints (("Goal" :use r-network-knowledge
           :in-theory (e/d (sp-accept-ok sp-receive sp-verify sp-new sp-live sp-dispatch
                             sp-required sp-handler r-eligible r-fresh)
                            (sp-record ds-check sp-frame sp-current sp-hits sp-box
                             r-no-aead-forgery r-no-forgery)))))
