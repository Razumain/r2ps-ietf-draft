; Decision 18a. Run-sensitive L1 store using the existing r7-record shape.
; The issue table is a proof observation of accepted first rounds.
; Neither the table nor the stored identifier reads a change notice.
(in-package "ACL2")
(include-book "ga-run")
(include-book "../../impl/refine/install")

(defun ga-scope (p) (cadr (g7-offer p)))
(defun ga-for-scope (scope issued)
  (if (atom issued) nil
    (if (equal scope (cdar issued)) (caar issued)
      (ga-for-scope scope (cdr issued)))))
(defun ga-fresh (p id issued)
  (and id (not (assoc-equal id issued))
       (not (ga-for-scope (ga-scope p) issued))))
(defun ga-issue (p id issued)
  (if (ga-fresh p id issued) (acons id (ga-scope p) issued) issued))
(defun ga-bound (p id issued)
  (and id (assoc-equal id issued) (equal (cdr (assoc-equal id issued)) (ga-scope p))
       (equal (ga-for-scope (ga-scope p) issued) id)))

(defthm ga-fresh-issue-bound
  (implies (ga-fresh p id issued)
           (ga-bound p id (ga-issue p id issued))))
(defthm ga-reservation-stable
  (implies (ga-bound p id issued)
           (ga-bound p id (ga-issue other next issued)))
  :rule-classes nil)
(defthm ga-no-reassignment
  (implies (ga-bound p id issued)
           (equal (ga-issue other id issued) issued))
  :rule-classes nil)
(defthm ga-one-run-per-id
  (implies (and (ga-bound p id issued) (ga-bound other id issued))
           (equal (g7-run p) (g7-run other)))
  :hints (("Goal" :use ((:instance g7-offer-run-separated (p2 other)))
           :in-theory (disable g7-offer g7-run)))
  :rule-classes nil)

; The generation label stays in CAR. The actual identifier and the checked
; value occupy the payload. This is the same cell read by r7-store-view.
(defun ga-cell-id (record) (caadr record))
(defun ga-cell-value (record) (cadadr record))
(defun ga-store-recordp (p record issued)
  (and (g7-opaque (g7-target p))
       (ga-cell-value record)
       (equal record (r7-record (g7-target p) (+ 1 (g7-old p))
                                (ga-cell-id record) (ga-cell-value record)))
       (ga-bound p (ga-cell-id record) issued)))

(defthm ga-run-sensitive-store
  (implies (and (ga-store-recordp p a issued)
                (ga-store-recordp other b issued)
                (not (equal (g7-run p) (g7-run other))))
           (and (not (equal (ga-cell-id a) (ga-cell-id b)))
                (not (equal a b))))
  :hints (("Goal" :use ((:instance ga-one-run-per-id (id (ga-cell-id a))))
           :in-theory (disable ga-bound ga-cell-id ga-cell-value r7-record)))
  :rule-classes nil)

(defthm ga-canonical-cell
  (implies (and (g7-opaque (g7-target p)) value (ga-bound p id issued))
           (ga-store-recordp p (r7-record (g7-target p) (+ 1 (g7-old p)) id value)
                             issued))
  :hints (("Goal" :in-theory (disable ga-bound))))
