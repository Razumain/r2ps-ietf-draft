; W7.4. One checked KE2 release, conservatively counted on commitment
; even if transmission subsequently fails. The history covers exactly
; one installed OPAQUE subject. A trusted seed namespace and generation
; ordinal are local references. The device authorization and the later
; client outcome are external projections, never inferred from wire bytes.
(in-package "ACL2")
(include-book "ledger")
(include-book "rows")

(defund r5-evaluation (row)
  (declare (xargs :guard t))
  (let ((req (h-get :req row)))
    (and (r-real row) (eq (h-get :op row) :start)
         (h-login req) (h-opaque req) (equal (h-get :phase req) "evaluate"))))

(defund r5-subject (row seed ordinal)
  (declare (xargs :guard t))
  (let* ((st (h-get :before row)) (req (h-get :req row))
         (slot (h-current-id req)) (gen (h-get :gen (h-active-slot st req))))
    (list seed (h-get :ctx st) slot gen (nfix ordinal) (list :record-ref slot gen))))

(local
 (defthm r5-start
   (let ((d (h-decide st req now obs nil)))
     (implies (and (h-login req) (h-opaque req)
                   (equal (h-get :phase req) "evaluate")
                   (equal (h-get :op d) :start))
              (and (not (h-authority-error st req now nil))
                   (h-allowed st req obs)
                   (equal d (h-start st req now obs)))))
   :hints (("Goal" :in-theory (enable h-decide h-exchange)))))

(local
 (defthm r5-result
   (let* ((d (h-start st req now obs)) (provider (h-first-result req now obs)))
     (implies (and (h-login req) (h-opaque req) (equal (h-get :op d) :start))
              (and (h-nonempty-bytes (h-get :ke2 provider))
                   (equal (h-get :body d) (h-first-body req provider)))))
   :hints (("Goal" :in-theory (enable h-start h-first-ok h-first-result)))))

(defthm r5-actual
  (let* ((before (h-get :before row)) (req (h-get :req row))
         (post (h-get :post row)) (obs (h-get :obs row)) (now (h-get :now row))
         (d (h-get :plan row)) (provider (h-first-result req now obs))
         (next (h-account :reserve (h-ledger before req) (h-get :params before))))
    (implies (r5-evaluation row)
             (and (not (h-authority-error before req now nil))
                  (h-allowed before req obs)
                  (h-nonempty-bytes (h-get :ke2 provider))
                  (equal (h-get :body d) (h-first-body req provider))
                  next (equal (h-ledger post req) next)
                  (equal (h-pending post req) (h-get :args d)))))
  :hints (("Goal"
           :use (r-real-projections r-real-commit
                 (:instance r5-start (st (h-get :before row)) (req (h-get :req row))
                            (now (h-get :now row)) (obs (h-get :obs row)))
                 (:instance r5-result (st (h-get :before row)) (req (h-get :req row))
                            (now (h-get :now row)) (obs (h-get :obs row)))
                 (:instance h-ke2-commits-charge
                            (st (h-get :before row)) (req (h-get :req row))
                            (now (h-get :now row)) (obs (h-get :obs row))))
           :in-theory (e/d (r5-evaluation)
                           (r5-start r5-result h-login h-opaque h-pending h-ledger))))
  :rule-classes nil)

; Precondition on the older prefix only. The new history and actual
; post-ledger are computed from the concrete receipt and its decision.
(defund r5-cut (row s tr p outcome)
  (and (r5-evaluation row) (member-eq outcome '(:continue :stop))
       (equal p (h-get :params (h-get :before row)))
       (r5-linked s tr p (h-ledger (h-get :before row) (h-get :req row)))))

(defthm r5-post-link
  (implies (r5-cut row s tr p outcome)
           (r5-linked s (r5-extend s tr outcome) p
                      (h-ledger (h-get :post row) (h-get :req row))))
  :hints (("Goal"
           :use (r5-actual
                 (:instance r5-projection
                    (ledger (h-ledger (h-get :before row) (h-get :req row)))))
           :in-theory (e/d (r5-cut) (r5-extend h-ledger h-pending))))
  :rule-classes nil)

(local (in-theory (disable r5-state r5-extend r5-valid r5-all r5-row
                           r5-numbered r5-conform po-i po-c po-h h-ledger)))

(defthm r5-byte-g5o
  (let* ((s (r5-subject row seed ordinal)) (next (r5-extend s tr outcome))
         (ledger (h-ledger (h-get :post row) (h-get :req row))))
    (implies (r5-cut row s tr p outcome)
             (and (r5-all s next p)
                  (no-duplicatesp-equal (oa-history s next))
                  (oa-injective s next)
                  (equal (len (oa-charges s next)) (po-c ledger))
                  (equal (oa-h next) (po-h ledger))
                  (equal (oa-i next) (po-i ledger))
                  (<= (len (oa-releases s next)) (len (oa-charges s next)))
                  (<= (len (oa-charges s next)) (h-cap (oa-h next) p)))))
  :hints (("Goal"
           :use ((:instance r5-post-link (s (r5-subject row seed ordinal)))
                 (:instance r5-g5o (s (r5-subject row seed ordinal))
                            (tr (r5-extend (r5-subject row seed ordinal) tr outcome)))
                 (:instance r5-counts (s (r5-subject row seed ordinal))
                            (tr (r5-extend (r5-subject row seed ordinal) tr outcome))))
           :expand (r5-all (r5-subject row seed ordinal)
                           (r5-extend (r5-subject row seed ordinal) tr outcome) p)
           :in-theory (enable r5-linked r5-valid r5-row)))
  :rule-classes nil)

; The corresponding KE2 ticket occurs as a new release, and pkg9/oa
; find a matching strictly prior charge in the same interval.
(defthm r5-release-origin
  (let* ((e (r5-ke2 tr outcome)) (xs (cons (r5-ke1 s tr) tr))
         (id (oa-ticket s e)) (past (oa-find s id xs)))
    (implies (r5-cut row s tr p outcome)
             (and (consp past) (oa-reserve (car past))
                  (equal (oa-ticket s (car past)) id)
                  (equal (oa-i (cdr past)) (oa-i xs))
                  (< (len (cdr past)) (len xs))
                  (not (member-equal id (oa-releases s xs)))
                  (equal (oa-history s (r5-extend s tr outcome))
                         (cons (oa-emission s e) (oa-history s tr))))))
  :hints (("Goal"
           :use (r5-post-link
                 (:instance oa-prior-charge (e (r5-ke2 tr outcome))
                            (tr (cons (r5-ke1 s tr) tr))))
           :in-theory (e/d (r5-linked r5-valid r5-extend oa-release)
                           (oa-ticket oa-find oa-subject oa-device-ref))))
  :rule-classes nil)
