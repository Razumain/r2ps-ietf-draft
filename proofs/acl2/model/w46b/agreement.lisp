; W4.6b. Selection is computed on the FI prefix, including all cache writes.
(in-package "ACL2")
(include-book "profile")
(in-theory (disable fi-valid fi-step sp-accept-ok sp-protected sp-shapes
                    sp-frame sp-box sp-live sp-new ds-check sp-occurs
                    sp-find sp-q sp-map sp-earlier fi-chain fi-ceremony
                    fi-created sp-record fp-contract fp-observed fp-input
                    fi-cache sp-hits sp-current sp-verify))
(defthm fp-sender
  (implies (and (fi-valid tr) (sp-target e tr) (fi-step e tr))
           (sp-select e tr))
  :hints (("Goal" :use (mi-fi-shapes fi-accept-step sp-accept-verified
                        (:instance sp-unforgeable
                         (c (cadr e)) (sid (caddr e)) (d (cadddr e))
                         (n (nth 4 e)) (iv (nth 5 e))))
           :in-theory (enable sp-select sp-target sp-event-q)))
  :rule-classes nil)
(defthm fp-selected
  (implies (and (fi-valid tr) (sp-target e tr) (fi-step e tr))
           (let ((occ (sp-select e tr)))
             (and (consp occ) (sp-occurs occ tr)
                  (< (len (cdr occ)) (len tr))
                  (equal (caar occ) :send)
                  (equal (sp-event-q (car occ)) (sp-event-q e))
                  (equal (nth 6 e) (sp-box (cadr e) (caddr e) (cadddr e)
                                            (nth 4 e) (nth 5 e))))))
  :hints (("Goal" :use (fp-sender fi-accept-step sp-accept-verified
                        (:instance sp-find-exact (xs tr) (q (sp-event-q e))))
           :in-theory (e/d (sp-target sp-select) (sp-event-q))))
  :rule-classes nil)
(in-theory (disable sp-select sp-target sp-event-q))
(defthm fp-fresh
  (implies (and (fi-valid tr) (fi-step e tr) (sp-target e tr))
           (not (member-equal (sp-select e tr) (sp-map tr))))
  :hints (("Goal" :use (fp-sender fi-accept-step sp-accept-verified
                        (:instance sp-prior-use (xs tr))
                        (:instance sp-fresh-input (c (cadr e)) (n (nth 4 e))))
           :in-theory (enable sp-target))))
(defthm fp-injective
  (implies (fi-valid tr) (no-duplicatesp-equal (sp-map tr)))
  :hints (("Goal" :induct (sp-map tr) :in-theory (enable fi-valid sp-map))))
(defthm fp-send-step
  (implies (and (fi-step e tr) (eq (car e) :send))
           (sp-step-p e tr))
  :hints (("Goal" :in-theory (e/d (fi-step fi-authenticated fi-created fi-spike-step)
                                   (sp-step-p))))
  :rule-classes nil)
(defthm fp-through
  (implies (and (fi-valid tr) (sp-occurs occ tr) (sp-record sid (cdr occ)))
           (equal (sp-record sid tr) (sp-record sid (cdr occ))))
  :hints (("Goal" :use (fi-at-occurrence fi-record-persists
                         (:instance fi-record-stable (e (car occ)) (tr (cdr occ))))))
  :rule-classes nil)
(defthm fp-matching-record
  (implies (and (fi-valid tr) (sp-target e tr) (fi-step e tr))
           (let ((past (cdr (sp-select e tr))) (sid (caddr e)))
             (and (sp-record sid past)
                  (equal (sp-record sid past) (sp-record sid tr)))))
  :hints (("Goal" :use (fp-selected
                        (:instance fi-at-occurrence (occ (sp-select e tr)))
                        (:instance fp-send-step (e (car (sp-select e tr)))
                                   (tr (cdr (sp-select e tr))))
                        (:instance sp-send-has-record (e (car (sp-select e tr)))
                                   (tr (cdr (sp-select e tr))))
                        (:instance fp-through (occ (sp-select e tr)) (sid (caddr e))))
           :in-theory (e/d (sp-event-q sp-q) (sp-step-p sp-data sp-hash sp-input sp-h2))))
  :rule-classes nil)
(defun fp-agreement (p e tr rows)
  (let ((occ (sp-select e tr)))
    (and (consp occ) (sp-occurs occ tr)
         (< (len (cdr occ)) (len tr)) (equal (caar occ) :send)
         (equal (sp-event-q (car occ)) (sp-event-q e))
         (fp-observed p occ rows)
         (sp-record (caddr e) (cdr occ))
         (equal (sp-record (caddr e) (cdr occ)) (sp-record (caddr e) tr))
         (equal (nth 6 e) (sp-box (cadr e) (caddr e) (cadddr e)
                                   (nth 4 e) (nth 5 e)))
         (no-duplicatesp-equal (sp-map (cons e tr))))))
(defthm fp-g1a
  (implies (and (fp-valid p tr rows) (sp-target e tr) (fi-step e tr))
           (fp-agreement p e tr rows))
  :hints (("Goal" :use (fp-selected fp-matching-record (:instance fp-at (occ (sp-select e tr))))
           :expand (sp-map (cons e tr))))
  :rule-classes nil)
(defthm fp-record-evidence
  (implies (and (fi-chain c sid tr) (fp-contract p tr rows))
           (fp-observed p (sp-record sid tr) rows))
  :hints (("Goal" :use ((:instance fp-at (occ (sp-record sid tr))))
           :in-theory (e/d (fi-chain) (fi-log fi-state sp-owner fi-ch fi-run
                                       fi-factor fi-ka-ok))))
  :rule-classes nil)
(defun fp-server (p e tr rows)
  (let ((c (cadr e)) (sid (caddr e)) (n (nth 4 e)) (pkt (nth 6 e)))
    (and (fi-chain c sid tr)
         (fp-observed p (sp-record sid tr) rows)
         (member-equal (list :received pkt) tr)
         (ds-check pkt (sp-frame tr))
         (sp-verify pkt c sid (cadddr e) n (nth 5 e))
         (sp-current n (len tr))
         (equal (sp-hits (sp-rid c n) (len tr) (fi-cache tr)) 0)
         (equal (sp-hits (sp-rid c n) (len tr) (fi-cache (cons e tr))) 1)
         (not (sp-earlier c n tr)))))
(defthm fp-g1b-fido2
  (implies (and (fp-valid p tr rows) (fi-step e tr) (eq (car e) :accept)
                (fi-created (car (sp-record (caddr e) tr))))
           (fp-server p e tr rows))
  :hints (("Goal" :use (fi-g1b-fido2
                         (:instance fp-record-evidence (c (cadr e)) (sid (caddr e))))))
  :rule-classes nil)
(in-theory (disable fp-valid fp-agreement fp-server))
(defthm fp-g1a-platform
  (implies (and (fp-valid :platform tr rows) (sp-target e tr) (fi-step e tr))
           (fp-agreement :platform e tr rows))
  :hints (("Goal" :use (:instance fp-g1a (p :platform))))
  :rule-classes nil)
(defthm fp-g1b-fido2-platform
  (implies (and (fp-valid :platform tr rows) (fi-step e tr) (eq (car e) :accept)
                (fi-created (car (sp-record (caddr e) tr))))
           (fp-server :platform e tr rows))
  :hints (("Goal" :use (:instance fp-g1b-fido2 (p :platform))))
  :rule-classes nil)
(defthm fp-g1a-managed
  (implies (and (fp-valid :managed tr rows) (sp-target e tr) (fi-step e tr))
           (fp-agreement :managed e tr rows))
  :hints (("Goal" :use (:instance fp-g1a (p :managed))))
  :rule-classes nil)
(defthm fp-g1b-fido2-managed
  (implies (and (fp-valid :managed tr rows) (fi-step e tr) (eq (car e) :accept)
                (fi-created (car (sp-record (caddr e) tr))))
           (fp-server :managed e tr rows))
  :hints (("Goal" :use (:instance fp-g1b-fido2 (p :managed))))
  :rule-classes nil)
