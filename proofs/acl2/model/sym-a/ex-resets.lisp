; A same-generation block freezes the ledger. An authorized installation
; starts a separate generation with an empty ledger and no old work.
(in-package "ACL2")
(include-book "../g7-policy")

(local
 (defthm ex-g7-empty-work
   (not (g7-at key nil))
   :hints (("Goal" :in-theory (enable g7-at)))))

(local
 (defthm ex-g7-cancel-keeps-tally
   (let ((next (nk-step (g7-pa :cancel r w) (g7-budget w) *g7-limits*)))
     (and (equal (po-i next) (po-i (g7-budget w)))
          (equal (po-h next) (po-h (g7-budget w)))
          (equal (po-c next) (po-c (g7-budget w)))))
   :hints (("Goal" :in-theory (e/d (po-i po-h po-c nk-step po-move)
                                   (nk-admit nk-update g7-budget nk-epoch))))
   :rule-classes nil))

(local
 (defthm ex-g7-cancel-has-ledger
   (nk-step (g7-pa :cancel r w) (g7-budget w) *g7-limits*)
   :hints (("Goal" :in-theory (disable nk-admit nk-update po-move g7-pa)))))

(defthm ex-opaque-close-keeps-ledger-counts
  (implies (and (g7-opaque q) (g7-current q e st) (posp (g7-g st))
                (not (g7-blocked st)) (eq (car e) :close)
                (cadddr e) (equal (cadddr e) (g7-at :pending (g7-work st))))
           (let* ((after (g7-step q e now st))
                  (b (g7-budget (g7-work st)))
                  (b2 (g7-budget (g7-work after)))
                  (closed (nk-step (g7-pa :cancel (cadddr e) (g7-work st)) b *g7-limits*)))
             (and (equal (g7-g after) (g7-g st))
                  (equal (g7-record after) (g7-record st))
                  (equal (po-i b2) (po-i b))
                  (equal (po-h b2) (po-h b))
                  (equal (po-c b2) (po-c b))
                  (iff (g7-blocked after) (nk-blocked closed *g7-limits*))
                  (not (g7-at :pending (g7-work after)))
                  (not (g7-at :reservation (g7-work after))))))
  :hints (("Goal" :use ((:instance g7-authorized-shape (s st))
                 (:instance ex-g7-cancel-keeps-tally (w (g7-work st)) (r (cadddr e)))
                 (:instance ex-g7-cancel-has-ledger (w (g7-work st)) (r (cadddr e))))
           :in-theory (e/d (g7-step g7-progress g7-current g7-revoke-p g7-budget)
                           (nk-admit nk-step nk-blocked po-i po-h po-c
                            g7-slotp g7-pa g7-scope-frame)))))

(defthm ex-install-resets-new-generation
  (implies (g7-authorized q e now st)
           (let* ((after (g7-step q e now st))
                  (new (g7-budget (g7-work after))))
             (and (equal (g7-g after) (+ 1 (g7-g st)))
                  (equal (po-i new) 0)
                  (equal (po-h new) 0)
                  (equal (po-c new) 0)
                  (not (nk-phase new))
                  (not (g7-blocked after))
                  (not (g7-at :pending (g7-work after)))
                  (not (g7-at :reservation (g7-work after)))
                  (not (g7-current q e after))
                  (implies (eq (car (cadddr e)) :recover) (g7-blocked st)))))
  :hints (("Goal" :use ((:instance g7-preconditions (s st)) (:instance g7-commit-state (s st)))
           :in-theory (e/d (g7-current po-i po-h po-c po-data)
                           (g7-before g7-check g7-recordp g7-has-round g7-token
                            g7-slotp g7-mode g7-valid-task g7-valid-grant)))))
