; GOALS 710-714. Server publications from the real four-input handler.
; A keyword denotes no network response. Retain the position even then.
; The public observation uses actual lengths, clock and visible compact
; segments. The ciphertext identity retains the whole wire. The ideal
; key and message are indexed by the inputs to the wrapping operation.
(in-package "ACL2")
(include-book "retention")
(include-book "policy-view")

(defun ps-plan (st wire now obs expected)
  (let ((req (h-read st wire now obs)))
    (h-decide (h-stage st req now) req now obs expected)))
(defun ps-inner (st req now obs body)
  (h-t-response-inner st (h-t-response-header st req obs) (h-get :nonce req) now body))
(defun ps-result (st wire now obs expected)
  (cadr (h-handle-as st wire now obs expected)))
(defun ps-key (key) (dy-opaque :wrapping-key key))
(defun ps-box (key inner iv header reply)
  (list :aead (ps-key key) (dy-opaque :signed-input inner) iv header reply))
(defun ps-meta (wire now reply)
  (let ((sent (stringp reply)))
    (sp-pub (list (nfix now) (and (stringp wire) (length wire))
                  (if sent :response :absent)
                  (and sent (length reply)) (and sent (car (r2ps-compact-split reply)))))))
(defun ps-output (st wire now obs expected)
  (let* ((reply (ps-result st wire now obs expected))
         (meta (ps-meta wire now reply))
         (req (h-read st wire now obs))
         (plan (ps-plan st wire now obs expected)))
    (cond ((stringp reply)
           (list meta (ps-box (h-t-response-key st req obs)
                              (ps-inner st req now obs (h-get :body plan))
                              (h-get :iv obs) (h-t-response-header st req obs) reply)))
          ((keywordp reply) (list meta))
          (t (list meta reply)))))

(local (in-theory (disable keywordp h-plan r2ps-compact-split
                           sp-pub g3-output g3-outputs mi-entry dy-opaque)))
(defthm ps-total
  (let ((reply (ps-result st wire now obs expected)))
    (or (stringp reply) (keywordp reply)))
  :hints (("Goal" :use h-handle-as-total :in-theory (e/d (h-output-p) (h-handle-as-total))))
  :rule-classes nil)
(defthm ps-created
  (let* ((reply (ps-result st wire now obs expected))
         (req (h-read st wire now obs)) (plan (ps-plan st wire now obs expected)))
    (implies (stringp reply)
             (and (r-enter st req now)
                  (equal reply (h-reply st req now obs plan)))))
  :hints (("Goal" :use h-read-type
           :in-theory (enable r-enter h-handle-as h-process h-replay-error keywordp)))
  :rule-classes nil)
(defthm ps-wrapped
  (let* ((reply (ps-result st wire now obs expected)) (req (h-read st wire now obs))
         (plan (ps-plan st wire now obs expected)) (body (h-get :body plan))
         (key (h-t-response-key st req obs)) (hdr (h-t-response-header st req obs))
         (inner (ps-inner st req now obs body)))
    (implies (stringp reply)
             (and (r-enter st req now) (h-reply-schema st req body)
                  (h-t-live st req now) key hdr inner
                  (equal reply (ci-wrap-exec key (h-get :iv obs) hdr inner))
                  (h-t-transmitted-p st req reply inner now body))))
  :hints (("Goal" :use (ps-created
                        (:instance h-reply-boundary (req (h-read st wire now obs))
                         (plan (ps-plan st wire now obs expected)))
                        (:instance h-send-checked (req (h-read st wire now obs))
                         (data-text (h-get :body (ps-plan st wire now obs expected)))))
           :in-theory (disable ps-result ps-plan)))
  :rule-classes nil)
(defthm ps-seal
  (implies (stringp (ps-result st wire now obs expected))
           (let* ((req (h-read st wire now obs))
                  (box (cadr (ps-output st wire now obs expected))))
             (and (equal (nth 5 box) (ps-result st wire now obs expected))
                  (equal (ds-key box) (ps-key (h-t-response-key st req obs)))
                  (equal (nth 3 box) (h-get :iv obs))
                  (equal (nth 4 box) (h-t-response-header st req obs)))))
  :hints (("Goal" :in-theory (enable ds-key)))
  :rule-classes nil)
(defthm ps-valid-box
  (g3-output (ps-box key inner iv header reply))
  :hints (("Goal" :in-theory (enable g3-output mi-entry mi-protected-key dy-opaque dy-old ds-op))))
(defthm ps-visible
  (and (g3-outputs (ps-output st wire now obs expected))
       (equal (len (ps-output st wire now obs expected))
              (if (stringp (ps-result st wire now obs expected)) 2 1)))
  :hints (("Goal" :use ps-total
           :in-theory (e/d (g3-outputs) (ps-result ps-box ps-inner ps-plan)))))
(defthm ps-evidence
  (let ((reply (ps-result st wire now obs expected))
        (f (ps-output st wire now obs expected)))
    (and (equal (car f) (ps-meta wire now reply))
         (iff (cdr f) (stringp reply))
         (implies (stringp reply) (equal (nth 5 (cadr f)) reply))))
  :hints (("Goal" :use ps-total :in-theory (disable ps-result ps-inner ps-plan)))
  :rule-classes nil)
; A serial continuation may interleave all services including protected
; refusal or early rejection. No supplied list of observed outputs.
(defun ps-trace (st xs)
  (if (atom xs) nil
    (let ((w (caar xs)) (now (cadar xs)) (obs (caddar xs)) (mode (cadddr (car xs))))
      (append (ps-output st w now obs mode)
              (ps-trace (car (h-handle-as st w now obs mode)) (cdr xs))))))
(defthm ps-trace-visible
  (g3-outputs (ps-trace st xs))
  :hints (("Goal" :induct (ps-trace st xs) :in-theory (e/d (g3-outputs) (ps-output)))))
(defthm ps-mask-output
  (equal (ps-output (ph-clear st) wire now obs expected)
         (ps-output st wire now obs expected))
  :hints (("Goal" :use ph-handler :in-theory (disable ph-handler ph-clear ps-meta ps-box))))
(local
 (defun ps-two (a b xs)
   (if (atom xs) (list a b)
     (ps-two (car (h-handle-as a (caar xs) (cadar xs) (caddar xs) (cadddr (car xs))))
             (car (h-handle-as b (caar xs) (cadar xs) (caddar xs) (cadddr (car xs))))
             (cdr xs)))))
(defthm ps-trace-independent
  (implies (equal (ph-clear a) (ph-clear b)) (equal (ps-trace a xs) (ps-trace b xs)))
  :hints (("Goal" :induct (ps-two a b xs) :in-theory (disable ps-output ph-clear))
          (and stable-under-simplificationp
               '(:use ((:instance ph-one (st a) (other b) (wire (caar xs))
                                 (now (cadar xs)) (obs (caddar xs))
                                 (expected (cadddr (car xs))))
                       (:instance ps-mask-output (st a) (wire (caar xs))
                                 (now (cadar xs)) (obs (caddar xs)) (expected (cadddr (car xs))))
                       (:instance ps-mask-output (st b) (wire (caar xs))
                                 (now (cadar xs)) (obs (caddar xs)) (expected (cadddr (car xs)))))
                 :in-theory (disable ps-output ph-clear ps-mask-output))))
  :rule-classes nil)
