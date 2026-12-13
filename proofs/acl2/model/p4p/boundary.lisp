; GOALS 724 and 1338, P2. The current reply depends on the
; provider result. There is no implicit echo of the dispatch tuple.
(in-package "ACL2")
(include-book "application")
(include-book "producer")
(local (in-theory (disable ph-clear ph-args ph-after ps-output ps-trace)))
(defthm ph-public-body
  (let* ((plan (h-sign st req now obs))
         (result (h-get :result (h-provider req now obs :sign))))
    (implies (eq (h-get :op plan) :sign)
             (and (stringp result)
                  (equal (h-get :body plan)
                         (concatenate 'string "{\"success\":true,\"value\":"
                                      (h-quote result) "}")))))
  :hints (("Goal" :in-theory (enable h-sign)))
  :rule-classes nil)
(defthm ph-only-body
  (equal (h-reply st req now obs plan)
         (h-reply st req now obs (h-plan :sign nil (h-get :body plan))))
  :hints (("Goal" :in-theory (enable h-reply)))
  :rule-classes nil)
(local
 (defthm ph-dispatch-row
   (equal (h-row :sessions sid (h-put :dispatch value st)) (h-row :sessions sid st))
   :hints (("Goal" :in-theory (enable h-row)))))
(local
 (defthm ph-missing
   (implies (and (alistp (h-get :sessions st))
                 (equal post (h-put :dispatch args (h-delete :sessions sid (h-insert st req now)))))
            (not (h-row :sessions sid post)))
   :hints (("Goal" :in-theory (enable h-insert)))
   :rule-classes nil))
(defthm ph-deleted
  (let* ((after (h-get :post row)) (sid (h-get :sid (h-get :req row))))
    (implies (and (ph-receipt row) (alistp (h-get :sessions (h-get :pre row))))
             (not (h-row :sessions sid after))))
  :hints (("Goal" :use (ph-real-state
            (:instance ph-missing (st (h-get :pre row)) (post (h-get :post row))
               (sid (h-get :sid (h-get :req row))) (req (h-get :req row))
               (now (h-get :now row)) (args (ph-args (h-get :req row)))))
           :in-theory (disable ph-receipt)))
  :rule-classes nil)

; Each prefix includes the initial snapshots and snapshots after
; every call. Preserve time, lengths, absence and ciphertext identity.
(defun ph-observe (st xs role sid client slot fs history ec es at)
  (let ((snap (list (ph-source st role) (ph-releases st sid client slot fs history ec es at))))
    (if (atom xs) (list snap)
      (cons snap (ph-observe
                  (car (h-handle-as st (caar xs) (cadar xs) (caddar xs) (cadddr (car xs))))
                  (cdr xs) role sid client slot fs history ec es at)))))
(local (defun ph-co (a b xs)
  (if (atom xs) (list a b)
    (ph-co (car (h-handle-as a (caar xs) (cadar xs) (caddar xs) (cadddr (car xs))))
           (car (h-handle-as b (caar xs) (cadar xs) (caddar xs) (cadddr (car xs))))
           (cdr xs)))))
(local (in-theory (disable ph-source ph-releases ph-receipt ph-matched)))
(defthm ph-observe-pair
  (implies (equal (ph-clear a) (ph-clear b))
           (equal (ph-observe a xs role sid client slot fs history ec es at)
                  (ph-observe b xs role sid client slot fs history ec es at)))
  :hints (("Goal" :induct (ph-co a b xs))
          (and stable-under-simplificationp
               '(:use ((:instance ph-snapshots (erased-c ec) (erased-s es))
                       (:instance ph-one (st a) (other b) (wire (caar xs))
                                  (now (cadar xs)) (obs (caddar xs))
                                  (expected (cadddr (car xs))))))))
  :rule-classes nil)
(defthm ph-complete
  (let* ((s (h-get :post a)) (z (h-get :post b)))
    (implies (ph-matched a b)
             (and (equal (ph-observe s xs role sid client slot fs history ec es at)
                         (ph-observe z xs role sid client slot fs history ec es at))
                  (equal (ps-trace s xs) (ps-trace z xs)))))
  :hints (("Goal" :use ((:instance ph-real-pair (key nil))
                         (:instance ph-observe-pair (a (h-get :post a)) (b (h-get :post b)))
                         (:instance ps-trace-independent (a (h-get :post a)) (b (h-get :post b))))
           :in-theory (disable ph-observe)))
  :rule-classes nil)
