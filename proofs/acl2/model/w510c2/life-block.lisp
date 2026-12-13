;; The W5.10a explicit block is a trusted FIDO2 slot transition.
(in-package "ACL2")
(include-book "life-common")
(include-book "life-model")

(defun c2-life-cancel-challenges (slot rows)
  (declare (xargs :guard t))
  (if (atom rows) nil
    (if (atom (car rows)) (c2-life-cancel-challenges slot (cdr rows))
      (let ((row (cdar rows)))
      (cons (if (and (equal (h-get :slot row) slot)
                     (eq (h-get :status row) :live))
                (cons (caar rows) (h-put :status :cancelled row))
              (car rows))
            (c2-life-cancel-challenges slot (cdr rows)))))))

(defthm c2-life-cancel-challenges-type
  (alistp (c2-life-cancel-challenges slot rows)))

(defthm c2-life-cancel-challenges-row
  (implies (alistp rows)
           (equal (h-get id (c2-life-cancel-challenges slot rows))
                  (let ((row (h-get id rows)))
                    (if (and row (equal (h-get :slot row) slot)
                             (eq (h-get :status row) :live))
                        (h-put :status :cancelled row)
                      row))))
  :hints (("Goal" :induct (c2-life-cancel-challenges slot rows)
           :in-theory (enable h-get h-map))))

(in-theory (disable c2-life-cancel-challenges))

(defund c2-life-block-p (st client now permit)
  (declare (xargs :guard t))
  (let* ((slot (h-slot-id client "fido2"))
         (row (h-row :slots slot st))
         (gen (h-get :gen row)))
    (and (h-generation gen)
         (h-local-scope st client :block (list slot gen) now permit))))

(defund c2-life-block (st client now permit)
  (declare (xargs :guard t))
  (if (c2-life-block-p st client now permit)
      (let* ((slot (h-slot-id client "fido2"))
             (row (h-row :slots slot st))
             (post (h-store :slots slot (h-put :status :blocked row) (h-evict slot st))))
        (h-put :challenges (c2-life-cancel-challenges slot (h-get :challenges st)) post))
    st))

(defthm c2-life-block-state
  (implies (h-state-p st)
           (h-state-p (c2-life-block st client now permit)))
  :hints (("Goal" :in-theory (enable c2-life-block))))

(defthm c2-life-block-effects
  (let* ((slot (h-slot-id client "fido2"))
         (row (h-row :slots slot st))
         (post (c2-life-block st client now permit))
         (next (h-row :slots slot post)))
    (and
     (implies (not (c2-life-block-p st client now permit)) (equal post st))
     (equal (h-get :regs post) (h-get :regs st))
     (equal (h-get :policy post) (h-get :policy st))
     (equal (h-get :replay post) (h-get :replay st))
     (equal (h-get :used-ids post) (h-get :used-ids st))
     (equal (h-get :used-runs post) (h-get :used-runs st))
     (equal (h-get :used-gens post) (h-get :used-gens st))
     (implies (not (equal other slot))
              (equal (h-row :slots other post) (h-row :slots other st)))
     (implies (c2-life-block-p st client now permit)
              (and (eq (h-get :status next) :blocked)
                   (equal (h-get :gen next) (h-get :gen row))
                   (equal (h-get :record next) (h-get :record row))
                   (h-no-authority slot (h-get :sessions post))
                   (h-no-authority slot (h-get :runs post))))))
  :hints (("Goal" :in-theory (enable c2-life-block h-evict h-row)))
  :rule-classes nil)

(defthm c2-life-block-closed
  (let* ((slot (h-slot-id client "fido2"))
         (post (c2-life-block st client now permit)))
    (implies (and (c2-life-block-p st client now permit)
                  (h-t-map-p (h-get :sessions st))
                  (equal (h-get :slot (h-row :sessions sid st)) slot))
             (and (not (h-row :sessions sid post))
                  (not (h-t-session-key post sid))
                  (implies (and sid (h-row :used-ids sid st)
                                (not (h7-pending-sid sid (h-get :runs st))))
                           (h7-spent-sid sid post)))))
  :hints (("Goal" :in-theory (enable c2-life-block h7-spent-sid h-evict h-row)))
  :rule-classes nil)

(defthm c2-life-block-ceremony
  (let* ((slot (h-slot-id client "fido2"))
         (post (c2-life-block st client now permit))
         (row (h-row :challenges id st)))
    (implies (and (c2-life-block-p st client now permit) (h-state-p st))
             (equal (h-row :challenges id post)
                    (if (and row (equal (h-get :slot row) slot)
                             (eq (h-get :status row) :live))
                        (h-put :status :cancelled row)
                      row))))
  :hints (("Goal" :in-theory (enable c2-life-block h-row h-state-p)))
  :rule-classes nil)

(local
 (defthm c2-life-block-does-not-create-session
   (implies (and (h-state-p st) (not (h-row :sessions sid st)))
            (not (h-t-session-key (c2-life-block st client now permit) sid)))
   :hints (("Goal" :in-theory (enable c2-life-block h-evict h-state-p h-row)))))

;; The locally scoped permit and the W5.10a permit use different labels.
;; Generation identity remains in their respective stores. These premises
;; select the same authorized FIDO2 command, session and pending ceremony.
(defthm c2-life-block-matches
  (let* ((post (c2-life-block st client now permit))
         (after (j-next q x now db))
         (row (j-at q db))
         (ideal (j-s row))
         (serial (caadar (j-fs row)))
         (slot (h-slot-id client "fido2"))
         (old (h-row :sessions sid st))
         (ceremony (h-row :challenges id st)))
    (implies (and (c2-life-block-p st client now permit)
                  (eq (caar x) :block)
                  (g7-slotp q) (j-reg (car q) db)
                  (not (j-dead (j-reg (car q) db)))
                  (natp now) (g7-current q (car x) ideal)
                  (not (g7-opaque q)) (posp (g7-g ideal))
                  (equal (nth 7 x) (list :policy-block q (g7-g ideal)))
                  (h-state-p st) (h-t-map-p (h-get :sessions st))
                  (equal client (cadar q))
                  (implies old (equal (h-get :slot old) slot)))
             (and (equal (h-get :status (h-row :slots slot post)) :blocked)
                  (g7-blocked (j-s (j-at q after)))
                  (not (h-t-session-key post sid))
                  (not (j-old q after))
                  (implies (and (car (j-fs row))
                                (eq (fi-state serial (cdr (j-fs row))) :live)
                                (equal (h-get :slot ceremony) slot)
                                (eq (h-get :status ceremony) :live))
                           (equal (h-get :status (h-row :challenges id post))
                                  (fi-state serial (cdr (j-fs (j-at q after)))))))))
  :hints (("Goal" :use (c2-life-block-effects c2-life-block-closed
                         c2-life-block-ceremony c2-life-model-control
                         c2-life-model-block-cancels-ceremony c2-life-model-block-choice)
           :in-theory
           (disable j-next j-tag j-at j-old j-s j-fs j-lane j-reg j-dead
                    g7-blocked g7-work g7-slotp g7-current g7-g g7-opaque fi-state)))
  :rule-classes nil)

(defthm c2-life-block-refuses-login
  (let* ((post (c2-life-block st client now permit))
         (staged (h-stage post req at)))
    (implies (and (c2-life-block-p st client now permit)
                  (equal (h-get :client req) client)
                  (equal (h-get :mech req) "fido2")
                  (h-login req))
             (eq (h-get :op (h-decide staged req at obs expected)) :deny)))
  :hints (("Goal" :use (c2-life-block-effects
                         (:instance h-stage-frame (st (c2-life-block st client now permit))
                                    (now at) (name :slots)))
           :in-theory
           (e/d (h-decide h-authority-error h-active-slot h-row)
                (h-route h-pending h-exchange h-current h-session-ok h-policy-slot))))
  :rule-classes nil)
